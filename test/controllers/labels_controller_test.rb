require "test_helper"

class LabelsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:one)
  end

  test "should get create" do
    post labels_url, params: { label: { name: "Nova etiqueta", color: "#000000", action_plan_id: action_plans(:one).id } }
    assert_response :success
  end

  test "creating a label from the composer reuses the same plan label on retry" do
    users(:one).update!(role: :user)
    plan = action_plans(:one)
    get action_plan_path(plan, view: "kanban")
    assert_select ".kanban-column [data-new-task-target=createLabelButton]"
    assert_select ".action-plan-inbox-panel [data-new-task-target=createLabelButton]", count: 0

    attributes = { name: "  Prioridade  ", color: "#ef4444", action_plan_id: plan.id }
    assert_difference("Label.count", 1) do
      post labels_url, params: { label: attributes, reuse_existing: true }, as: :json
      assert_response :success
      label = plan.labels.find_by!(name: "Prioridade")
      assert_equal label.id, response.parsed_body["id"]

      retry_attributes = attributes.merge(name: "PRIORIDADE", color: "#22c55e")
      post labels_url, params: { label: retry_attributes, reuse_existing: true }, as: :json
      assert_response :success
      assert_equal label.id, response.parsed_body["id"]
      assert_equal label.color, response.parsed_body["color"]
    end
  end

  test "viewers can select existing labels but cannot create them" do
    users(:one).update!(role: :user)
    plan = action_plans(:two)
    get action_plan_path(plan, view: "kanban")
    assert_select ".kanban-column [data-new-task-target=badge][value=?]", labels(:two).id.to_s
    assert_select "[data-new-task-target=createLabelButton]", count: 0

    assert_no_difference("Label.count") do
      post labels_url, params: { label: { name: "Prioridade", color: "#ef4444", action_plan_id: plan.id },
                                reuse_existing: true }, as: :json
    end
    assert_response :unprocessable_entity
  end

  test "destroy removes a label from its tasks before deleting it" do
    label = labels(:one)
    task = tasks(:one)

    assert_equal 1, task.task_labels.where(label: label).count

    assert_difference -> { Label.count }, -1 do
      delete action_plan_label_url(label.action_plan, label)
    end

    assert_response :redirect
    assert_not Label.exists?(label.id)
    assert_empty task.reload.task_labels.where(label_id: label.id)
  end
end
