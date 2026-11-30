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
end
