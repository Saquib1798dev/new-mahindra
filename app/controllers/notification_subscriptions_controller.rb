class NotificationSubscriptionsController < DesktopController
  before_filter :management_login_required
  before_filter :get_company
  before_filter :get_role_type, :except => [:update_users_notification_attributes]
  before_filter :set_second_level_menu_to_corporate_or_partner

  def multi_edit
    @notification_subscriptions = @company.build_notification_subscriptions_for(@role_type, @company_role_type)
    @is_primary_customer = current_company.primary_customers.where(id: @company.id).present?
  end

  def multi_update
    notification_subscription_params = params[:company]
    if @company.update_notification_subscriptions(notification_subscription_params, @role_type, @company_role_type)
      flash[:notice] = "Successfully updated notification subscriptions."
      redirect_to multi_edit_notification_subscriptions_path(:company_id => @company.id, :role_type => @role_type, :company_role_type => @company_role_type)
    else
      render :action => 'multi_edit'
    end
  end

  def update_subscription_table
    @notification_subscriptions = @company.build_notification_subscriptions_for(@role_type, @company_role_type)
    respond_to do |format|
      format.js { render :layout => false }
    end
  end

  def update_users_notification_attributes
    user_ids_for_notify_by_email = user_ids_for_notify_by_sms = []
    user_id_list  = params[:all_user_ids] || []
    if params[:user_ids_for_notify_by_email].present?
      user_ids_for_notify_by_email = give_ids(params[:user_ids_for_notify_by_email])
    end
    if params[:user_ids_for_notify_by_sms].present?
      user_ids_for_notify_by_sms = give_ids(params[:user_ids_for_notify_by_sms])
    end
    # TODO : doesnt' work for removing
    @company.update_email_and_sms_attributes(user_id_list, user_ids_for_notify_by_email, user_ids_for_notify_by_sms)
    flash[:notice] = 'Successfully updated records'
    redirect_to_referer_or_default dashboard_path
  end

  private

  def give_ids(params_hash)
    params_hash.present? ? params_hash.to_h.find_all{ |e| e[1] == "on"}.collect{ |e| e[0]} : []
  end

  def get_company
    company_id = params[:company_id]
    disallow_if_partner_is_shipx_primary_customer(company_id)
    if company_id != current_company.id.to_s
      @company = current_company.customers.find_by_id(company_id) || current_company.vendors.find_by_id(company_id)
      if @company.present?
        @partner = @company
        @is_partner = true
      elsif @company.blank? && company_id != current_company.id.to_s
        flash[:notice] = 'Sorry, this is not a valid url.'
        redirect_to_referer_or_default(dashboard_path)
      end
    else
      @company = current_company
      @is_partner = false
    end
    @is_sp = @company.is_a?(ServiceProvider)
  end

  def get_role_type
    if params[:nil].present? && params[:nil][:role_type].present?
      @role_type = params[:nil][:role_type]
    elsif params[:role_type].present?
      @role_type = params[:role_type]
    else
      @role_type = EventNotificationSubscription::DEFAULT_ROLE
    end
    if params[:company_role_type].present?
      @company_role_type = params[:company_role_type]
    elsif @company.is_a?(Shipper)
      @company_role_type = EventNotificationSubscription::SERVICE_USER
    else
      @company_role_type = EventNotificationSubscription::SERVICE_PROVIDER
    end
  end

  def set_second_level_menu_to_corporate_or_partner
    @show_second_level_menu = true
    @selected_menu = "settings"
    if @is_partner 
      if @is_sp
        @selected_nav_link = "vendors"
      else
        @selected_nav_link = "customers"
      end
    else
      @selected_nav_link = "notifications"
    end
  end

end
