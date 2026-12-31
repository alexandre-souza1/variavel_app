module Automations
  class PlanReplication
    Entry = Struct.new(:rule, :replica, :changes, :error, :already_copied, keyword_init: true) do
      def available?
        !already_copied && error.nil?
      end
    end

    def initialize(rules:, source_plan:, source_template:, destination:)
      @rules = rules
      @source_plan = source_plan
      @source_template = source_template
      @destination = destination
    end

    def entries(rule_ids = nil)
      source_buckets = (@source_plan ? @source_plan.buckets.work : Bucket.none).index_by { |bucket| bucket.id.to_s }
      linked = linked_rules(source_buckets.keys)
      rules = if rule_ids
        linked.find(rule_ids)
      else
        linked.includes(:user).order(:name, :id).to_a
      end

      already_copied = AutomationRule.where(replicated_for_plan_id: @destination.id, replicated_from_rule_id: rules.map(&:id))
        .pluck(:replicated_from_rule_id).to_set
      target_template = @destination.gerot_template
      target_indicators = indicators_for(target_template).select(&:active?)
      source_indicators = indicators_for(@source_template).index_by { |indicator| indicator.id.to_s }
      target_buckets = ActionPlans::BucketStructure.new(@destination.buckets.work)

      rules.map do |rule|
        next Entry.new(rule: rule, already_copied: true) if already_copied.include?(rule.id)

        build_entry(rule, source_buckets, source_indicators, target_template, target_indicators, target_buckets)
      end
    end

    def copy!(rule_ids)
      @destination.with_lock(requires_new: true) do
        raise Invalid, "Escolha um plano de destino ativo." if @destination.archived?

        pending = entries(rule_ids).reject(&:already_copied)
        pending.each do |entry|
          raise Invalid, "#{entry.rule.name}: #{entry.error}" unless entry.available?

          entry.replica.save!
        end
        pending.size
      end
    end

    private

    def linked_rules(bucket_ids)
      indicator_rules = @rules.where(action_key: "update_indicator")
        .where("action_config ->> 'routine_template_id' = ?", @source_template&.id&.to_s)
      return indicator_rules unless @source_plan

      task_filters = @rules.where(source_key: "tasks")
        .where("filters ->> 'action_plan_id' = ?", @source_plan.id.to_s)
      task_actions = @rules.where(action_key: "create_task")
        .where("action_config ->> 'bucket_id' IN (?)", bucket_ids)
      indicator_rules.or(task_filters).or(task_actions)
    end

    def build_entry(rule, source_buckets, source_indicators, target_template, target_indicators, target_buckets)
      replica = rule.dup
      replica.assign_attributes(enabled: false, next_run_at: nil,
        replicated_from_rule_id: rule.id, replicated_for_plan_id: @destination.id)
      changes = []

      if rule.source_key == "tasks" && @source_plan && rule.filters["action_plan_id"].to_s == @source_plan.id.to_s
        replica.filters = rule.filters.merge("action_plan_id" => @destination.id.to_s)
        changes << "Consultar tarefas em #{@destination.name}"
      end
      if rule.action_key == "create_task" && (source_bucket = source_buckets[rule.action_config["bucket_id"].to_s])
        bucket = target_buckets.match(source_bucket.name)
        raise Invalid, "Confira o bucket «#{source_bucket.name}» no plano de destino." unless bucket

        replica.action_config = rule.action_config.merge("bucket_id" => bucket.id.to_s)
        changes << "Criar tarefa em #{@destination.name} / #{bucket.name}"
      end
      if rule.action_key == "update_indicator" && @source_template && rule.action_config["routine_template_id"].to_s == @source_template.id.to_s
        raise Invalid, "Crie o modelo de GEROT do plano de destino." unless target_template

        source = source_indicators[rule.action_config["routine_indicator_id"].to_s]
        raise Invalid, "O indicador de origem está indisponível." unless source

        match = matching_indicator(source, target_indicators)
        unless match
          raise Invalid, "Confira se há um único indicador ativo correspondente a «#{source.name}» no modelo de destino."
        end

        replica.action_config = rule.action_config.merge("routine_template_id" => target_template.id.to_s,
          "routine_indicator_id" => match.id.to_s)
        changes << "Preencher #{target_template.name} / #{match.routine_category.name} / #{match.name}"
      end

      error = replica.errors.full_messages.to_sentence unless replica.valid?
      Entry.new(rule: rule, replica: replica, changes: changes, error: error)
    rescue Invalid => error
      Entry.new(rule: rule, changes: changes, error: error.message)
    end

    def indicators_for(template)
      return [] unless template

      RoutineIndicator.joins(:routine_category).where(routine_categories: { routine_template_id: template.id })
        .includes(:routine_category).to_a
    end

    def matching_indicator(source, candidates)
      copies = candidates.select { |indicator| indicator.source_indicator_id == source.id }
      return copies.first if copies.one?

      candidates = copies if copies.any?
      named = candidates.select do |indicator|
        indicator.name.squish.casecmp?(source.name.squish) &&
          indicator.routine_category.name.squish.casecmp?(source.routine_category.name.squish) &&
          indicator.response_frequency == source.response_frequency &&
          indicator.value_type == source.value_type
      end
      named.first if named.one?
    end
  end
end
