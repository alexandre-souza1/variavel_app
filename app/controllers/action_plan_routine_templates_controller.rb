class ActionPlanRoutineTemplatesController < ApplicationController
  include IndicatorImport

  before_action :authenticate_user!
  before_action :set_plan
  before_action :require_management, except: :show
  before_action :load_indicator_source, only: [:new, :create]

  def new
    return redirect_to action_plan_gerot_template_path(@action_plan) if @action_plan.gerot_template

    @routine_template = @action_plan.build_gerot_template(name: "GEROT — #{@action_plan.name}", sector: @action_plan.sector)
    prepare_import
    render "routine_templates/new"
  end

  def create
    if @source
      read_indicator_selection
      copied = Routines::PlanTemplateImport.call(action_plan: @action_plan, attributes: template_params.to_h,
        source: @source, indicator_ids: @selected_ids, bucket_ids: @destination_ids,
        confirmed_duplicates: params[:confirmed_duplicates])
      notice = helpers.pluralize(copied, "indicador importado", "indicadores importados") + " para o modelo do plano."
    else
      Routines::PlanTemplateBuilder.call(action_plan: @action_plan, attributes: template_params.to_h)
      notice = "Modelo criado com uma categoria para cada bucket. Cadastre os indicadores para gerar os GEROTs."
    end
    redirect_to action_plan_gerot_template_path(@action_plan), notice: notice
  rescue ActiveRecord::RecordInvalid => error
    @routine_template = @action_plan.build_gerot_template(template_params)
    @routine_template.errors.add(:base, error.record.errors.full_messages.to_sentence)
    prepare_import
    render "routine_templates/new", status: :unprocessable_entity
  end

  def show
    @routine_template = @action_plan.gerot_template || raise(ActiveRecord::RecordNotFound)
    ActiveRecord::Associations::Preloader.new(
      records: [@routine_template],
      associations: { routine_categories: { routine_indicators: :labels } }
    ).call
    @can_manage_template = @action_plan.manageable_by?(current_user)
    render "routine_templates/show"
  end

  def edit
    @routine_template = @action_plan.gerot_template || raise(ActiveRecord::RecordNotFound)
    render "routine_templates/edit"
  end

  def update
    @routine_template = @action_plan.gerot_template || raise(ActiveRecord::RecordNotFound)
    if @routine_template.update(template_params)
      redirect_to action_plan_gerot_template_path(@action_plan), notice: "Modelo do plano atualizado."
    else
      render "routine_templates/edit", status: :unprocessable_entity
    end
  end

  private

  def prepare_import
    prepare_source_options
    return unless @source

    structure = ActionPlans::BucketStructure.new(@action_plan.buckets.work.order(:id))
    @duplicate_buckets = structure.duplicates
    prepare_indicator_selection(structure.canonical)
  end

  def set_plan
    @action_plan = ActionPlan.visible_to(current_user).find(params[:action_plan_id])
  end

  def require_management
    head :forbidden unless @action_plan.manageable_by?(current_user)
  end

  def template_params
    params.require(:routine_template).permit(:name, :description, :active)
  end
end
