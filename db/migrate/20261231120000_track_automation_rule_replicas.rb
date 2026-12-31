class TrackAutomationRuleReplicas < ActiveRecord::Migration[7.1]
  def change
    add_reference :automation_rules, :replicated_from_rule,
      foreign_key: { to_table: :automation_rules, on_delete: :nullify }
    add_reference :automation_rules, :replicated_for_plan,
      index: false, foreign_key: { to_table: :action_plans, on_delete: :nullify }
    add_index :automation_rules, %i[replicated_for_plan_id replicated_from_rule_id],
      unique: true, name: "idx_automation_replicas_on_plan_and_source"
  end
end
