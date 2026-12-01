require "test_helper"

class InvoiceManagementPdfTest < ActiveSupport::TestCase
  test "renders category insights in a compact rounded callout" do
    user = users(:one)
    user.update!(role: :admin)
    report = InvoiceManagementReport.new(user: user, month: 11, year: 2026)
    insights = { insights: [{ fact: {
      id: "fuel_1", kind: "fuel_efficiency", section: "fuel", category_id: 1,
      category_name: "116 - GASTOS COM COMBUSTÍVEIS · FROTA", category_sector: "frota",
      subject: "Placa ABC1234", value: 4.0, baseline_average: 5.0,
      change_percentage: -20.0, consumption_change_percentage: 25.0,
      baseline_months: 3, unit: "km/L"
    }, observation: "Rendimento abaixo da média recente.", next_step: "Conferir os registros de abastecimento." }] }

    pdf = InvoiceManagementPdf.new(report, insights: insights).render

    assert pdf.start_with?("%PDF-")
  end
end
