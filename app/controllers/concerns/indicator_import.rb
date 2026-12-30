module IndicatorImport
  private

  def load_indicator_source
    @sources = RoutineTemplate.visible_to(current_user).where.not(id: @action_plan.gerot_template&.id)
      .joins(routine_categories: :routine_indicators).distinct.order(:name)
    source_id = params.permit(:source_id)[:source_id]
    @source = @sources.find(source_id) if source_id.present?
  end

  def read_indicator_selection
    @selected_ids = Array(params.permit(indicator_ids: [])[:indicator_ids]).compact_blank.map(&:to_s).uniq
    return unless @source

    category_ids = @source.routine_category_ids.map(&:to_s)
    @destination_ids = params.fetch(:destination_ids, ActionController::Parameters.new).permit(*category_ids).to_h
  end

  def prepare_source_options
    plans, independent = @sources.preload(:action_plan).partition(&:action_plan_id?)
    plan_names = plans.map { |model| model.action_plan.name }.tally
    plan_options = plans.map do |model|
      name = model.action_plan.name
      [plan_names[name] > 1 ? "#{name} — #{model.name}" : name, model.id]
    end
    @source_options = {
      "Planos de ação" => plan_options.sort_by(&:first),
      "Modelos independentes" => independent.map { |model| [model.name, model.id] }
    }.reject { |_, options| options.empty? }
  end

  def prepare_indicator_selection(destinations)
    return unless @source

    @categories = @source.routine_categories.order(:id).preload(:routine_indicators)
      .select { |category| category.routine_indicators.any? }
    structure = ActionPlans::BucketStructure.new(destinations)
    names = structure.buckets.map(&:name).tally
    @destination_options = structure.buckets.map do |category|
      label = names[category.name] > 1 ? "#{category.name} (posição #{category.position})" : category.name
      [label, category.id]
    end
    @destination_ids ||= {}
    @categories.each do |category|
      @destination_ids[category.id.to_s] ||= structure.match(category.name)&.id
    end
  end
end
