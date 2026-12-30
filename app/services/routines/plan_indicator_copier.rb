module Routines
  class PlanIndicatorCopier
    def self.call(action_plan:, source:, indicator_ids:, destination_ids:)
      action_plan.with_lock do
        template = action_plan.gerot_template || raise(ActiveRecord::RecordNotFound)
        raise ActiveRecord::RecordNotFound if source == template

        indicators = RoutineIndicator.joins(:routine_category)
          .where(routine_categories: { routine_template_id: source.id })
          .preload(:routine_category, :routine_indicator_targets)
          .order("routine_categories.position", "routine_categories.id", :position, :id)
          .find(indicator_ids)

        indicators.group_by(&:routine_category).sum do |category, selected|
          destination_id = destination_ids[category.id.to_s]
          if destination_id.blank?
            template.errors.add(:base, "Escolha a categoria de destino para #{category.name}.")
            raise ActiveRecord::RecordInvalid, template
          end

          destination = template.routine_categories.find(destination_id)
          existing = destination.routine_indicators.pluck(:source_indicator_id, :name, :position)
          copied_ids = existing.map(&:first).to_set
          names = existing.map { |_, name, _| name.squish.downcase }.to_set
          position = (existing.map(&:last).max || -1) + 1
          pending = selected.select do |indicator|
            !copied_ids.include?(indicator.id) && names.add?(indicator.name.squish.downcase)
          end
          pending.each_with_index do |indicator, index|
            indicator.copy_to!(destination, position: position + index)
          end
          pending.size
        end
      end
    end
  end
end
