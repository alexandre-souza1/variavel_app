require "json"

class InvoiceDashboardInsights
  class Unavailable < StandardError; end

  REQUEST_TIMEOUT = 20
  TOTAL_TIMEOUT = 55
  LIMIT = 10

  def initialize(user:, month:, year:, sector: nil, cost_center_id: nil)
    @user = user
    @report = InvoiceManagementReport.new(user: user, month: month, year: year,
      sector: sector, cost_center_id: cost_center_id)
  end

  def call
    facts = build_facts
    return { insights: [], note: "Não há dados suficientes neste período para destacar tendências." } if facts.empty?

    api_key = ENV["GEMINI_API_KEY"].presence
    raise Unavailable, "O Gemini não está configurado para gerar os insights." unless api_key

    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + TOTAL_TIMEOUT
    models = ([AiModelSelector.for(@user)] + GeminiMeetingService::DEFAULT_FALLBACK_MODELS).uniq.first(3)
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

      return validate_response(response.body, facts) if response.success?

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
    facts = maintenance_facts
    facts.concat(fuel_facts) if AiAssistant::Access.new(@user).allowed?(:consumption)
    facts.first(LIMIT)
  end

  def maintenance_facts
    scope = Invoice.visible_to(@user).joins(:budget_category)
      .where(budget_categories: { sector: @report.sectors }, date_issued: @report.from..@report.to)
    if @report.cost_center
      scope = scope.where(id: InvoiceNumber.where(cost_center_id: @report.cost_center.id).select(:invoice_id))
    end
    category_ids = BudgetCategory.where(sector: @report.sectors).select do |category|
      ActiveSupport::Inflector.transliterate(category.name).downcase.include?("manutencao")
    end.map(&:id)
    return [] if category_ids.empty?

    rows = InvoiceNumber.where(invoice_id: scope.where(budget_category_id: category_ids).select(:id))
      .joins(:cost_center).group("cost_centers.id", "cost_centers.name").sum(:amount)
      .sort_by { |(_id, _name), amount| -amount }.first(5)
    plates = Plate.pluck(:placa)
    rows.each_with_index.map do |((id, name), amount), index|
      normalized = PlateUtils.normalizar(name)
      plate_matches = plates.select do |plate|
        PlateUtils.equivalentes(plate).map { |value| PlateUtils.normalizar(value) }.include?(normalized)
      end
      plate_name = plate_matches.one? ? plate_matches.first : nil
      { id: "maintenance_#{index + 1}", kind: "maintenance_spend", subject: plate_name ? "Placa #{plate_name}" : "Centro de custo #{name}",
        measure: "rateio de notas de manutenção", value: amount.to_f.round(2), unit: "BRL", cost_center_id: id }
    end
  end

  def fuel_facts
    return [] unless @report.sectors.include?("frota")

    selected_plate = selected_cost_center_plate
    return [] if @report.cost_center && selected_plate.blank?

    report = Gasola::TeamReport.new(from: @report.from, to: @report.to, plate: selected_plate)
    previous = Gasola::TeamReport.new(from: @report.from.prev_month, to: @report.from.prev_month.end_of_month,
      plate: selected_plate)
    previous_by_plate = previous.by_plate.to_h
    report.by_plate.sort_by { |plate, totals| -totals[:liters].to_f }.first(5).filter_map.with_index do |(plate, totals), index|
      next if plate.blank? || totals[:average].blank?

      prior = previous_by_plate[plate]
      { id: "fuel_#{index + 1}", kind: "fuel_efficiency", subject: "Placa #{plate}", measure: "rendimento médio",
        value: totals[:average].to_f.round(2), unit: "km/L", previous_value: prior&.dig(:average)&.to_f&.round(2),
        goal: totals[:goal]&.to_f&.round(2), achieved: totals[:achieved], liters: totals[:liters].to_f.round(2),
        records: totals[:count], period_complete: report.complete?, previous_period_complete: previous.complete? }
    end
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
        Gere até 5 insights curtos para o relatório financeiro do Logia, em português do Brasil.
        Use somente fatos e números do JSON fornecido. Cada insight deve apontar para um fact_id recebido.
        Não invente causas, comparações, limites ou dados. Compare meses apenas quando previous_value existir.
        Diga explicitamente quando a base estiver incompleta. Um gasto maior é um ponto para revisar, não
        prova de desperdício, fraude ou falha. Para combustível, rendimento menor pode refletir rota, carga,
        trânsito ou abastecimentos registrados; recomende conferência antes de concluir. Não repita fatos
        sem uma observação útil. observation e next_step devem ser textos curtos, sem Markdown ou links.
        Responda somente no formato JSON solicitado.
      TEXT
      input: [{ type: "text", text: JSON.generate(period: @report.from.strftime("%m/%Y"), facts: facts) }],
      response_format: { type: "text", mime_type: "application/json", schema: schema },
      generation_config: { temperature: 0.15, max_output_tokens: 1000 }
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
    end.first(5)
    raise Unavailable, "O Gemini não retornou insights válidos. Tente novamente." if insights.empty?

    { insights: insights, note: report_note }
  rescue JSON::ParserError, KeyError, TypeError
    raise Unavailable, "O Gemini não retornou insights válidos. Tente novamente."
  end

  def report_note
    notes = []
    notes << "O período ainda não terminou." if @report.partial?
    if AiAssistant::Access.new(@user).allowed?(:consumption)
      notes << "Os dados de abastecimento são parciais." unless Gasola::TeamReport.new(from: @report.from, to: @report.to).complete?
    end
    notes.join(" ")
  end
end
