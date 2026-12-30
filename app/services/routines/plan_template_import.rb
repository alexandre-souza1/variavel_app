module Routines
  class PlanTemplateImport
    def self.call(action_plan:, attributes:, source:, indicator_ids:, bucket_ids:, confirmed_duplicates:)
      action_plan.with_lock do
        next 0 if action_plan.gerot_template
        if indicator_ids.empty?
          action_plan.errors.add(:base, "Selecione pelo menos um indicador para importar.")
          raise ActiveRecord::RecordInvalid, action_plan
        end

        structure = ActionPlans::BucketStructure.new(action_plan.buckets.work.order(:id).lock)
        consolidate!(action_plan, structure, confirmed_duplicates)

        template = PlanTemplateBuilder.call(action_plan: action_plan, attributes: attributes)
        categories = template.routine_categories.pluck(:bucket_id, :id).to_h
        destination_ids = bucket_ids.transform_values do |id|
          categories[id.to_i] if id.present?
        end
        PlanIndicatorCopier.call(action_plan: action_plan, source: source,
          indicator_ids: indicator_ids, destination_ids: destination_ids)
      end
    end

    def self.consolidate!(plan, structure, confirmation)
      return if structure.duplicates.empty?

      ids = structure.duplicates.keys.map(&:id)
      unless ids.join(",") == confirmation
        plan.errors.add(:base, "Confira os buckets repetidos e confirme a remoção dos vazios.")
        raise ActiveRecord::RecordInvalid, plan
      end

      if Task.exists?(bucket_id: ids) || RoutineCategory.exists?(bucket_id: ids) ||
          RoutineCategoryBucket.exists?(bucket_id: ids) ||
          AutomationRule.where("action_config ->> 'bucket_id' IN (?)", ids.map(&:to_s)).exists?
        plan.errors.add(:base, "Há buckets repetidos em uso. Revise as tarefas e os vínculos no plano antes de consolidar.")
        raise ActiveRecord::RecordInvalid, plan
      end

      # The locked buckets have no dependents. Never cascade a removal to tasks.
      plan.buckets.where(id: ids).delete_all
      structure.canonical.each_with_index do |bucket, index|
        bucket.update_columns(position: index, updated_at: Time.current) if bucket.position != index
      end
    end
    private_class_method :consolidate!
  end
end
