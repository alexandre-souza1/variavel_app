require "test_helper"

class InvoiceDashboardInsightsTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @user.update!(role: :admin)
    @service = InvoiceDashboardInsights.new(user: @user, month: 11, year: 2026)
  end

  test "parses Gemini interaction output and keeps only insights tied to supplied facts" do
    facts = [{ id: "maintenance_1", kind: "maintenance_spend", subject: "Placa ABC1234",
      measure: "rateio de notas de manutenção", value: 1200.0, unit: "BRL" }]
    model_json = { insights: [
      { fact_id: "maintenance_1", observation: "Maior gasto de manutenção no período.", next_step: "Revisar as notas." },
      { fact_id: "not_in_facts", observation: "Fato inventado.", next_step: "Ignorar." }
    ] }.to_json
    interaction = { status: "completed", steps: [{ type: "model_output", content: [{ type: "text", text: model_json }] }] }.to_json

    result = @service.send(:validate_response, interaction, facts)

    assert_equal 1, result.fetch(:insights).size
    assert_equal "maintenance_1", result.fetch(:insights).first.dig(:fact, :id)
  end

  test "reports when the insights were answered by a fallback model" do
    metadata = @service.send(:model_metadata, "gemini-3.1-flash-lite", "gemini-4-hydrogen")

    assert_equal "Gemini 3.1 Flash-Lite", metadata[:model_label]
    assert_equal "Gemini 4 Hydrogen", metadata[:preferred_model_label]
    assert_equal "gemini-3.1-flash-lite", metadata[:model]
    assert_equal true, metadata[:fallback]
  end

  test "flags a plate whose maintenance spending rises above its three month average" do
    category = BudgetCategory.create!(name: "118 - GASTOS COM MANUTENÇÕES · FROTA #{SecureRandom.hex(3)}", sector: :frota)
    supplier = Supplier.create!(name: "Fornecedor de teste", cnpj: SecureRandom.random_number(10**14).to_s,
      supplier_type: "other")
    center = CostCenter.create!(name: "ABC-1234", sector: :frota)
    Plate.create!(placa: "ABC1234", setor: "ROTA", tipo: "Caminhão", perfil: "VUC")
    @user.update!(sector: :fleet)

    [
      [Date.new(2026, 8, 12), 1000], [Date.new(2026, 9, 12), 1000],
      [Date.new(2026, 10, 12), 1000], [Date.new(2026, 11, 12), 1800]
    ].each do |date, amount|
      Invoice.create!(code: "INSIGHT-#{SecureRandom.hex(4)}", supplier: supplier, purchaser: @user,
        budget_category: category, date_issued: date, due_date: date + 10.days,
        invoice_numbers_attributes: [{ number: SecureRandom.hex(4), amount: amount, cost_center: center }])
    end

    fact = InvoiceDashboardInsights.new(user: @user, month: 11, year: 2026).send(:maintenance_facts).sole

    assert_equal "Placa ABC1234", fact[:subject]
    assert_equal 1800.0, fact[:value]
    assert_equal 1000.0, fact[:baseline_average]
    assert_equal 80.0, fact[:change_percentage]
    assert_equal 3, fact[:baseline_months]
    assert_equal "maintenance", fact[:section]
    assert_equal category.id, fact[:category_id]

    goal = InvoiceGoal.create!(name: "Pacote de manutenção", sector: :frota,
      reference_month: Date.new(2026, 11, 1), target_amount: 1000, budget_categories: [category])
    package_fact = InvoiceDashboardInsights.new(user: @user, month: 11, year: 2026).send(:goal_facts).sole
    assert_equal goal.id, package_fact[:goal_id]
    assert_equal 800.0, package_fact[:excess]
  end

  test "classifies tire cost anomalies under their matching category" do
    category = BudgetCategory.create!(name: "119 - GASTOS COM PNEUS · FROTA", sector: :frota)
    supplier = Supplier.create!(name: "Fornecedor de pneus", cnpj: SecureRandom.random_number(10**14).to_s,
      supplier_type: "other")
    center = CostCenter.create!(name: "Centro pneus", sector: :frota)
    @user.update!(sector: :fleet)

    [[Date.new(2026, 8, 12), 1000], [Date.new(2026, 9, 12), 1000], [Date.new(2026, 11, 12), 1500]].each do |date, amount|
      Invoice.create!(code: "TIRE-#{SecureRandom.hex(4)}", supplier: supplier, purchaser: @user,
        budget_category: category, date_issued: date, due_date: date + 10.days,
        invoice_numbers_attributes: [{ number: SecureRandom.hex(4), amount: amount, cost_center: center }])
    end

    fact = InvoiceDashboardInsights.new(user: @user, month: 11, year: 2026).send(:maintenance_facts).sole

    assert_equal "tire_spend", fact[:kind]
    assert_equal "tires", fact[:section]
    assert_equal category.id, fact[:category_id]
    assert_operator fact[:change_percentage], :>, 20
  end

  test "flags a plate whose fuel efficiency falls against the weighted prior three month average" do
    category = BudgetCategory.create!(name: "116 - GASTOS COM COMBUSTÍVEIS · FROTA", sector: :frota)
    [
      [Date.new(2026, 8, 12), 450, 90], [Date.new(2026, 9, 12), 500, 100],
      [Date.new(2026, 10, 12), 450, 90], [Date.new(2026, 11, 12), 400, 100]
    ].each_with_index do |(date, distance, liters), index|
      GasolaSupply.create!(external_id: "insight-fuel-#{index}", plate: "ABC-1234", registration: "INSIGHT",
        concluded_at: date.in_time_zone, fuel: "dieselS10", category: "veículo", status: "CONCLUDED",
        distance: distance, liters: liters, goal: 5)
    end

    fact = InvoiceDashboardInsights.new(user: @user, month: 11, year: 2026).send(:fuel_facts).sole

    assert_equal "Placa ABC-1234", fact[:subject]
    assert_equal 4.0, fact[:value]
    assert_equal 5.0, fact[:baseline_average]
    assert_equal(-20.0, fact[:change_percentage])
    assert_equal 25.0, fact[:consumption_change_percentage]
    assert_equal 3, fact[:baseline_months]
    assert_equal "fuel", fact[:section]
    assert_equal category.id, fact[:category_id]
  end
end
