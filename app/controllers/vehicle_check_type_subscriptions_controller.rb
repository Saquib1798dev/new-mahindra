class VehicleCheckTypeSubscriptionsController < DesktopController
  before_action :management_login_required
  
  before_action :set_task_type

  def show_vehicle_check_type_subscriptions_list
    @vehicle_check_in_task_lists= VehicleCheckInApprovalTaskType.fetch_vehicle_check_in_approval_task_types(current_user.employed_by.id)
  end

  def create_vehicle_check_task_type_mapping
    @vehicle_check_in_task_lists= VehicleCheckInApprovalTaskType.fetch_vehicle_check_in_approval_task_types(current_user.employed_by.id)
    @task_types = Ct::TaskType.where(active: true, company_id: current_user.employed_by.id, category:CategoryCode.fetch_approval_task)
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def create_vehicle_check_task_type
    params[:vehicle_check_type].delete_if{|k,v| v.blank?}
    params[:vehicle_check_type][:current_user_id] = current_user.id
      if params[:vehicle_check_type].key?(:id)
      @vehicle_check_task_type = VehicleCheckInApprovalTaskType.find(params[:vehicle_check_type][:id])
      else
      @vehicle_check_task_type = VehicleCheckInApprovalTaskType.new(params[:vehicle_check_type])
      end
    respond_to do |format|
        status = (params[:vehicle_check_type].key?(:id) ? @vehicle_check_task_type.update_attributes(params[:vehicle_check_type]) : @vehicle_check_task_type.save)
        format.json { render json: (status ? 
          {id:@vehicle_check_task_type.id, vehicle_check_type_name: @vehicle_check_task_type.vehicle_check_type_name , task_type_name:@vehicle_check_task_type.task_type.name} : 
          @vehicle_check_task_type.errors)}
    end
  end

  def destroy_vehicle_check_type_subscriptions
    @vehicle_check_task_type = VehicleCheckInApprovalTaskType.find(params[:id])
    @vehicle_check_task_type.destroy

    respond_to do |format|
      format.html { redirect_to show_vehicle_check_type_subscriptions_list_path }
      format.json { head :ok }
    end
  end


  private
  def set_task_type
      @task_type_flag = TASK
  end
end