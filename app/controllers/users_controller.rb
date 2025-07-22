# == Schema Information
#
# Table name: users
#
#  id                          :integer          not null, primary key
#  login                       :string(255)
#  email                       :string(255)
#  crypted_password            :string(40)
#  salt                        :string(40)
#  created_at                  :datetime
#  updated_at                  :datetime
#  remember_token              :string(255)
#  remember_token_expires_at   :datetime
#  name                        :string(40)
#  mobile_number               :string(20)
#  facility_id                 :integer
#  fax_number                  :string(20)
#  creator_id                  :integer
#  updater_id                  :integer
#  is_management               :boolean
#  designation                 :string(25)
#  filter                      :string(255)
#  notify_by_email             :boolean          default(FALSE)
#  notify_by_sms               :boolean          default(FALSE)
#  company_id                  :integer
#  api_key                     :string(60)
#  privilege_group_id          :integer
#  logged_in_at                :datetime
#  current_user_token          :string(255)
#  last_login_attempt          :datetime
#  unsuccessful_login_attempts :integer          default(0)
#  last_sign_in_at             :datetime
#  accepted_term_at            :datetime
#  is_disabled                 :boolean          default(FALSE)
#  disabled_at                 :datetime
#
# Indexes
#
#  index_users_on_api_key      (api_key)
#  index_users_on_company_id   (company_id)
#  index_users_on_email        (email)
#  index_users_on_facility_id  (facility_id)
#  index_users_on_login        (login)
#

class UsersController < ApplicationController
  before_action :login_required,                  :except => [:forgot_password, :change_expired_password, :reset_expired_password, :reset_password_by_email, :reset_password_by_mobile_number,
                                                          :registration_form, :register, :sp_registration_form, :sp_register]
  #before_action :redirect_if_mobile
  before_action :management_or_manage_permission, :except => [:profile, :update, :forgot_password, :reset_password_by_email, :reset_expired_password,
                                                          :reset_password_by_mobile_number, :change_expired_password, :registration_form, :register,
                                                          :sp_registration_form, :sp_register, :secure_change_password, :change_password]
