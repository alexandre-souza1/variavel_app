class ActionPlanIndicatorCopiesController < ApplicationController
  include IndicatorImport

  before_action :authenticate_user!
  before_action :set_plan
  before_action :load_sources

  def new
    prepare_selection
  end

  def create
    read_indicator_selection
    unless @source && @selected_ids.any?
      return render_selection_error("Escolha um modelo de origem e selecione pelo menos um indicador.")
    end

    copied = Routines::PlanIndicatorCopier.call(action_plan: @action_plan, source: @source,
      indicator_ids: @selected_ids, destination_ids: @destination_ids)
    message = if copied.zero?
      "Todos os indicadores selecionados já existem nas categorias de destino."
    else
      helpers.pluralize(copied, "indicador copiado", "indicadores copiados") + " para o modelo do plano."
    end
    redirect_to action_plan_gerot_template_path(@action_plan), notice: message, status: :see_other
  rescue ActiveRecord::RecordInvalid => error
    render_selection_error(error.record.errors.full_messages.to_sentence)
  end

  private

  def set_plan
    @action_plan = ActionPlan.visible_to(current_user).find(params[:action_plan_id])
    head :forbidden unless @action_plan.manageable_by?(current_user)
  end

  def load_sources
    @template = @action_plan.gerot_template || raise(ActiveRecord::RecordNotFound)
    load_indicator_source
  end

  def prepare_selection
    prepare_source_options
    prepare_indicator_selection(@template.routine_categories.order(:id))
  end

  def render_selection_error(message)
    @error_message = message
    prepare_selection
    render :new, status: :unprocessable_entity
  end
end
