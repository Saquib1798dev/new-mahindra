class TaskRulesController < DesktopController
before_filter :management_login_required
before_filter :service_provider_login_required
before_filter :get_task_rule,  :only => [:edit, :update, :destroy]

  def index
    @task_rules = current_company.task_rules
    @task_type_flag = TASK
    respond_to do |format|
      format.html # index.html.erb
    end
  end

  def new
    @task_rule = TaskRule.new
    @task_types = Ct::TaskType.where(active: true, company_id: current_user.employed_by.id)
    @task_type_flag = TASK
    respond_to do |format|
      format.html # new.html.erb
    end
  end


  def create
    if params[:task_rule][:event_type].present?
     event_and_entity_type = params[:task_rule][:event_type]
     params[:task_rule][:entity_type] = event_and_entity_type.split(".")[0]
     params[:task_rule][:event_type]  = event_and_entity_type.split(".")[1]
    end
    cc = CategoryCode.where(id: params[:task_rule][:facility_type_cotegory_id]).last if params[:task_rule].present?
    params[:task_rule][:assigned_to_facility_type] = cc.name if cc.present?
    @task_rule = TaskRule.new(params[:task_rule])
    @task_rule.shipx_customer_id = current_company&.id
    respond_to do |format|
     begin
       @task_rule.save!
     rescue Exception => e
       flash[:error] = "#{e.to_s}"
       format.html { render action: "new" }
     else
      format.html { redirect_to task_rules_path, notice: 'Task Rule was successfully created.' }
    end
   end
  end

  def edit
    @task_type_flag = TASK
  end

  def update
    if params[:task_rule][:event_type].present?
     event_and_entity_type = params[:task_rule][:event_type]
     params[:task_rule][:entity_type] = event_and_entity_type.split(".")[0]
     params[:task_rule][:event_type]  = event_and_entity_type.split(".")[1]
    end
    cc = CategoryCode.where(id: params[:task_rule][:facility_type_cotegory_id]).last if params[:task_rule].present?
    params[:task_rule][:assigned_to_facility_type] = cc.name if cc.present?
    respond_to do |format|
      begin
       @task_rule.update_attributes!(params[:task_rule])
      rescue Exception => e
       flash[:error] = "#{e.to_s}"
       format.html { render action: "edit" }
      else
        format.html { redirect_to task_rules_path, notice: 'Task Rule was successfully updated.' }
      end
    end
  end

  def destroy
    @task_rule = TaskRule.find(params[:id])
    @task_rule.destroy

    respond_to do |format|
      format.html { redirect_to task_rules_path }
    end
  end

  def get_hold_types
    respond_to do |format|
      format.js
    end
  end

  def get_task_types
    respond_to do |format|
      format.js
    end
  end

  def get_facility_types
    respond_to do |format|
      format.js
    end
  end

  private

  def get_task_rule
   @task_rule = current_company.task_rules.find(params[:id])
  end
end