# not required as we are checking management user before 
#  before_action :only => [:index, :show, :create, :new, :audit ] {|c| c.authorize_filter(:manage_users) }
  before_action :get_company,                     :only   => [:index, :show, :new, :create, :edit, :update, :edit_subscriptions, :update_subscriptions, :edit_tasks_subscriptions, :update_tasks_subscriptions, :edit_groups_subscriptions, :update_groups_subscriptions, :destroy, :change_password, :secure_change_password, :audits, :edit_tags_subscriptions, :update_tags_subscriptions, :event_details, 
                                                              :edit_linked_users, :update_linked_users, :delete_linked_user, :fetch_linkable_companies, :fetch_linkable_users, :create_linked_user]
  before_action :get_user,                        :only   => [:show, :edit, :update, :edit_subscriptions, :update_subscriptions, :edit_tasks_subscriptions, :update_tasks_subscriptions, :edit_groups_subscriptions, :update_groups_subscriptions, :destroy, :change_password, :secure_change_password, :audits, :show, :edit_tags_subscriptions, :update_tags_subscriptions, :event_details, 
                                                              :edit_linked_users, :update_linked_users, :delete_linked_user, :fetch_linkable_companies, :fetch_linkable_users, :create_linked_user]
  before_action :management_or_user_required,     :only   => [:profile]
  before_action :set_menu_to_settings,            :except => [:registration_form, :register, :sp_registration_form, :sp_register]
  before_action :set_second_level_menu,           :only   => [:edit, :new, :profile, :index, :show]
  before_action :only => [:edit_tags_subscriptions, :update_tags_subscriptions] {|c| c.authorize_filter(:can_manage_user_tags_subscription) }
  #ssl_required :secure_change_password

  def index
    if params[:search]
      @users = @company.users.search(params[:search]).order('created_at DESC').paginate :page => params[:page], :per_page => 15
    else
      @users = @company.users.order('created_at DESC').paginate :page => params[:page], :per_page => 15
    end
  end

  def show
  end

  def new
    # TODO Although we don't let a user access this page if he is not a manager,
    # but even then must add a conditional check here.
    @user = @company.users.new
  end

  def profile
  end

  def edit
    render_facebox_block
  end

  def create
    linked_user = true if @company.associated_companies.map{|c| c.id}.include?(params[:user][:company_id].to_i)

    respond_to do |format|
      if linked_user
        associated_company = @company.associated_companies.find_by_id(params[:user][:company_id].to_i)
        primary_user = @company.users.find_by_id(params[:user_id])
        @user = associated_company.users.new(params[:user])
        @user.generate_login if !params[:user][:login].present?
        if primary_user.create_linked_user(@user)
          flash[:notice] = "Successfully created linked user."
        else
          flash[:error] = "Entered wrong user details."
        end
        format.html { redirect_to user_path(primary_user, :company_id => current_company.id) }
        format.xml  { render :xml => primary_user, :location => primary_user}
      else
        @user = @company.users.new(params[:user])
        @user.generate_login if !params[:user][:login].present?
        if @user.save
          if @company == current_company # do it only when you create for your own company
            flash[:generated_password] = "Account created. Temporary password for <strong>#{@user.login}</strong> is <strong>#{@user.password}</strong>"
           #NotificationMailer.delay.shipper_activated(@user, @user.password, AppRequestConcern.env_url_keyword || Rails.env)
           env = AppRequestConcern.env_url_keyword || Rails.env 
           if SidekiqWorker.is_worker_active?(ShipperActivatedWorker)
              Rails.logger.info("Admin::ShippersController---activate---ShipperActivatedWorker---")
              ShipperActivatedWorker.perform_async(@user.id, @user.password, env)
            else
              Rails.logger.info("Admin::ShippersController---activate---DelayedJob---")
              NotificationMailer.delay.shipper_activated(@user, @user.password, env)
            end
          end
          format.html { redirect_to users_path(:company_id => @company.id) }
          format.xml  { render :xml => @user, :status => :created, :location => @user }
        else
          format.html { render :action => "new" }
          format.xml  { render :xml => @user.errors, :status => :unprocessable_entity }
        end
      end
    end
  end

  # no auth required
  # GET /users/registration_form
  def registration_form
    if current_user
      redirect_back_or_default dashboard_path
    else
      @body_id = 'body-logged-out'
      @user = User.new
    end
  end

  # no auth required
  # POST /users/register
  def register
    @body_id = 'body-logged-out'
    @user = User.new(params[:user])
    @user.is_management = true
    @user.facility.is_primary = true
    @user.facility.company.type = "Shipper"

    if @user.save_with_captcha
      @user.reload

      # NOTE Hack, shouldn't do this. Think a cleaner way.
      @user.facility.ensure_primary_user_on_facility

      message =
        @user.employed_by.message_details.build(
          :subject => "Shipper Registration - #{@user.employed_by.name}",
          :body => render_to_string(:partial => 'messages/shipper_registration_notif',
                                    :locals => { :shipper => @user.employed_by }),
          :sender => User.shipx_admin,
          :recipient => Company.transtech.facilities.primary)
      message.save!
      if NEW_SIGNUPS_RECEIVE_AUTHENTICATION_CREDENTIALS
        @user.generate_login
        @user.generate_password
        @user.save(false) # user may not have a login id, so don't run validations
        if SidekiqWorker.is_worker_active?(WelcomeShipperWithPasswordWorker)
          Rails.logger.info("users_controller---register---WelcomeShipperWithPasswordWorker---")
          WelcomeShipperWithPasswordWorker.perform_async(@user.id)
        else
          Rails.logger.info("users_controller---register---DelayedJob---")
          NotificationMailer.delay.welcome_shipper_with_password(@user, @user.password)
        end        
      else
        if SidekiqWorker.is_worker_active?(WelcomeShipperWorker)
          Rails.logger.info("users_controller---register---WelcomeShipperWorker---")
          WelcomeShipperWorker.perform_async(@user.id)
        else
          Rails.logger.info("users_controller---register---DelayedJob---")
          NotificationMailer.delay.welcome_shipper(@user)
        end
      end

      render :action => 'thanks_for_registration'
    else
      render :action => 'registration_form'
    end
  end

  def audits
    @audits = @user.audits.descending.paginate :page => params[:page], :per_page => 15
  
  end

  # no auth required
  # GET /users/sp_registration_form
  def sp_registration_form
    if current_user
      redirect_back_or_default dashboard_path
    else
      @body_id = 'body-logged-out'
      @user = User.new
    end
  end

  # no auth required
  # POST /users/sp_register
  def sp_register
    @body_id = 'body-logged-out'
    @user = User.new(params[:user])
    @user.is_management = true
    @user.facility.is_primary = true
    @user.facility.company.type = "ServiceProvider"

    if @user.save_with_captcha
      @user.reload

      # NOTE Hack, shouldn't do this. Think a cleaner way.
      @user.facility.ensure_primary_user_on_facility

      message =
        @user.employed_by.message_details.build(
          :subject => "ServiceProvider Registration - #{@user.employed_by.name}",
          :body => render_to_string(:partial => 'messages/service_provider_registration_notif',
                                    :locals => { :service_provider => @user.employed_by }),
          :sender => User.shipx_admin,
          :recipient => Company.transtech.facilities.primary)
      message.save!
      @user.generate_login
      @user.save

      if SidekiqWorker.is_worker_active?(WelcomeServiceProviderWorker)
        Rails.logger.info("users_controller---sp_register---WelcomeServiceProviderWorker---")
        WelcomeServiceProviderWorker.perform_async(@user.id)
      else
        Rails.logger.info("sers_controller---sp_register---DelayedJob---")
        NotificationMailer.delay.welcome_service_provider(@user)
      end

      render :action => 'thanks_for_registration'
    else
      render :action => 'sp_registration_form'
    end
  end

  def secure_change_password
    change_password
  end

  def reset_expired_password
     @body_id = 'body-logged-out'
  end

  def change_expired_password
    return unless params[:id].present?
    user = User.find(params[:id]) 
    if params[:user][:current_password].present? && !user.authenticated?(params[:user][:current_password])
      flash[:error] = "Current Password does not match."
      redirect_to reset_expired_password_users_url(id: user.id)
    else
      _params = (params[:user] || {}).slice(:password, :password_confirmation)
      user.update_attributes(_params)
      if user.errors.empty?
        flash[:success] = "Password updated successfully."
        redirect_to new_session_path
      else
        flash[:error] = user.errors.full_messages.join(". ")
        redirect_to reset_expired_password_users_url(id: user.id)
      end
    end  
    
  end

  def change_password
    if params[:user][:current_password].present? && !@user.authenticated?(params[:user][:current_password])
      flash[:error] = "Current Password does not match."
      redirect_to profile_user_path(@user, :company_id => @company.id)
    else
      _params = (params[:user] || {}).slice(:password, :password_confirmation)
      @user.update_attributes(_params)
      if @user.errors.empty?
        flash[:success] = "Account settings were updated successfully."
        redirect_to profile_user_path(@user, :company_id => @company.id)
      else
        render :action => "profile"
      end
    end  
  end

  def update
    cache_key = "User-#{current_user.id}-#{Digest::MD5.hexdigest(current_user.user_privilege_symbols.to_s)}"
    User.cache_delete('generate_menu', cache_key)
    if params[:password] == 'reset'
      if @user.try(:email).present? || @user.try(:mobile_number).present?
        if @user.send_reset_password_by_email_and_sms
          flash[:success] = "Password is sent to user email/mobile number."
          flash[:generated_password] = "New Password for #{@user.login} is #{@user.password}" if @user == current_user
        else
          flash[:error] = @user.errors.full_messages.join(". ")
        end
      else
         flash[:error] = "Email or mobile number must be specified"
      end
    elsif params[:enable_app] == 'true'
      @user.api_enable!
    elsif params[:enable_app] == 'false'
      @user.api_disable!
    elsif params[:action_on_user] == 'disable'
      handle_disable_user
    elsif params[:action_on_user] == 'enable'
      handle_enable_user
    else
      _attrs = [:name, :designation, :email, :country_code,:mobile_number, :reference_1, :vertical, :notify_by_email, :notify_by_sms, :landline_country_code, :landline_number]
      if current_user.is_management?
        _attrs += [:login, :privilege_group_id, :facility_id, :is_management]
      elsif manage_branches_or_customers
        _attrs += [:login, :privilege_group_id, :facility_id]
        _attrs += [:is_management] if @user != current_user
      end

      _params = (params[:user] || {}).slice(*_attrs)
      @user.update_attributes(_params)
    end

    respond_to do |format|
      if @user.errors.empty? && (@user.try(:email).present? || @user.try(:mobile_number).present?)
        session[:menu] = nil
        @user.subscribed_customer_facilities_clear_cache
        flash[:success] = "Account settings were updated successfully." if params[:password] != 'reset'
        format.html {
          if current_user.is_management? || current_user.is_tt? || !check_for_management_or_user
             redirect_to user_path(@user, :company_id => @company.id)
          else
            redirect_to profile_user_path(@user, :company_id => @company.id)
          end
        }
        format.xml  { head :ok }
      else
        format.html { render :action => "edit" }
        format.xml  { render :xml => @user.errors, :status => :unprocessable_entity }
      end
    end
  end
  
  def destroy
    @user.destroy
    redirect_to users_path
  end

  def forgot_password
    @logo_for_company = Company.find_by_id(params[:company_id]) if params[:company_id].present?
    @body_id = 'body-logged-out' # overiding value set by set_body_id filter
  end

  def reset_password_by_email
    company_id = params[:company_id]
    user = User.find_by_email(params[:email])
    if params[:user][:captcha] == SimpleCaptcha::SimpleCaptchaData.where(key: params[:user][:captcha_key]).first.try(:[], :value)
      if user
        if user.is_tt? || user.employed_by.active?
          if user.send_reset_password_by_email
            flash[:success] = "Your password has been reset. Please check your email."
            redirect_url = params[:forgot_password_redirect_url].present? ? params[:forgot_password_redirect_url] : new_session_path
            redirect_to redirect_url
          else
            flash[:error] = user.errors.full_messages.join(". ")
            redirect_to forgot_password_users_path(company_id: company_id)
          end
        else
          flash[:error] = "Your account is still waiting for approval."
          redirect_to forgot_password_users_path(company_id: company_id)
        end
      else
        flash[:error] = "No account with this email found."
        redirect_to forgot_password_users_path(company_id: company_id)
      end
    else
      flash[:error] = "Captcha incorrect."
      redirect_to forgot_password_users_path(company_id: company_id)
    end
  end

  def reset_password_by_mobile_number
    user = User.find_by_mobile_number(TranstechHelper.normalize_phone(params[:mobile_number]))
    if user
      if user.is_tt? || user.employed_by.active?
        if user.send_reset_password_by_sms
          flash[:success] = "Your password has been reset. Please check your sms."
          redirect_to new_session_path
        else
          flash[:error] = user.errors.full_messages.join(". ")
          redirect_to forgot_password_users_path
        end
      else
        flash[:error] = "Your account is still waiting for approval."
        redirect_to forgot_password_users_path
      end
    else
      flash[:error] = "No account with this mobile number found. Please check the number."
      redirect_to forgot_password_users_path
    end
  end

  def edit_subscriptions
    @user.build_facilities_for_subscription
    render_facebox_block
  end

  def update_subscriptions
    if @user.update_subscribed_facilities(params[:user])
      flash[:notice] = "Successfully updated subscriptions."
      redirect_to user_path(@user, :company_id => @company.id)
    else
      render :action => 'edit_subscriptions'
    end
  end

  def edit_tasks_subscriptions
    @task_types = Ct::TaskType.where(active: true, company_id: params[:company_id])
    render_facebox_block
  end

  def update_tasks_subscriptions
    if @user.update_subscribed_tasks(params)
      flash[:notice] = "Successfully updated tasks subscriptions."
      redirect_to user_path(@user, :company_id => @company.id)
    else
      render :action => 'edit_tasks_subscriptions'
    end
  end

  def edit_linked_users
    @linked_users = @user.linked_users
    render_facebox_block
  end

  def create_linked_user
    @user = @company.users.new
    render_facebox_block
  end

  def update_linked_users
    linked_user_ids = params[:linked_user_ids].try(:split, ',').try(:compact).try(:map){|l| l.to_i}
    if @user.update_linked_users(linked_user_ids)
      flash[:notice] = "Successfully updated user link."
      redirect_to user_path(@user, :company_id => @company.id)
    else
      flash[:notice] = "Failed To Update"
      redirect_to user_path(@user, :company_id => @company.id)
    end
  end

  def delete_linked_user
    if params[:primary_user_id].present? 
      @user.primary_user_id = nil
    end
    if @user.save!
      flash[:notice] = "Successfully Removed the primary User."
      redirect_to user_path(@user, :company_id => @company.id)
    else
      render :action => 'edit_linked_users'
    end
  end

  def fetch_linkable_users
    _company = @user.associated_companies.where(id: params[:linkable_company_id]).try(:last)
    users = _company.users.select([:id, :name, :login])
    users.present? ? (render json: users) : (head :ok)
  end

  def fetch_linkable_companies
    company_ids = params[:company_ids].present? && params[:company_ids].flatten.reject(&:blank?).map(&:to_i)
    companies = (company_ids.present? ? 
                @user.associated_companies.where("id not in (?)", company_ids) :
                @user.associated_companies).select([:id, :name])
    companies.present? ? (render json: companies) : (head :ok)
  end

  def fetch_privileges_and_facilities
    @company = Company.find_by_id(params[:company_id])
    @facilities = @company.facilities.map{|f| [f.name,f.city,f.state,f.id]}
    @privileges = @company.privilege_groups_list
    if @facilities.present? && @privileges.present?
      render json:  { fcs: @facilities, pgs: @privileges}
    else
      render json: false
    end
  end

  def edit_groups_subscriptions
    @groups = Ct::Group.where(active: true, company_id: params[:company_id])
    render_facebox_block
  end

  def update_groups_subscriptions
    if @user.update_subscribed_groups(params)
      flash[:notice] = "Successfully updated groups subscriptions."
      redirect_to user_path(@user, :company_id => @company.id)
    else
      render :action => 'edit_groups_subscriptions'
    end
  end

  def edit_tags_subscriptions
    @tags = Tag.where(shipx_customer_id: params[:company_id])
    render_facebox_block
  end

  def update_tags_subscriptions
    if @user.create_tag_for_lane_classification(params[:lane_classification_tags], @user.shipx_customer&.id) && @user.create_tag_for_company_classification(params[:company_classification_tags], @user.shipx_customer&.id)
      flash[:notice] = "Successfully updated tags subscriptions"
      redirect_to user_path(@user, :company_id => @company.id)
    else
      render :action => 'edit_tags_subscriptions'
    end
  end

  def event_details
    render_facebox_block
  end

  protected

  def handle_disable_user
    begin
      ActiveRecord::Base.transaction do
        @user.disable_user!
      end
      flash[:success] = "User disabled successfully."
    rescue ShipxException => e
      flash[:error] = "Failed to disable user: #{e.message}"
    end
  end

  def handle_enable_user
    begin
      ActiveRecord::Base.transaction do
        @user.enable_user!
      end
      flash[:success] = "User enable successfully."
    rescue ShipxException => e
      flash[:error] = "Failed to enable user: #{e.message}"
    end
  end

  def get_company
    company_id = params[:company_id]
    disallow_if_partner_is_shipx_primary_customer(company_id)
    if company_id.present? && company_id != current_company.id.to_s
      @company = current_company.customers.find_by_id(company_id) || current_company.vendors.find_by_id(company_id)
      @company = current_company.hub_companies.find_by_id(company_id) if @company.blank? && current_company.shipx_customer?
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
    @is_primary_customer = current_company.primary_customers.where(id: @company.id).present?
  end

  def management_or_user_required
    @user = User.find(params[:id])
    unless (current_user.present? && current_user == @user) ||
        (current_user.present? && current_user.is_management? && current_user.employed_by == @user.employed_by)
      access_denied
    end
  end

  def check_for_management_or_user
    (current_user.present? && current_user == @user) ||
        (current_user.present? && current_user.is_management? && current_user.employed_by == @user.employed_by)
  end

  def set_second_level_menu
    @show_second_level_menu = true
    @selected_menu == "settings"
    action = params[:action]
    if !@is_partner
      if service_provider? || shipper?
        @selected_nav_link = (action == "index" || action == "show" ? "users" : "settings")
      elsif (current_user.present? && current_user.is_tt?)
        @selected_nav_link = (action == "index" || action == "show" ? "admin/staffs" : "admin/settings")
      end
    else
      if @is_sp
        @selected_nav_link = "vendors"
      else
        @selected_nav_link = "customers"
      end
    end
  end

  def get_user
    @user = @company.users.find(params[:id])
  end

end
