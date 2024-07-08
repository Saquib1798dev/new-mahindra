module AuthenticatedSystem
  LINKED_USER_STRUCT = Struct.new(:id, :name, :company_name)
  protected
    # Returns true or false if the user is logged in.
    # Preloads @current_user with the user model if they're logged in.
    def logged_in?
      !!current_user
    end

    # Accesses the current user from the session.
    # Future calls avoid the database because nil is not equal to false.
    def current_user
      @current_user ||= (login_from_session || login_from_basic_auth || login_from_cookie) unless @current_user == false
    end

    # Store the given user id in the session.
    def current_user=(new_user)
      if new_user
        session[:user_id]    = new_user.id
        session[:company_id] = new_user.employed_by_id
        session[:user_token] = session[:user_token].presence || new_user.random_user_token
        session[:linked_users] =  session[:linked_users].presence || [new_user, new_user.linked_users].flatten.compact.uniq.map do |u|
                                    LINKED_USER_STRUCT.new(u.id, u.name, u.company.name)
                                  end
        @current_company     = new_user.employed_by
      else
        session[:user_id]    = nil
        session[:company_id] = nil
        session[:logout_url] = nil
        session[:user_token] = nil
        session[:linked_users] = nil
        @current_company     = false
      end
      @current_user = new_user || false
    end

    def mark_user_logged_in!
      if @current_user.present?
        @current_user.reset_login_attempts
        @current_user.assign_attributes(logged_in_at: Time.current, current_user_token: session[:user_token]) 
        @current_user.save!(validate: false)
      end
    end

    def mark_user_logged_out!
      cookies.delete(:aid) if cookies[:aid].present?
      if @current_user.present?
        @current_user.assign_attributes(logged_in_at: nil, current_user_token: nil, last_sign_in_at: @current_user.logged_in_at)
        @current_user.save!(validate: false)
      end
    end

    def current_company
      current_user if @current_company.blank?
      @current_company
    end

    def current_company_id
      @current_company_id ||= session[:company_id]
    end

    # Check if the user is authorized
    #
    # Override this method in your controllers if you want to restrict access
    # to only a few actions or if you want to check if the user
    # has the correct rights.
    #
    # Example:
    #
    #  # only allow nonbobs
    #  def authorized?
    #    current_user.login != "bob"
    #  end
    def authorized?
      logged_in?
    end

    # Filter method to enforce a login requirement.
    #
    # To require logins for all actions, use this in your controllers:
    #
    #   before_filter :login_required
    #
    # To require logins for specific actions, use this in your controllers:
    #
    #   before_filter :login_required, :only => [ :edit, :update ]
    #
    # To skip this in a subclassed controller:
    #
    #   skip_before_filter :login_required
    #

    def login_required
      (otp_verified? && session_verified?) || authorized? || access_denied
      # authorized? || access_denied
    end

    def otp_verified?
      session[:otp_verified] == true
    end

    def session_verified?
      current_user = session[:current_user]
    end

    def admin_login_required
      unless authorized? && current_user.is_tt?
        flash[:error] = "This is restricted area"
        access_denied
      end
    end

    def admin_management_login_required
      unless authorized? && current_user.is_tt? && current_user.is_management?
        flash[:error] = "This is restricted area"
        access_denied
      end
    end

    def customer_login_required
      unless authorized? && !current_user.is_tt?
        flash[:notice] = "Please login to proceed"
        access_denied
      end
    end

    def customer_management_login_required
      unless authorized? && !current_user.is_tt? && current_user.is_management?
        flash[:notice] = "Access restricted"
        access_denied
      end
    end

    def management_login_required
      if current_user.try(:is_tt?)
        admin_management_login_required
      else
        customer_management_login_required
      end
    end

    def manage_branches_or_customers
      return current_user.has_privilege?(:manage_branches) || current_user.has_privilege?(:manage_primary_customers) || 
             current_user.has_privilege?(:manage_secondary_customers) || current_user.has_privilege?(:manage_primary_customer_facilities) ||
             current_user.has_privilege?(:manage_users) || current_user.has_privilege?(:manage_vendors) || 
             current_user.has_privilege?(:manage_company) || current_user.has_privilege?(:manage_products) || current_user.has_privilege?(:can_access_facility_dashboard)
    end

    def management_or_manage_permission
      if (current_user.present? && (management_login_required_1 || manage_branches_or_customers))
        if ['facilities', 'partners/partners', 'schedules', 'lr_ranges', 'monthly_targets', 'manifest_ranges','users','products','invoice_reference_ranges', 'extensions'].include?(params[:controller])
          #do nothing
        end
      else
        management_login_required
      end
    end

    def management_login_required_1
      if current_user.try(:is_tt?)
        authorized? && current_user.is_tt? && current_user.is_management?
      else
        authorized? && !current_user.is_tt? && current_user.is_management?
      end
    end

