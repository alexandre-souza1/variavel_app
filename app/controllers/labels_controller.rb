class LabelsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_editable_action_plan, only: :destroy

  def create
    attributes = label_params
    plan = editable_action_plans.find_by(id: attributes.delete(:action_plan_id))
    unless plan
      return render json: { errors: ["Action plan inválido"] }, status: :unprocessable_entity
    end

    label = plan.with_lock do
      if params[:reuse_existing] == true
        attributes[:name] = attributes[:name].to_s.strip
        existing = plan.labels.find_by("LOWER(name) = LOWER(?)", attributes[:name])
      end
      existing || plan.labels.create(attributes)
    end

    if label.persisted?
      render json: label
    else
      render json: { errors: label.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    label = @action_plan.labels.find(params[:id])
    tasks_count = label.task_labels.count

    ActiveRecord::Base.transaction do
      TaskLabel.where(label_id: label.id).delete_all
      label.destroy!
    end

    message = if tasks_count.positive?
                "Etiqueta excluída e removida de #{tasks_count} tarefa(s)."
              else
                "Etiqueta excluída com sucesso."
              end

    redirect_to action_plan_path(@action_plan, view: "labels"), notice: message
  rescue ActiveRecord::RecordNotFound
    redirect_to action_plans_path, alert: "Etiqueta não encontrada."
  end

  private

  def editable_action_plans
    return ActionPlan.all if current_user.admin?

    current_user.action_plans
  end

  def set_editable_action_plan
    @action_plan = editable_action_plans.find(params[:action_plan_id])
  end

  def label_params
    params.require(:label).permit(:name, :color, :action_plan_id)
  end
end
