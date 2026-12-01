require "json"

class InvoiceDashboardInsights
  class Unavailable < StandardError; end

  REQUEST_TIMEOUT = 20
  TOTAL_TIMEOUT = 55
  LIMIT = 15

  def initialize(user:, month:, year:, sector: nil, cost_center_id: nil)
    @user = user
    @report = InvoiceManagementReport.new(user: user, month: month, year: year,
      sector: sector, cost_center_id: cost_center_id)
  end

  def call
    facts = build_facts
    if facts.empty?
      note = @comparisons_available ?
        "Não encontrei desvios relevantes frente à média dos três meses anteriores." :
        "Ainda não há histórico suficiente para comparar este período com os três meses anteriores."
      return { insights: [], note: [note, report_note].compact_blank.join(" ") }
    end

    api_key = ENV["GEMINI_API_KEY"].presence
    raise Unavailable, "O Gemini não está configurado para gerar os insights." unless api_key

    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + TOTAL_TIMEOUT
    preferred_model = AiModelSelector.for(@user)
    models = ([preferred_model] + GeminiMeetingService::DEFAULT_FALLBACK_MODELS).uniq.first(3)
    failure = Unavailable.new("Não foi possível gerar os insights agora. Tente novamente em instantes.")

    models.each do |model|
      remaining = deadline - Process.clock_gettime(Process::CLOCK_MONOTONIC)
      break if remaining <= 0

      begin
        response = GeminiRequest.track(model: model, feature: "invoice_insights", api_key: api_key, user: @user) do
          Faraday.post(GeminiMeetingService::ENDPOINT) do |request|
            request.headers["x-goog-api-key"] = api_key
            request.headers["Content-Type"] = "application/json"
            request.options.timeout = [REQUEST_TIMEOUT, remaining].min
            request.options.open_timeout = [5, remaining].min
            request.body = JSON.generate(payload(model, facts))
          end
        end
      rescue Faraday::TimeoutError, Faraday::ConnectionFailed => error
        failure = Unavailable.new(error.is_a?(Faraday::TimeoutError) ? "O Gemini demorou para responder." : "Não foi possível conectar ao Gemini.")
        next
      end

      if response.success?
        return validate_response(response.body, facts).merge(model_metadata(model, preferred_model))
      end

      failure = if response.status == 429
        Unavailable.new("O limite de uso do Gemini foi atingido. Tente novamente mais tarde.")
      else
        Unavailable.new("Não foi possível gerar os insights agora. Tente novamente em instantes.")
      end
      break unless [404, 408, 429].include?(response.status) || response.status.between?(500, 599)
    end

    raise failure
  end

  private

  def build_facts
    @comparisons_available = false
    trend_facts = maintenance_facts
    trend_facts.concat(fuel_facts) if AiAssistant::Access.new(@user).allowed?(:consumption)
    category_groups = trend_facts.group_by { |fact| fact[:category_id] }
      .values.map { |facts| facts.sort_by { |fact| -fact[:severity].to_f } }
    category_leads = category_groups.map(&:first)
    category_extras = category_groups.flat_map { |facts| facts.drop(1) }
    (category_leads + goal_facts + category_extras).first(LIMIT)
  end

  def maintenance_facts
    periods = previous_periods
    scope = Invoice.visible_to(@user).joins(:budget_category)
      .where(budget_categories: { sector: @report.sectors }, date_issued: periods.last..@report.to)
    if @report.cost_center
      scope = scope.where(id: InvoiceNumber.where(cost_center_id: @report.cost_center.id).select(:invoice_id))
    end
    categories = BudgetCategory.where(sector: @report.sectors).filter_map do |category|
      section = expense_section(category.name)
      [category, section] if %i[maintenance tires].include?(section)
    end
    return [] if categories.empty?
    category_ids = categories.map { |category, _section| category.id }
    category_sections = categories.to_h { |category, section| [category.id, [category.name, section, category.sector]] }

    rows = InvoiceNumber.where(invoice_id: scope.where(budget_category_id: category_ids).select(:id))
      .joins(:invoice, :cost_center, invoice: :budget_category)
      .group("budget_categories.id", "budget_categories.name", "cost_centers.id", "cost_centers.name",
        "DATE_TRUNC('month', invoices.date_issued)").sum(:amount)
    grouped = Hash.new { |hash, key| hash[key] = {} }
    rows.each do |(category_id, _category_name, center_id, center_name, month), amount|
      grouped[[category_id, center_id, center_name]][month.to_date.beginning_of_month] = amount.to_f
    end
    plates = Plate.pluck(:placa)
    grouped.filter_map.with_index do |((category_id, center_id, center_name), monthly_values), index|
      current = monthly_values.fetch(@report.from, 0.0)
      history = periods.drop(1).map { |month| monthly_values.fetch(month, 0.0) }
      next if history.count(&:positive?) < 2

      @comparisons_available = true
      baseline = history.sum / 3.0
      delta = current - baseline
      change = percent_change(delta, baseline)
      next unless delta >= 500 && change >= 20

      plate_matches = plates.select do |plate|
        PlateUtils.equivalentes(plate).map { |value| PlateUtils.normalizar(value) }.include?(PlateUtils.normalizar(center_name))
      end
      plate_name = plate_matches.one? ? plate_matches.first : nil
      category_name, section, category_sector = category_sections.fetch(category_id)
      kind = { maintenance: "maintenance_spend", tires: "tire_spend" }.fetch(section)
      { id: "spend_#{index + 1}", kind: kind, section: section.to_s,
        category_id: category_id, category_name: category_name, category_sector: category_sector,
        subject: plate_name ? "Placa #{plate_name}" : "Centro de custo #{center_name}",
        measure: section == :tires ? "gasto com pneus" : "gasto de manutenção", value: current.round(2), unit: "BRL",
        baseline_average: baseline.round(2), change_percentage: change.round(1),
        baseline_months: history.count(&:positive?), severity: change }
    end
  end

  def fuel_facts
    return [] unless @report.sectors.include?("frota")
    category = BudgetCategory.where(sector: "frota").find { |row| expense_section(row.name) == :fuel }
    return [] unless category

    selected_plate = selected_cost_center_plate
    return [] if @report.cost_center && selected_plate.blank?

    periods = previous_periods
    records = GasolaSupply.consumption.where(concluded_at: periods.last.in_time_zone...@report.to.next_day.in_time_zone)
    records = records.where(plate: selected_plate) if selected_plate.present?
    rows = records.to_a.group_by { |row| [row.plate, row.concluded_at.in_time_zone.to_date.beginning_of_month] }
    plates = rows.keys.map(&:first).compact.uniq

    plates.filter_map.with_index do |plate, index|
      current_rows = rows.fetch([plate, @report.from], [])
      current = Gasola::ConsumptionReport.summarize(current_rows)
      next if current[:average].blank?

      history_rows = periods.drop(1).flat_map { |month| rows.fetch([plate, month], []) }
      history_months = periods.drop(1).count { |month| rows.fetch([plate, month], []).any?(&:valid_consumption?) }
      next if history_months < 2

      @comparisons_available = true
      history = Gasola::ConsumptionReport.summarize(history_rows)
      baseline = history[:average]
      next if baseline.blank?

      change = percent_change(current[:average] - baseline, baseline)
      next unless change <= -5
      consumption_change = percent_change((baseline / current[:average]) - 1, 1)

      { id: "fuel_#{index + 1}", kind: "fuel_efficiency", subject: "Placa #{plate}",
        section: "fuel", category_id: category.id, category_name: category.name, category_sector: category.sector,
        measure: "rendimento médio", value: current[:average].to_f.round(2), unit: "km/L",
        baseline_average: baseline.to_f.round(2), change_percentage: change.round(1),
        consumption_change_percentage: consumption_change.round(1), baseline_months: history_months,
        liters: current[:liters].to_f.round(2), records: current[:count],
        severity: change.abs }
    end
  end

  def goal_facts
    @report.goals.filter_map do |goal|
      next unless goal[:excess].positive? || goal[:percentage].to_f >= 85
      next unless goal[:spent].positive?

      supplier = goal[:suppliers].first
      center = goal[:cost_centers].first
      invoice = goal[:invoices].first
      { id: "goal_#{goal[:id]}", kind: "budget_goal", section: "package", goal_id: goal[:id],
        goal_name: goal[:name], sector: goal[:sector], category_ids: goal[:categories].map { |category| category[:id] },
        category_names: goal[:category_names],
        subject: goal[:name], spent: goal[:spent].to_f.round(2), target: goal[:target].to_f.round(2),
        excess: goal[:excess].to_f.round(2), utilization_percentage: goal[:percentage],
        change_percentage: goal[:change_percentage], previous_spent: goal[:previous_spent]&.to_f&.round(2),
        invoice_count: goal[:count], previous_invoice_count: goal[:previous_count],
        leading_supplier: supplier && { name: supplier[:name], spent: supplier[:spent].to_f.round(2) },
        leading_cost_center: center && { name: center[:name], amount: center[:amount].to_f.round(2) },
        largest_invoice: invoice && { code: invoice[:code], supplier: invoice[:supplier], category: invoice[:category],
          total: invoice[:total].to_f.round(2) },
        severity: [goal[:excess].to_f, goal[:percentage].to_f].max }
    end.first(5)
  end

  def expense_section(name)
    normalized = ActiveSupport::Inflector.transliterate(name).downcase
    return :fuel if normalized.match?(/combust|abastec/)
    return :maintenance if normalized.include?("manutenc")
    return :tires if normalized.match?(/pneu|recap/)
  end

  def previous_periods
    [@report.from] + (1..3).map { |months| @report.from.prev_month(months) }
  end

  def percent_change(delta, baseline)
    return 0.0 unless baseline.to_f.positive?

    delta.to_f / baseline.to_f * 100
  end

  def selected_cost_center_plate
    return if @report.cost_center.blank?

    name = PlateUtils.normalizar(@report.cost_center.name)
    matches = Plate.pluck(:placa).select do |plate|
      PlateUtils.equivalentes(plate).map { |value| PlateUtils.normalizar(value) }.include?(name)
    end
    matches.one? ? matches.first : nil
  end

  def payload(model, facts)
    schema = { type: "object", properties: { insights: { type: "array", items: {
      type: "object", properties: { fact_id: { type: "string" }, observation: { type: "string" }, next_step: { type: "string" } },
      required: %w[fact_id observation next_step]
    } } }, required: ["insights"] }
    {
      model: model, store: false,
      system_instruction: <<~TEXT,
        Gere até 10 insights curtos para o relatório financeiro do Logia, em português do Brasil.
        Use somente fatos e números do JSON fornecido. Cada insight deve apontar para um fact_id recebido.
        Inclua insights de cada categoria e pacote que tenham fatos relevantes. Não invente causas,
        comparações, limites ou dados. Os fatos já incluem o valor atual e a média real
        dos três meses anteriores, com a variação percentual. Em combustível, destaque também o consumo estimado
        por distância quando fornecido. Em pacotes acima da meta, aponte fatores que merecem investigação com
        base no fornecedor, centro de custo, notas e variação fornecidos. Trate qualquer possível motivo como
        hipótese a verificar, nunca como causa comprovada. Use essas comparações sem recalcular valores.
        Não mencione base de dados incompleta, sincronização ou mês em andamento; esses avisos são calculados
        separadamente pelo app. Um gasto maior é um ponto para revisar, não prova de desperdício, fraude ou falha.
        Para combustível, rendimento menor pode refletir rota, carga, trânsito ou abastecimentos registrados;
        recomende conferência antes de concluir. Não repita fatos
        sem uma observação útil. observation e next_step devem ser textos curtos, sem Markdown ou links.
        Responda somente no formato JSON solicitado.
      TEXT
      input: [{ type: "text", text: JSON.generate(period: @report.from.strftime("%m/%Y"), facts: facts) }],
      response_format: { type: "text", mime_type: "application/json", schema: schema },
      generation_config: { temperature: 0.15, max_output_tokens: 2200 }
    }
  end

  def validate_response(body, facts)
    response = JSON.parse(body)
    raise Unavailable, "O Gemini não retornou insights válidos. Tente novamente." unless response.is_a?(Hash)
    raise Unavailable, "O Gemini não retornou insights válidos. Tente novamente." if %w[failed cancelled in_progress].include?(response["status"])

    parts = Array(response["steps"]).select { |step| step.is_a?(Hash) && step["type"] == "model_output" }
      .flat_map { |step| Array(step["content"]) }
      .filter_map { |part| part["text"] if part.is_a?(Hash) && part["type"] == "text" }
    parts = Array(response["outputs"]).filter_map { |part| part["text"] if part.is_a?(Hash) } if parts.empty?
    parsed = JSON.parse(parts.join("\n"))
    allowed = facts.index_by { |fact| fact[:id] }
    insights = Array(parsed.fetch("insights")).filter_map do |row|
      next unless row.is_a?(Hash) && allowed.key?(row["fact_id"])

      observation = row["observation"].to_s.strip.truncate(240)
      next if observation.blank?

      { fact: allowed.fetch(row["fact_id"]), observation: observation,
        next_step: row["next_step"].to_s.strip.truncate(240) }
    end.uniq { |insight| insight[:fact][:id] }.first(10)
    raise Unavailable, "O Gemini não retornou insights válidos. Tente novamente." if insights.empty?

    { insights: insights, note: report_note }
  rescue JSON::ParserError, KeyError, TypeError
    raise Unavailable, "O Gemini não retornou insights válidos. Tente novamente."
  end

  def model_metadata(model, preferred_model)
    {
      model: model,
      model_label: AiSetting::MODELS.key(model) || model,
      preferred_model: preferred_model,
      preferred_model_label: AiSetting::MODELS.key(preferred_model) || preferred_model,
      fallback: model != preferred_model
    }
  end

  def report_note
    "O mês ainda está em andamento; os valores financeiros e de consumo são acumulados até agora." if @report.partial?
  end
end