#     def management_login_required_except_for_vehicle_hold
#      if params["parent_type"] == "SubscribedVehicle"
#        #do nothing
#      else
#        management_login_required
#      end
#    end

    def shipper_login_required
      unless authorized? && current_user.employed_by.is_a?(Shipper)
        #flash[:notice] = "Please login (as a shipper) to proceed"
        #shipper_access_denied # This method will take to registration page instead of session/new
        shipper_access_denied # This method will take to registration page instead of session/new
      end
    end

    def shipper_or_mediator_login_required
      unless authorized? && (current_user.employed_by.is_a?(Shipper) || current_user.employed_by.is_mediator_for_atleast_one_company?)
        access_denied
      end
    end

    def service_provider_login_required
      unless authorized? && current_user.employed_by.is_a?(ServiceProvider)
        flash[:notice] = "Please login (as a service provider) to proceed"
        access_denied
      end
    end

    # Redirect as appropriate when an access request fails.
    #
    # The default action is to redirect to the login screen.
    #
    # Override this method in your controllers if you want to have special
    # behavior in case the user is not authorized
    # to access the requested action.  For example, a popup window might
    # simply close itself.
    def access_denied
logger.info "SESS_TIMEOUT: inside access denied"
logger.info "SESS_TIMEOUT: session is #{session.inspect}"
      if cookies[:aid].present?
        store_location
        redirect_to init_sso_path(get_sso_cookie_val)
        return
      end
      respond_to do |format|
        format.html do
          store_location
          redirect_to_logout custom_error_message, custom_error_type, custom_logout_url
        end
        format.mobile do
          store_location
          redirect_to new_session_path
        end
        format.any(:xml, :json) do
          request_http_basic_authentication 'Web Password'
        end
      end
    end

    def set_sso_cookie(val)
      cookies.signed[:aid]= val
    end

    def get_sso_cookie_val
      cookies.signed[:aid]
    end

    def shipper_access_denied
logger.info "SESS_TIMEOUT: inside shipper access denied"
logger.info "SESS_TIMEOUT: session is #{session.inspect}"
      respond_to do |format|
        format.html do
          store_location
          redirect_to_logout custom_error_message, custom_error_type, custom_logout_url
        end
        format.any(:xml, :json) do
          request_http_basic_authentication 'Web Password'
        end
      end
    end

    def custom_error_message
      @multi_session ? "Multiple logins detected" : nil
    end

    def custom_error_type
      @multi_session ? :error : nil
    end

    # Store the URI of the current request in the session.
    #
    # We can return to this location by calling #redirect_back_or_default.
    def store_location
      session[:return_to] = request.url
    end

    # Redirect to the URI stored by the most recent store_location call or
    # to the passed default.
    def redirect_back_or_default(default)
      redirect_to(session[:return_to] || default)
      session[:return_to] = nil
    end

    # Inclusion hook to make #current_user and #logged_in?
    # available as ActionView helper methods.
    def self.included(base)
      base.send :helper_method, :current_user, :logged_in?, :current_company, :current_company_id
    end

    # Called from #current_user.  First attempt to login by the user id stored in the session.
    def login_from_session
      user = User.find_by_id(session[:user_id]) if session[:user_id]
      self.current_user = user if user.present? && current_session_valid?(user)
    end

    def current_session_valid?(user)
      return true if Rails.application.config.shipx_multisession_allowed
      if user.current_user_token.blank? || user.current_user_token != session[:user_token]
        @multi_session = true
        return false
      else
        @multi_session = false
        return true
      end
    end

    # Called from #current_user.  Now, attempt to login by basic authentication information.
    def login_from_basic_auth
      authenticate_with_http_basic do |username, password|
        self.current_user = User.authenticate(username, password)
      end
    end

    # Called from #current_user.  Finaly, attempt to login by an expiring token in the cookie.
    def login_from_cookie
      user = cookies[:auth_token] && User.find_by_remember_token(cookies[:auth_token])
      if user && user.remember_token?
        cookies[:auth_token] = { :value => user.remember_token, :expires => user.remember_token_expires_at }
        self.current_user = user
      end
    end

    def custom_logout_url=(custom_url=nil)
      session[:logout_url] = custom_url if custom_url.present?
    end

    def custom_logout_url
      session[:logout_url]
    end
end
