require "test_helper"

class PlanGerotModelsTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @user.update!(name: "Gestor", role: :admin)
    @plan = @user.action_plans.create!(name: "Plano com modelo único", sector: @user.sector)
    @source = RoutineTemplate.create!(name: "Modelo independente para adaptação", sector: @user.sector)
    @category = @source.routine_categories.create!(name: "Qualidade", position: 0)
    @indicator = @category.routine_indicators.create!(name: "Refugo", position: 0, value_type: :decimal, calculation_type: :ranged, goal_direction: :less_or_equal)
    @indicator.routine_indicator_targets.create!(goal: "5", starts_at: Date.new(2026, 1, 1))
  end

  test "plan model is created from buckets with one model per plan" do
    get action_plan_path(@plan, view: "gerots")
    assert_select "a[href=?]", new_action_plan_gerot_template_path(@plan)
    get new_action_plan_gerot_generator_path(@plan)
    assert_redirected_to new_action_plan_gerot_template_path(@plan)
    get new_action_plan_gerot_template_path(@plan)
    assert_response :success
    assert_select ".routine-template-form-page h1, .routine-template-form-page h2", count: 1, text: "Novo modelo de GEROT"
    assert_select "input[type=submit][value=?]", "Criar modelo"
    assert_select ".routine-template-form-page a[href=?]", action_plan_path(@plan, view: "gerots"), text: "Cancelar"
    assert_select "input[name='routine_template[sector]']", count: 0
    assert_difference("RoutineTemplate.count", 1) do
      post action_plan_gerot_template_path(@plan), params: { routine_template: { name: "Modelo do plano", sector: "hr" } }
    end
    model = @plan.reload.gerot_template
    assert_equal @plan.sector, model.sector
    assert_equal @plan.buckets.pluck(:id).sort, model.routine_categories.pluck(:bucket_id).sort
    assert_equal @plan.buckets.pluck(:name), model.routine_categories.pluck(:name)
    get edit_action_plan_gerot_template_path(@plan)
    assert_response :success
    assert_select ".routine-template-form-page h1, .routine-template-form-page h2", count: 1, text: "Editar modelo de GEROT"
    assert_select "input[type=submit][value=?]", "Salvar alterações"
    assert_no_difference("RoutineTemplate.count") do
      post action_plan_gerot_template_path(@plan), params: { routine_template: { name: "Segundo modelo" } }
    end
    assert_equal "Modelo do plano", model.reload.name
    duplicate = RoutineTemplate.new(name: "Modelo duplicado", action_plan: @plan, sector: @plan.sector)
    assert_not duplicate.valid?
    assert duplicate.errors[:action_plan_id].any?
  end

  test "a duplicate model name shows a Portuguese error and keeps the plan form" do
    assert_no_difference("RoutineTemplate.count") do
      post action_plan_gerot_template_path(@plan), params: { routine_template: { name: @source.name } }
    end

    assert_response :unprocessable_entity
    assert_select ".routine-template-form-page [role=alert] li", text: "Nome já está em uso. Escolha outro nome para o modelo."
    assert_select "form[action=?]", action_plan_gerot_template_path(@plan) do
      assert_select "input[name='routine_template[name]'][value=?]", @source.name
      assert_select "input[type=submit][value=?]", "Criar modelo"
    end
  end

  test "new buckets renames sorting and empty bucket deletion update model categories" do
    model = Routines::PlanTemplateBuilder.call(action_plan: @plan)
    assert_difference(["Bucket.count", "RoutineCategory.count"], 1) do
      post action_plan_buckets_path(@plan), params: { bucket: { name: "Segurança" }, return_to_gerot_model: "1" }
    end
    assert_redirected_to action_plan_gerot_template_path(@plan)
    bucket = @plan.buckets.find_by!(name: "Segurança")
    category = model.routine_categories.find_by!(bucket: bucket)
    patch action_plan_bucket_path(@plan, bucket), params: { bucket: { name: "Segurança operacional" } }
    assert_equal "Segurança operacional", category.reload.name
    ids = [bucket.id] + @plan.buckets.work.where.not(id: bucket.id).pluck(:id)
    patch sort_buckets_action_plan_path(@plan), params: { bucket_ids: ids }
    assert_response :success
    assert_equal bucket.reload.position, category.reload.position
    assert_difference(["Bucket.count", "RoutineCategory.count", "RoutineCategoryBucket.count"], -1) { delete action_plan_bucket_path(@plan, bucket) }
    assert_equal @plan.buckets.pluck(:id).sort, model.routine_categories.pluck(:bucket_id).sort
  end

  test "model creation previews by code and imports only the checked indicators into existing buckets" do
    @category.update!(name: "1.2\tDocumentos / Autorizações")
    @category.routine_indicators.create!(name: "Outro", position: 1)
    bucket = @plan.buckets.first
    bucket.update!(name: "1.2 - Documentos e Autorizações")
    get new_action_plan_gerot_template_path(@plan, source_id: @source.id)
    assert_response :success
    assert_select "#source_id option[selected]", text: @source.name
    assert_select "#indicator-import #destination_#{@category.id} option[selected][value=?]", bucket.id.to_s
    assert_select "#indicator-import input[name='indicator_ids[]']", count: 2

    selection = { routine_template: { name: "Gerado com indicadores", description: "Anual", active: "0" },
      source_id: @source.id, indicator_ids: [@indicator.id], destination_ids: { @category.id => bucket.id } }
    assert_no_difference("Bucket.count") do
      2.times { post action_plan_gerot_template_path(@plan), params: selection }
    end
    assert_redirected_to action_plan_gerot_template_path(@plan)
    template = @plan.reload.gerot_template
    assert_not template.active?
    assert_equal "Anual", template.description
    assert_equal @plan.buckets.ids, template.routine_categories.pluck(:bucket_id)
    copy = template.routine_categories.find_by!(bucket: bucket).routine_indicators.sole
    assert_equal @indicator, copy.source_indicator
    assert_equal "5", copy.routine_indicator_targets.sole.goal
  end

  test "consolidation requires confirmation and rolls back with a failed import" do
    @category.update!(name: "1.1\tPolítica de Ativos")
    keep = @plan.buckets.first
    keep.update!(name: "1.1 - Politica de Controle de Ativos")
    task = keep.tasks.create!(title: "Preservar", creator: @user)
    legacy = @plan.buckets.create!(name: @category.name, position: 3)
    get new_action_plan_gerot_template_path(@plan, source_id: @source.id)
    assert_select "input[name=confirmed_duplicates][required][value=?]", legacy.id.to_s
    assert_select "#destination_#{@category.id} option[selected][value=?]", keep.id.to_s
    assert_select "#destination_#{@category.id} option[value=?]", legacy.id.to_s, count: 0

    selection = { routine_template: { name: "Modelo consolidado" }, source_id: @source.id,
                  indicator_ids: [@indicator.id], destination_ids: { @category.id => keep.id } }
    assert_no_difference(["Bucket.count", "RoutineTemplate.count", "RoutineIndicator.count"]) do
      post action_plan_gerot_template_path(@plan), params: selection
      assert_response :unprocessable_entity
      selection[:confirmed_duplicates] = legacy.id.to_s
      post action_plan_gerot_template_path(@plan), params: selection.merge(destination_ids: {})
      assert_response :unprocessable_entity
      assert_select "input[name='routine_template[name]'][value=?]", "Modelo consolidado"
      assert_select "#source_id option[selected]", text: @source.name
      post action_plan_gerot_template_path(@plan), params: selection.merge(indicator_ids: [])
      assert_response :unprocessable_entity
    end

    post action_plan_gerot_template_path(@plan), params: selection
    assert_redirected_to action_plan_gerot_template_path(@plan)
    assert_not Bucket.exists?(legacy.id)
    assert_equal keep.id, task.reload.bucket_id
    assert_equal @plan.buckets.ids, @plan.reload.gerot_template.routine_categories.pluck(:bucket_id)
    assert_equal @indicator, keep.reload.routine_category.routine_indicators.sole.source_indicator
  end

  test "import never removes a duplicate bucket that received a task after review" do
    keep = @plan.buckets.first
    keep.update!(name: "1.1 - Qualidade")
    legacy = @plan.buckets.create!(name: "1.1\tQualidade", position: 3)
    task = legacy.tasks.create!(title: "Em andamento", creator: @user)
    assert_no_difference(["Bucket.count", "RoutineTemplate.count", "Task.count"]) do
      post action_plan_gerot_template_path(@plan), params: {
        routine_template: { name: "Importação" }, source_id: @source.id, indicator_ids: [@indicator.id],
        destination_ids: { @category.id => keep.id }, confirmed_duplicates: legacy.id.to_s
      }
    end
    assert_response :unprocessable_entity
    assert_select "[role=alert]", text: /buckets repetidos em uso/
    assert_equal legacy.id, task.reload.bucket_id
  end

  test "copies selected indicators and dated goals from another plan into existing categories once" do
    @user.update!(role: :user)
    destination = Routines::PlanTemplateBuilder.call(action_plan: @plan)
    category = destination.routine_categories.first
    existing = category.routine_indicators.create!(name: "Indicador local", position: 7)
    previous = users(:two).action_plans.create!(name: "Frota 2026", public: true, archived_at: Time.current)
    source = Routines::PlanTemplateBuilder.call(action_plan: previous)
    origin = source.routine_categories.first
    indicator = origin.routine_indicators.create!(name: "Disponibilidade", description: "Frota disponível",
      position: 1, value_type: :percentage, calculation_type: :ranged, response_frequency: :weekly,
      goal_direction: :less_or_equal, required: true, active: false)
    indicator.labels << previous.labels.create!(name: "Frota", color: "#abcdef")
    indicator.users << users(:two)
    goal = indicator.routine_indicator_targets.create!(goal: "95", starts_at: Date.new(2026, 1, 1), ends_at: Date.new(2026, 12, 31))
    origin.routine_indicators.create!(name: "Ignorar", position: 2)
    first = origin.routine_indicators.create!(name: "Primeiro", position: 0)

    get action_plan_gerot_template_path(@plan)
    assert_select "a[href=?]", new_action_plan_gerot_template_indicator_copy_path(@plan), text: /Copiar indicadores/
    get new_action_plan_gerot_template_indicator_copy_path(@plan, source_id: source.id)
    assert_response :success
    assert_select "#source_id option[selected]", text: previous.name
    assert_select "#source_id option[value=?]", destination.id.to_s, count: 0
    assert_select "#destination_#{origin.id} option[selected][value=?]", category.id.to_s
    assert_select "input[name='indicator_ids[]'][checked]", count: 3

    selection = { source_id: source.id, indicator_ids: [indicator.id, first.id], destination_ids: { origin.id => category.id } }
    assert_no_difference(["Bucket.count", "RoutineCategory.count", "Routine.count", "RoutineValue.count", "Task.count"]) do
      assert_difference("RoutineIndicator.count", 2) do
        post action_plan_gerot_template_indicator_copy_path(@plan), params: selection
      end
    end
    assert_redirected_to action_plan_gerot_template_path(@plan)
    assert_equal [existing.name, first.name, indicator.name], category.routine_indicators.reload.map(&:name)
    copy = category.routine_indicators.last
    assert_equal indicator, copy.source_indicator
    fields = %w[name description calculation_type value_type response_frequency goal_direction required active]
    assert_equal indicator.slice(*fields), copy.slice(*fields)
    assert_empty copy.labels
    assert_empty copy.users
    copied_goal = copy.routine_indicator_targets.sole
    assert_not_equal goal.id, copied_goal.id
    assert_equal [goal.goal, goal.starts_at, goal.ends_at], [copied_goal.goal, copied_goal.starts_at, copied_goal.ends_at]
    copy.update!(name: "Ajustado no destino")
    assert_no_difference(["RoutineIndicator.count", "RoutineIndicatorTarget.count"]) do
      post action_plan_gerot_template_indicator_copy_path(@plan), params: selection
    end
    assert_equal "Ajustado no destino", copy.reload.name
    assert_equal "Disponibilidade", indicator.reload.name
  end

  test "copy requires a destination for each selected category and rolls back invalid mappings" do
    destination = Routines::PlanTemplateBuilder.call(action_plan: @plan)
    target = destination.routine_categories.first
    second = @source.routine_categories.create!(name: "Outra", position: 1)
    other = second.routine_indicators.create!(name: "Segundo", position: 0)
    path = action_plan_gerot_template_indicator_copy_path(@plan)
    selection = { source_id: @source.id, indicator_ids: [@indicator.id, other.id], destination_ids: { @category.id => target.id } }
    assert_no_difference(["RoutineIndicator.count", "RoutineIndicatorTarget.count"]) do
      post path, params: selection
      assert_response :unprocessable_entity
      assert_select "[role=alert]", text: /Outra/
      assert_select "#destination_#{@category.id} option[selected][value=?]", target.id.to_s
      post path, params: selection.merge(indicator_ids: [])
      assert_response :unprocessable_entity
      selection[:destination_ids][second.id] = @category.id
      post path, params: selection
      assert_response :not_found
    end
    post path, params: selection.merge(indicator_ids: [@indicator.id])
    assert_redirected_to action_plan_gerot_template_path(@plan)
    assert_equal [@indicator.id], target.routine_indicators.pluck(:source_indicator_id)
  end

  test "copy keeps an existing indicator when a different model uses the same name in that category" do
    template = Routines::PlanTemplateBuilder.call(action_plan: @plan)
    destination = template.routine_categories.first
    local = destination.routine_indicators.create!(name: "REFUGO", position: 3)
    assert_no_difference(["RoutineIndicator.count", "RoutineIndicatorTarget.count"]) do
      post action_plan_gerot_template_indicator_copy_path(@plan), params: {
        source_id: @source.id, indicator_ids: [@indicator.id], destination_ids: { @category.id => destination.id }
      }
    end
    assert_redirected_to action_plan_gerot_template_path(@plan)
    assert_equal local, destination.routine_indicators.sole
  end

  test "copy rejects other users' private plans, foreign indicators, and the destination itself" do
    @user.update!(role: :user, sector: :fleet)
    @plan.update!(sector: :fleet)
    @source.update!(sector: :fleet)
    destination = Routines::PlanTemplateBuilder.call(action_plan: @plan)
    target = destination.routine_categories.first
    private_plan = users(:two).action_plans.create!(name: "Reservado", sector: :warehouse, public: false)
    hidden = Routines::PlanTemplateBuilder.call(action_plan: private_plan)
    foreign = hidden.routine_categories.first.routine_indicators.create!(name: "Restrito", position: 0)
    get new_action_plan_gerot_template_indicator_copy_path(@plan)
    assert_response :success
    assert_select "#source_id option[value=?]", hidden.id.to_s, count: 0
    assert_no_difference("RoutineIndicator.count") do
      [hidden, destination, @source].each do |model|
        post action_plan_gerot_template_indicator_copy_path(@plan),
          params: { source_id: model.id, indicator_ids: [foreign.id], destination_ids: { foreign.routine_category_id => target.id } }
        assert_response :not_found
      end
    end
  end

  test "model categories cannot be created or edited separately from buckets" do
    model = Routines::PlanTemplateBuilder.call(action_plan: @plan)
    get action_plan_gerot_template_path(@plan)
    assert_response :success
    assert_select ".plan-gerot-new-bucket"
    category = model.routine_categories.first
    assert_select "a[href=?]", edit_routine_template_routine_category_path(model, category), count: 0
    assert_select "form[action=?]", routine_template_routine_category_path(model, category), count: 0
    assert_no_difference("RoutineCategory.count") do
      post routine_template_routine_categories_path(model), params: { routine_category: { name: "Categoria avulsa", position: 0 } }
    end
    assert_response :forbidden
  end

  test "buckets sharing a name still have separate categories and independent names remain unique" do
    @plan.buckets.create!(name: "A Fazer", position: @plan.buckets.count)
    model = Routines::PlanTemplateBuilder.call(action_plan: @plan)
    assert_equal 2, model.routine_categories.where(name: "A Fazer").count
    bucket = @plan.buckets.create!(name: "Segurança", position: @plan.buckets.count)
    bucket.update!(name: "A Fazer")
    assert_equal 3, model.routine_categories.where(name: "A Fazer").count
    assert_equal @plan.buckets.pluck(:id).sort, model.routine_categories.pluck(:bucket_id).sort
    duplicate = @source.routine_categories.build(name: @category.name, position: 1)
    assert_not duplicate.valid?
    assert duplicate.errors[:name].any?
  end

  test "central catalog contains independent models and independent gerots need no plan" do
    model = Routines::PlanTemplateBuilder.call(action_plan: @plan)
    get routine_templates_path
    assert_select ".template-card a[href=?]", routine_template_path(@source)
    assert_select ".template-card a[href=?]", routine_template_path(model), count: 0
    get new_routine_template_generator_path(@source)
    assert_response :success
    assert_select "input[type=date][name=period_start]"
    assert_select ".plan-gerot-task-settings", count: 0
    assert_difference("Routine.count", 1) do
      post routine_template_generator_path(@source), params: { period_start: "2026-01-01", period_end: "2026-01-31" }
    end
    routine = Routine.last
    assert_nil routine.action_plan_id
    assert_equal @source, routine.routine_template
    value = routine.routine_values.first
    assert_no_difference("Task.count") do
      patch routine_value_path(value), params: { routine_value: { value: "8" } }, as: :json
      post routine_value_routine_comments_path(value), params: { routine_comment: { body: "Registrar desvio independente" } }, as: :json
    end
    assert_response :created
  end

  test "link preparation is read only and posting without adaptation opens the page" do
    routine = independent_routine
    assert_no_difference(["RoutineTemplate.count", "Bucket.count", "RoutineCategory.count"]) do
      get new_action_plan_gerot_path(@plan, routine_id: routine.id)
    end
    assert_response :success
    assert_select "select[name='category_bucket_ids[#{@category.id}]']"
    assert_select ".plan-gerot-adaptation__source", text: /Qualidade/
    assert_nil routine.reload.action_plan_id
    post action_plan_gerots_path(@plan), params: { routine_id: routine.id }
    assert_redirected_to new_action_plan_gerot_path(@plan, routine_id: routine.id)
    assert_nil routine.reload.action_plan_id
  end

  test "adaptation preserves cell identity values comments activities targets and other independent gerots" do
    routine = independent_routine
    other = independent_routine(month: 2)
    value = routine.routine_values.first
    value.update!(value: "8", updated_by: @user)
    comment = value.routine_comments.create!(user: @user, body: "Revisar processo")
    activity = routine.routine_activities.create!(user: @user, routine_value: value, activity_type: :value_changed, previous_value: "3", new_value: "8")
    destination = @plan.buckets.find_by!(name: "A Fazer")
    assert_no_difference(["RoutineValue.count", "RoutineComment.count", "RoutineActivity.count", "Task.count"]) do
      connect(routine, @category.id.to_s => destination.id)
    end
    assert_redirected_to action_plan_path(@plan, view: "gerots", year: 2026)
    assert_equal @plan, routine.reload.action_plan
    assert_equal @plan.reload.gerot_template, routine.routine_template
    assert_equal value.id, value.reload.id
    assert_equal "8", value.value
    assert_equal comment, value.routine_comments.first
    assert_equal activity, value.routine_activities.first
    copy = value.routine_indicator
    assert_not_equal @indicator.id, copy.id
    assert_equal @indicator, copy.source_indicator
    assert_equal destination, copy.routine_category.bucket
    assert_equal "5", copy.target_for(value.reference_date).goal
    assert_equal [copy.id], routine.selected_indicator_ids
    assert_equal @source, other.reload.routine_template
    assert_nil other.action_plan_id
    assert_equal @indicator, other.routine_values.first.routine_indicator
    assert_no_difference("RoutineIndicator.count") { connect(other, @category.id.to_s => destination.id) }
    assert_equal copy, other.reload.routine_values.first.routine_indicator
  end

  test "multiple categories can be grouped in one existing bucket" do
    second = @source.routine_categories.create!(name: "Segurança", position: 1)
    safety = second.routine_indicators.create!(name: "Acidentes", position: 0, calculation_type: :plus, value_type: :integer)
    routine = independent_routine
    bucket = @plan.buckets.find_by!(name: "A Fazer")
    connect(routine, @category.id.to_s => bucket.id, second.id.to_s => bucket.id)
    assert_response :redirect
    categories = routine.reload.selected_indicators.map(&:routine_category).uniq
    assert_equal 1, categories.size
    assert_equal bucket, categories.first.bucket
    assert_equal [@indicator.id, safety.id].sort, categories.first.routine_indicators.pluck(:source_indicator_id).sort
  end

  test "adapting a previously linked gerot preserves existing tasks and their history" do
    routine = independent_routine
    routine.update_column(:action_plan_id, @plan.id)
    value = routine.routine_values.first
    bucket = @plan.buckets.find_by!(name: "A Fazer")
    task = bucket.tasks.create!(title: "Ação existente", creator: @user, routine_value: value)
    comment = task.comments.create!(content: "Histórico da ação", user: @user)
    assert_no_difference(["Task.count", "Comment.count", "RoutineValue.count"]) do
      Routines::PlanLinker.call(routine: routine, action_plan: @plan, bucket_ids: { @category.id.to_s => bucket.id })
    end
    assert_equal @plan.reload.gerot_template, routine.reload.routine_template
    assert_equal task, value.reload.generated_tasks.first
    assert_equal value, task.reload.routine_value
    assert_equal bucket, task.bucket
    assert_equal comment, task.comments.first
  end

  test "a gerot without categories can be adapted after reviewing the page" do
    empty = RoutineTemplate.create!(name: "Modelo independente vazio", sector: @plan.sector)
    routine = Routines::Generator.call(template: empty, created_by: @user, period_start: Date.new(2026, 3, 1), period_end: Date.new(2026, 3, 31))
    get new_action_plan_gerot_path(@plan, routine_id: routine.id)
    assert_response :success
    post action_plan_gerots_path(@plan), params: { routine_id: routine.id, adaptation_reviewed: "1" }
    assert_response :redirect
    assert_equal @plan.reload.gerot_template, routine.reload.routine_template
    assert_equal @plan, routine.action_plan
  end

  test "adaptation can create a bucket and preserves legacy goal formats" do
    @indicator.routine_indicator_targets.first.update_column(:goal, "5,0")
    routine = independent_routine
    connect(routine, @category.id.to_s => "new")
    assert_response :redirect
    category = routine.reload.routine_values.first.routine_indicator.routine_category
    assert_equal "Qualidade", category.bucket.name
    assert_equal "5,0", category.routine_indicators.first.routine_indicator_targets.first.goal
  end

  test "missing and foreign bucket mappings cannot partially connect a gerot" do
    routine = independent_routine
    assert_no_difference(["RoutineTemplate.count", "RoutineIndicator.count", "Bucket.count"]) { connect(routine, @category.id.to_s => "") }
    assert_response :unprocessable_entity
    assert_nil routine.reload.action_plan_id
    other = @user.action_plans.create!(name: "Outro plano")
    assert_no_difference(["RoutineTemplate.count", "RoutineIndicator.count", "Bucket.count"]) { connect(routine, @category.id.to_s => other.buckets.first.id) }
    assert_response :not_found
    assert_nil routine.reload.action_plan_id
  end

  test "an overlapping period rolls back the adaptation" do
    first = independent_routine
    destination = @plan.buckets.find_by!(name: "A Fazer")
    connect(first, @category.id.to_s => destination.id)
    other_source = RoutineTemplate.create!(name: "Outro modelo independente", sector: @plan.sector)
    category = other_source.routine_categories.create!(name: "Outra categoria", position: 0)
    category.routine_indicators.create!(name: "Outro KPI", position: 0)
    second = Routines::Generator.call(template: other_source, created_by: @user, period_start: first.period_start, period_end: first.period_end)
    assert_no_difference(["RoutineIndicator.count", "Bucket.count"]) { connect(second, category.id.to_s => "new") }
    assert_response :unprocessable_entity
    assert_nil second.reload.action_plan_id
    assert_equal other_source, second.routine_template
  end

  test "readers can view the model but cannot change indicators or connect gerots" do
    model = Routines::PlanTemplateBuilder.call(action_plan: @plan)
    reader = users(:two)
    reader.update!(name: "Leitor", role: :user)
    sign_in reader
    get action_plan_gerot_template_path(@plan)
    assert_response :success
    assert_select ".plan-gerot-new-bucket", count: 0
    assert_select "a[href=?]", new_action_plan_gerot_template_indicator_copy_path(@plan), count: 0
    get new_action_plan_gerot_template_indicator_copy_path(@plan)
    assert_response :forbidden
    post action_plan_gerot_template_indicator_copy_path(@plan), params: { source_id: @source.id }
    assert_response :forbidden
    get edit_action_plan_gerot_template_path(@plan)
    assert_response :forbidden
    category = model.routine_categories.first
    assert_no_difference("RoutineIndicator.count") do
      post routine_template_routine_category_routine_indicators_path(model, category), params: { routine_indicator: { name: "KPI proibido" } }
    end
    assert_response :forbidden
    get new_action_plan_gerot_path(@plan)
    assert_response :forbidden
  end

  private

  def independent_routine(month: 1)
    first = Date.new(2026, month, 1)
    Routines::Generator.call(template: @source, created_by: @user, period_start: first, period_end: first.end_of_month)
  end

  def connect(routine, mappings)
    post action_plan_gerots_path(@plan), params: { routine_id: routine.id, category_bucket_ids: mappings }
  end
end
