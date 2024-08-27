class Ct::Settings::TrackingRulesController < Ct::BaseController
  # filter_access_to :all

  before_action :find_tracking_rule, only: [:edit, :update, :destroy]
  before_action :set_task_type

  def index
    @tracking_rules = Ct::TrackingRule.where(active: true, company_id: current_user.employed_by.id).order("object_type, rule_priority")
    @service_option_list = current_user.employed_by.service_option_list
  end

  def new
    @tracking_rule = Ct::TrackingRule.new(rule_priority: 10)
  end

  def edit
  end

  def create
    @tracking_rule = Ct::TrackingRule.new(params[:tracking_rule].merge({company_id: current_user.employed_by.id}))

    if @tracking_rule.save
      flash[:success] = 'Tracking rule saved'
      redirect_to  ( params[:type] ? set_task_setting_action(ct_settings_tracking_rules_path) : ct_settings_task_types_path ) 
    else
      render action: "new"
    end
  end

  def update
    if @tracking_rule.update_attributes(params[:tracking_rule].merge({company_id: current_user.employed_by.id}))
      flash[:success] = 'Tracking rule updated'
      redirect_to ( params[:type] ? set_task_setting_action(ct_settings_tracking_rules_path) : ct_settings_task_types_path ) 
    else
      render action: "edit"
    end
  end

  def destroy
    @tracking_rule.deactivate!
    flash[:success] = 'Tracking rule deleted'
    redirect_to ( params[:type] ? set_task_setting_action(ct_settings_tracking_rules_path) : ct_settings_task_types_path ) 
  end

  protected
  def set_task_type
    if params[:type].present?
      set_menu_to_settings
      @task_type_flag = TASK
    end
  end

  def find_tracking_rule
    @tracking_rule = Ct::TrackingRule.where(company_id: current_user.employed_by.id).find(params[:id])
  end
end
