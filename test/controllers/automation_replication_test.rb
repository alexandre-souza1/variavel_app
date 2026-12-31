require "test_helper"
require_relative "../support/automation_setup"

class AutomationReplicationTest < ActionDispatch::IntegrationTest
  include AutomationSetup

  setup do
    setup_automation_data
    @destination = @owner.action_plans.create!(name: "Plano do novo ano")
    @destination_template = Routines::PlanTemplateBuilder.call(action_plan: @destination)
    sign_in @owner
  end

  test "replicates from an archived plan with the same finance filters and a new GEROT destination" do
    source_template = Routines::PlanTemplateBuilder.call(action_plan: @plan)
    old_indicator = @indicator.copy_to!(source_template.routine_categories.first, position: 0)
    new_indicator = old_indicator.copy_to!(@destination_template.routine_categories.last, position: 0)
    new_indicator.update!(name: "Despesa mensal revisada")
    rule = finance_rule(enabled: true, execution_hour: 14, condition_operator: "gt", condition_value: 10,
      filters: { budget_category_ids: [@category.id.to_s] },
      action_config: { routine_template_id: source_template.id.to_s, routine_indicator_id: old_indicator.id.to_s,
                       overwrite_manual: "1" }).tap(&:save!)
    create_automation_expense(100)
    post execute_automation_rule_path(rule)
    assert_equal 1, rule.automation_runs.count
    @plan.archive!
    selection = { origin: "plan:#{@plan.id}", destination_id: @destination.id, rule_ids: [rule.id] }

    get action_plan_path(@destination, view: "gerots")
    assert_select "a[href=?]", replicate_automation_rules_path(destination_id: @destination.id), text: "Replicar automações"
    get replicate_automation_rules_path, params: selection.except(:rule_ids)
    assert_response :success
    assert_select "input#replicate_rule_#{rule.id}[checked]"
    assert_select "small", text: /Despesa mensal revisada/

    assert_no_difference ["AutomationRun.count", "RoutineValue.count", "Task.count", "Notification.count"] do
      assert_difference "AutomationRule.count", 1 do
        post create_replicas_automation_rules_path, params: selection
      end
    end
    assert_redirected_to automation_rules_path
    replica = AutomationRule.find_by!(replicated_from_rule_id: rule.id, replicated_for_plan_id: @destination.id)
    assert_equal rule.filters, replica.filters
    assert_equal rule.user, replica.user
    assert_equal rule.schedule, replica.schedule
    assert_equal 14, replica.execution_hour
    assert_equal 10, replica.condition_value
    assert_equal "gt", replica.condition_operator
    assert_equal({ "routine_template_id" => @destination_template.id.to_s, "routine_indicator_id" => new_indicator.id.to_s,
                   "overwrite_manual" => "1" }, replica.action_config)
    assert_not replica.enabled?
    assert_nil replica.next_run_at
    assert_empty replica.automation_runs
    assert rule.reload.enabled?
    assert_equal old_indicator.id.to_s, rule.action_config["routine_indicator_id"]
    follow_redirect!
    assert_select ".automation-card small", text: "Replicada para #{@destination.name}"

    replica.update!(name: "Ajustada")
    assert_no_difference "AutomationRule.count" do
      post create_replicas_automation_rules_path, params: selection
    end
    assert_redirected_to automation_rules_path

    travel_to Time.zone.local(2027, 1, 8, 10)
    new_gerot = @destination_template.routines.create!(title: "GEROT de janeiro", action_plan: @destination,
      created_by: @owner, period_start: Date.current.beginning_of_month, period_end: Date.current.end_of_month)
    create_automation_expense(175)
    post execute_automation_rule_path(replica)
    assert_redirected_to automation_rule_path(replica)
    value = new_gerot.routine_values.find_by!(routine_indicator: new_indicator)
    assert_equal 175, value.value.to_d
    assert_equal replica.id, value.automation_rule_id
  end

  test "replicates selected task rules and maps the plan filter and bucket" do
    source_bucket = @plan.buckets.first
    source_bucket.update!(name: "1.1\tDocumentos")
    target_bucket = @destination.buckets.first
    target_bucket.update!(name: "1.1 - Documentos atualizados")
    rule = task_rule(action_key: "create_task", action_config: { title: "Revisar tarefas", bucket_id: source_bucket.id }).tap(&:save!)
    task_rule(name: "Outra regra").save!

    assert_difference "AutomationRule.count", 1 do
      post create_replicas_automation_rules_path, params: {
        origin: "plan:#{@plan.id}", destination_id: @destination.id, rule_ids: [rule.id]
      }
    end
    replica = AutomationRule.find_by!(replicated_from_rule_id: rule.id)
    assert_equal @destination.id.to_s, replica.filters["action_plan_id"]
    assert_equal target_bucket.id.to_s, replica.action_config["bucket_id"]
  end

  test "requires an unambiguous indicator and supports replicating independent GEROT rules" do
    rule = finance_rule.tap(&:save!)
    selection = { origin: "template:#{@template.id}", destination_id: @destination.id, rule_ids: [rule.id] }
    get replicate_automation_rules_path, params: selection.except(:rule_ids)
    assert_response :success
    assert_select "input#replicate_rule_#{rule.id}[disabled]"
    assert_no_difference "AutomationRule.count" do
      post create_replicas_automation_rules_path, params: selection
      assert_response :unprocessable_entity
    end

    category = @destination_template.routine_categories.first
    category.bucket.update!(name: @indicator.routine_category.name)
    attrs = @indicator.attributes.slice("name", "response_frequency", "value_type", "position")
    target = category.routine_indicators.create!(attrs)
    assert_difference "AutomationRule.count", 1 do
      post create_replicas_automation_rules_path, params: selection
    end
    assert_equal target.id.to_s, AutomationRule.find_by!(replicated_from_rule_id: rule.id).action_config["routine_indicator_id"]
  end

  test "rejects inaccessible rules and plans for selection even on a direct submission" do
    rule = task_rule.tap(&:save!)
    other_user = users(:two)
    other_plan = other_user.action_plans.create!(name: "Plano fora da gerência", public: true)
    other_rule = task_rule(user: other_user, filters: { status: "pending" }).tap(&:save!)
    selection = { origin: "plan:#{@plan.id}", destination_id: @destination.id, rule_ids: [rule.id] }

    assert_no_difference "AutomationRule.count" do
      post create_replicas_automation_rules_path, params: selection.merge(destination_id: other_plan.id)
      assert_response :not_found
      sign_in @owner
      post create_replicas_automation_rules_path, params: selection.merge(rule_ids: [rule.id, other_rule.id])
      assert_response :not_found
      sign_in @owner
      post create_replicas_automation_rules_path, params: selection.merge(destination_id: @plan.id)
      assert_response :unprocessable_entity
    end
  end
end
