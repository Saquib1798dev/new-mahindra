class Ct::OperatorsController < Ct::BaseController
  def relinquish_assigned
    operator = User.find(params[:id])
    Ct::Task.where(operator_id: operator.id, status: Ct::Task::ASSIGNED).each { |t| t.update_attributes(operator_id: nil, status: Ct::Task::OPEN) }

    flash[:notice] = "Removed all assigned tasks from operator #{operator.name}"
    
    if params["from_react"].to_s == "true"
      respond_to do |format|
          format.json {render json: {message: "Removed all assigned tasks from operator #{operator.name}"}, status: 200 }
        end
    else
      redirect_to ct_supervisor_operators_dashboard_path
    end
  end

  def relinquish_in_progress
    operator = User.find(params[:id])
    Ct::Task.where(operator_id: operator.id, status: Ct::Task::IN_PROGRESS).each { |t| t.update_attributes(operator_id: nil, status: Ct::Task::OPEN) }

    flash[:notice] = "Removed all in-progress tasks from operator #{operator.name}"
    redirect_to ct_supervisor_operators_dashboard_path
  end

  def workspace
    respond_to do |format|
      format.html {render layout: "application_react"}
      format.json {render json: {}}
    end
  end
end
