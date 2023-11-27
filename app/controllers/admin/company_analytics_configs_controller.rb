class Admin::CompanyAnalyticsConfigsController < DesktopController
  before_filter :admin_login_required

  def edit
    @company_analytics_config = CompanyAnalyticsConfig.find(params[:id])
    @company_id = @company_analytics_config.try(:company_id)
    @views = JSON.parse(@company_analytics_config.config_json)[CompanyAnalyticsConfig::VIEWS] if @company_analytics_config.present? && @company_analytics_config.config_json.present? 
    @pulse_configs = PulseConfig.where(company_id: @company_id).all
  end

  def update
    @company_analytics_config = CompanyAnalyticsConfig.find(params[:id])
    @company_id = @company_analytics_config.try(:company_id)
    @views = JSON.parse(@company_analytics_config.config_json)[CompanyAnalyticsConfig::VIEWS] if @company_analytics_config.present? && @company_analytics_config.config_json.present? 
    if @company_analytics_config.update_attributes(params[:company_analytics_config])
        redirect_to edit_admin_company_analytics_config_url(@company_analytics_config), notice: 'Company Analytics Conifg Record was successfully updated.'
    else
        render action: "edit",  error:  'Unable to save record'
    end
  end

  def show
    redirect_to edit_admin_company_analytics_config_url(CompanyAnalyticsConfig.find(params[:id]))
  end

  def create_analytics_view
    @company_analytics_config = CompanyAnalyticsConfig.find(params[:id])
    view_name = params[:view_name]
    metabase_id = params[:metabase_id]
    view_type = params[:view_type].presence || CompanyAnalyticsConfig::VIEW_TYPE_DASHBOARD
    view_group = params[CompanyAnalyticsConfig::VIEW_GROUP]
    view_params = params[CompanyAnalyticsConfig::VIEW_PARAMS]
    view_height = view_type == CompanyAnalyticsConfig::VIEW_TYPE_DASHBOARD ? nil : params[CompanyAnalyticsConfig::VIEW_HEIGHT]
    custom  = params[:custom] == "true" ? true : false
    if @company_analytics_config.add_or_update_view(view_name, metabase_id, view_group, view_params, view_type, custom, view_height)
      if custom && !CustomPrivilege.where(company_id: @company_analytics_config.company_id, name:custom_privilege_name(view_name)).present?
        create_custom_privilege(view_name)
      end
      redirect_to edit_admin_company_analytics_config_url(@company_analytics_config)
    else
      @view = {name: view_name, CompanyAnalyticsConfig::VIEW_PARAMS=> view_params, CompanyAnalyticsConfig::VIEW_GROUP=> view_group, CompanyAnalyticsConfig::VIEW_HEIGHT=> view_height, CompanyAnalyticsConfig::VIEW_TYPE => view_type, CompanyAnalyticsConfig::CUSTOM_VIEW => custom, metabase_id: metabase_id}
      flash[:error] = "Unable to save #{@company_analytics_config.errors&.full_messages&.join("\n").to_s}"
      render action: :new_edit_analytics_view
    end
  end

  def new_edit_analytics_view
    @company_analytics_config = CompanyAnalyticsConfig.find(params[:id]) if params[:id].present?
    view_name = params[:name]
    @view = {name: "",  custom: true, metabase_id: nil} unless @view_.present?
    if @company_analytics_config.present? && @company_analytics_config.config_json.present? && view_name.present? 
      view = @company_analytics_config.view(view_name)
      if view.present?
        @view = view
        @view[:name] = view_name
      end
    end

  end

  def destroy_analytics_view
    @company_analytics_config = CompanyAnalyticsConfig.find(params[:id])
    return unless @company_analytics_config.present?
    view_name = params[:name]
    view = @company_analytics_config.view(view_name)
    company_id = @company_analytics_config.company_id
    if view.present?
      if @company_analytics_config.destroy_view(view_name)
        delete_custom_privilege(company_id, view_name) if view['custom']
        redirect_to edit_admin_company_analytics_config_url(@company_analytics_config), notice: "Record Successfully Deleted"
      else
        redirect_to edit_admin_company_analytics_config_url(@company_analytics_config), notice: "Error Deleting record"
      end  
    else 
      redirect_to edit_admin_company_analytics_config_url(@company_analytics_config), notice: "Record Not Found"
    end
  end 

  def new
    @company_id = params[:company_id]
    @company_analytics_config = CompanyAnalyticsConfig.new
    @company_analytics_config.company_id = @company_id
  end

  def create
    @company_analytics_config = CompanyAnalyticsConfig.new(params[:company_analytics_config])
    @company_id = @company_analytics_config.company_id
    if @company_analytics_config.save
      redirect_to edit_admin_company_analytics_config_url(@company_analytics_config), notice: "Analytics Config was successfully saved"
    else 
      render action: "new"
    end
  end
    
  def destroy
    @company_analytics_config = CompanyAnalyticsConfig.find(params[:id])
    company_id = @company_analytics_config.company_id
    @company_analytics_config.destroy
    redirect_to admin_service_provider_url(company_id)
  end

  def new_pulse_config
    @company_analytics_config = CompanyAnalyticsConfig.find(params[:id])
    @pulse_config = PulseConfig.new()
  end

  def create_pulse_config
    @company_analytics_config = CompanyAnalyticsConfig.find(params[:id])
    @company_id = @company_analytics_config.try(:company_id)

    params["pulse_config"]["company_id"] = @company_id
    params["pulse_config"]["base_criteria_json"] = Hash.new
    (1..5).each do |e|
      params["pulse_config"]["base_criteria_json"]["criteria_#{e}"] = Hash.new
      ["name", "type", "possible_values"].each do |v|
        params["pulse_config"]["base_criteria_json"]["criteria_#{e}"]["#{v}"] = params["criteria_#{e}_#{v}"]
      end
    end

    @pulse_config = PulseConfig.new(params[:pulse_config])
    if @pulse_config.save
      redirect_to edit_admin_company_analytics_config_url(@company_analytics_config), notice: "Record created Successfully"
    else
      render action: :new_pulse_config
    end
  end

  def enable_or_disable_pulse_config
    company_analytics_config = CompanyAnalyticsConfig.find(params[:id])
    pulse_config = PulseConfig.find_by_id(params[:pulse_config_id])
    if pulse_config.toggle_pulse_config_state(params[:toggle_action] == 'enable')
      flash[:notice] = "Advanced report config - \"#{pulse_config&.name}\" #{params[:toggle_action]}d successfully."
    else
      flash[:error] = "Sorry, couldn't #{params[:toggle_action]} #{pulse_config&.name}."
    end
    redirect_to edit_admin_company_analytics_config_url(company_analytics_config)
  end

  private

  def custom_privilege_name(name)
    CustomPrivilege::PREFIX + "analytics_" + name
  end

  def create_custom_privilege(view_name)
    custom_privilege = CustomPrivilege.new
    custom_privilege.privilege_classification = 'Analytics Custom Privileges'
    custom_privilege.company_id = @company_analytics_config.company_id
    custom_privilege.name = custom_privilege_name(view_name)
    custom_privilege.description = "Has Access To " + view_name.titleize
    custom_privilege.save!
  end

  def delete_custom_privilege(company_id, view_name)
    custom_privileges = CustomPrivilege.where(company_id: company_id, name:custom_privilege_name(view_name))
    custom_privileges.destroy_all
  end
end
