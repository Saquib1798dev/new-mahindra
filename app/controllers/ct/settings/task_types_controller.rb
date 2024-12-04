class Ct::Settings::TaskTypesController < Ct::BaseController
  #filter_access_to :all

  before_action :find_task_type, only: [:show, :edit, :update, :destroy]

  before_action :set_task_type

  def index
    @task_types = Ct::TaskType.where(active: true, company_id: current_user.employed_by.id)
    unless params[:type]
      @task_calendars = Ct::TaskCalendar.where(active: true, task_type_id: @task_types.map(&:id))
      @tracking_rules = Ct::TrackingRule.where(active: true, company_id: current_user.employed_by.id).order("object_type, rule_priority")
      @service_option_list = current_user.employed_by.service_option_list
    end
  end

  def show
  end

  def new
    @task_type = Ct::TaskType.new
  end

  def edit
  end

  def create
    params["task_type"]["auto_approve_or_complete_allowed"] = params["approval_option"] == "auto_approve_or_complete_allowed"
    params["task_type"]["auto_reject_allowed"]              = params["approval_option"] == "auto_reject_allowed"
    @task_type = Ct::TaskType.new(params[:task_type].merge({company_id: current_user.employed_by.id}))
    if @task_type.save
      flash[:success] = 'Task type saved'
      redirect_to set_task_setting_action(ct_settings_task_types_path)
    else
      render action: "new"
    end
  end

  def update
    params["task_type"]["auto_approve_or_complete_allowed"] = params["approval_option"] == "auto_approve_or_complete_allowed"
    params["task_type"]["auto_reject_allowed"]              = params["approval_option"] == "auto_reject_allowed"
    if @task_type.update_attributes(params[:task_type].merge({company_id: current_user.employed_by.id}))
      flash[:success] = 'Task type updated'
      redirect_to set_task_setting_action(ct_settings_task_types_path)
    else
      render action: "edit"
    end
  end

  def destroy
    @task_type.deactivate!
    flash[:success] = 'Task type deleted'
    redirect_to (params[:type] ? ct_settings_task_types_path(:type=>params[:type]) : ct_settings_task_types_path)
  end

  def reason_codes_for_auto_app_or_reject
    respond_to do |format|
      format.js
    end
  end

  protected
  def set_task_type
    if params[:type].present?
      set_menu_to_settings
      @task_type_flag = TASK
    end
  end

  def find_task_type
    @task_type = Ct::TaskType.where(company_id: current_user.employed_by.id).find(params[:id])
  end
end
