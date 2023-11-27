class HoldTypeSubscriptionsController < DesktopController
  before_filter :management_login_required, except:[:edit_hold_status, :update_hold_status]
  before_filter :privilege_check_for_hold_status, only:[:edit_hold_status, :update_hold_status]
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu_to_hold_types
  before_filter :set_task_type

  def show_hold_type_subscriptions_list
    @hold_task_lists = HoldTypeTaskType.fetch_hold_task_types(current_user.employed_by.id)
    @task_types = Ct::TaskType.where(active: true, company_id: current_user.employed_by.id)
  end

  def create_hold_task_type_mapping
    @hold_task_lists = HoldTypeTaskType.fetch_hold_task_types(current_user.employed_by.id)
    @task_types = Ct::TaskType.where(active: true, company_id: current_user.employed_by.id, category:CategoryCode.fetch_approval_task)
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def create_hold_task_type
    params[:hold_type].delete_if{|k,v| v.blank?}
    params[:hold_type][:current_user_id] = current_user.id
    if params[:hold_type].key?(:id)
      @hold_task_type = HoldTypeTaskType.find(params[:hold_type][:id])
    else
      @hold_task_type = HoldTypeTaskType.new(params[:hold_type])
    end
    respond_to do |format|
        status = (params[:hold_type].key?(:id) ? @hold_task_type.update_attributes(params[:hold_type]) : @hold_task_type.save)
        format.json { render json: (status ? 
          {id:@hold_task_type.id,hold_type_name:@hold_task_type.hold_type.hold_type,task_type_name:@hold_task_type.task_type.name} : 
          @hold_task_type.errors)}
    end
  end

  def update_hold_task_type
    @hold_task_type = HoldTypeTaskType.find(params[:hold_type][:id])
    @hold_task_type.update_attribute(:status,params[:status])
    respond_to do |format|
        format.json { render json: {:status => params[:status]}}
    end
  end

  def destroy_hold_task_type
  end

  def settings
  end

  def edit_hold_status
    @hold_types = HoldType.fetch_entity(params[:type])
    if params[:unlock] == "true"
      @hold_types = @hold_types.joins(:holds).where("holds.entityable_id = ?",params[:id]).select("hold_types.*, holds.id as hold_id")
    #else
    #  @hold_types = @hold_types.where("ct_task_types.active = ?",true)
    end
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def request_revision
    @holds = Hold.fetch_holds(HoldType.fetch_entity(params[:type]).map(&:id),params[:id],params[:parent_type])
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update_revision_request
    begin
      params[:current_user_id] = current_user.id
      if params[:hold_type].key?(:ids) 
        Hold.create_new_tasks(params)
      else
        flash[:error] = "Please atleast select one hold type for revision."
      end
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
    end
    redirect_to :back
  end

  def update_hold_status
    begin
      params[:current_user_id] = current_user.id
      if params[:unlock] == "true" && Hold.selected_hold_in_use?(params)
        flash[:error] = "Unable to remove hold, Please complete the task."
      elsif params[:hold_type].key?(:ids) || params[:unlock] == "true"
        Hold.hold_status_updation(params)
      else
        flash[:error] = "Please atleast select one hold type to put on hold."
      end
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
    end
    redirect_to :back
  end

  def destroy_hold_type_subscriptions
    @hold_task_type = HoldTypeTaskType.find(params[:id])
    @hold_task_type.destroy

    respond_to do |format|
      format.html { redirect_to show_hold_type_subscriptions_list_url }
      format.json { head :ok }
    end
  end

  def show_default_hold_subscriptions_list
    @default_holds = DefaultHold.where(company_id:current_user.employed_by.id)
  end

  def create_default_hold_type_mapping
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def create_default_hold_type    
    params[:default_hold].delete_if{|k,v| v.blank?}
    params[:default_hold][:company_id] = current_user.employed_by.id
    if params[:default_hold].key?(:id)
      @default_holds = DefaultHold.find(params[:default_hold][:id])
    else
      @default_holds = DefaultHold.new(params[:default_hold])
    end
    respond_to do |format|
        status = (params[:default_hold].key?(:id) ? @default_holds.update_attributes(params[:default_hold]) : @default_holds.save)
        format.json { render json: (status ? 
          {id:@default_holds.id,hold_type_name:@default_holds.hold_type.hold_type} : 
          @default_holds.errors)}
    end
  end

  def destroy_default_hold_type
    @default_holds = DefaultHold.find(params[:id])
    @default_holds.destroy

    respond_to do |format|
      format.html { redirect_to :back }
      format.json { head :ok }
    end
  end

  private

  def set_task_type
    #if params[:type].present?
      @task_type_flag = TASK
    #end
  end

  def set_second_level_menu_to_hold_types
    @show_second_level_menu = true
    if params[:tab].present?
      @selected_nav_link = "default_holds"
    else
      @selected_nav_link = "service_provider"
    end
  end

  def privilege_check_for_hold_status
  case
  when params["parent_type"] == "ServiceProvider" && params["type"] == "vendor" && params["unlock"] == "true"
    authorize_filter(:remove_vendor_hold, current_user.is_management?)
  when params["parent_type"] == "ServiceProvider" && params["type"] == "vendor" && params["unlock"] == "false"
    authorize_filter(:add_vendor_hold, current_user.is_management?)
  when params["parent_type"] == "Company" && params["type"] == "customer" && params["unlock"] == "true"
    authorize_filter(:remove_customer_hold, current_user.is_management?)
  when params["parent_type"] == "Company" && params["type"] == "customer" && params["unlock"] == "false"
    authorize_filter(:add_customer_hold, current_user.is_management?)
  when params["parent_type"] == "SubscribedVehicle" && params["type"] == "Vehicle" && params["unlock"] == "true"
    authorize_filter(:remove_vehicle_hold)
  when params["parent_type"] == "SubscribedVehicle" && params["type"] == "Vehicle" && params["unlock"] == "false"
    authorize_filter(:add_vehicle_hold)
  else
    current_user.is_management?
  end

  end
end
