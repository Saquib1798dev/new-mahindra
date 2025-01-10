    # This controller handles the login/logout function of the site.
class SessionsController < ApplicationController
  before_action :login_required,  :except => [:new, :create, :new_with_captcha, :create_with_captcha, :secure, :destroy, :login, :generate_otp, :resend_otp, :verify_otp, :check_conditions_before_generate_otp]
  skip_before_action :verify_authenticity_token
  skip_before_action :validate_user_accepted_term
  after_action :update_tracked_field, :only => [:create, :create_with_captcha, :switch_session]
  #ssl_required :secure

  def new
    @selected_nav_link = 'home' # for highlighting top navigation link
    if current_user
      redirect_to dashboard
    else
      env_check = request.url.include?("mlldev") ? true : false
      sso_url = get_sso_custom_url(env_check)
      if sso_url.present?
        custom_sso_login(sso_url, env_check)
      else
        respond_to do |format|
          format.html do
            if ShipxConfig.custom_login_view.present? && template_exists?(ShipxConfig.custom_login_view)
              render ShipxConfig.custom_login_view, layout: false
            else
              render layout: false
            end
          end
          format.mobile { render layout: false }
        end
      end

    end
  end

  def show
    redirect_to action: :new
  end

  def new_with_captcha
    @selected_nav_link = 'home' # for highlighting top navigation link
    if current_user
      redirect_to dashboard
    else
      @username = params[:login]
      respond_to do |format|
        format.html do
          render layout: false
        end
        format.mobile { render layout: false }
      end
    end
  end

  def create
    # if session[:otp_verified] != true
    #   redirect_to root_path, alert: "Please verify your OTP before logging in."
    #   return
    # end
    custom_url = params[:logout_url]
    attempt_user = User.find_by_login_or_email(params[:login])
    self.current_user = User.authenticate(params[:login], params[:password])
    self.custom_logout_url = custom_url if logged_in? && custom_url 
    log_user = attempt_user&.login || params[:login]
    attempt_user.enable_user! if attempt_user.present? && attempt_user.unlock_user?
    if current_user.present? && current_user.is_password_expired?
        attempt_user = self.current_user
        self.current_user = nil
        log_json("Expired password", log_user)
        redirect_to reset_expired_password_users_url(id: attempt_user)
    else
      if attempt_user.present? && attempt_user.try(:unsuccessful_login_attempts) >= Rails.application.config.shipx_login_attempts_limit
        self.current_user = nil
        if Rails.application.config.shipx_lock_user_after_login_attempts_limit
          unless attempt_user.is_disabled?
            attempt_user.lock_user!
            log_json("Exceeded unsuccessful logins. Locking User", log_user)
          else
            log_json("Exceeded unsuccessful logins. User is locked", log_user)
          end
          error_message = "Account locked due to multiple login failures. Please contact the Admin"
          logout(error_message, :error)
        else
          log_json("Exceeded unsuccessful logins. Redirecting to captcha", log_user)
          redirect_to new_with_captcha_url(login: params[:login])
        end
      elsif !logged_in?
        log_json("Invalid Password", log_user)
        redirect_to_logout("Incorrect login or password", :error, custom_url)
        attempt_user.unsuccessful_login if attempt_user.present?
      elsif attempt_user.present? && attempt_user.is_disabled
        log_json("Disabled User", log_user)
        logout("Account Disabled, Please contact the Admin", :error)
      elsif current_user.suspended_or_rejected?
        log_json("Suspended user", log_user)
        logout("Account suspended", :error)
      elsif !compatible_browser?
        log_json("Incompatible browser", log_user)
        error_message = "Incompatible browser. Please use Chrome, Firefox, or IE 10+"
        logout(error_message, :error)
      elsif session[:otp_verified] != true
        redirect_to root_path, alert: "Please verify your OTP before logging in."
        return
      else      
        if self.current_user.term_acceptance_required?
          log_json("Acceptance required", log_user)
          redirect_to :action => :acceptance
        else
          if params[:remember_me] == "1"
            current_user.remember_me unless current_user.remember_token?
            cookies[:auth_token] = { :value => self.current_user.remember_token , :expires => self.current_user.remember_token_expires_at }
          end
          flash.clear
          if current_user.ui_notify_user?
            error = "Your password will expire <strong>".html_safe + "#{expires_in_days(current_user.password_expire_date)}" + "</strong>".html_safe  #Safe
            error += ". Please change the password well before <strong>#{current_user.password_expire_date.to_date}</strong> for continued access. <br/> <strong>Click on Profile -> Change Password. for password change.</strong>".html_safe
            flash[:error] = error
          end
          self.mark_user_logged_in! && (session[:otp_verified] == true)
          log_json("Successfully logged in", log_user)
          #this syntax is older syntax 
          #redirect_back(fallback_location: dashboard)
          #we will not put this 
          #redirect_to dashboard_path
          #redirect_back_or_default dashboard
        end
      end
    end
  end

  def acceptance
  end

  def switch_session
    user = User.find_by_id(params[:id])
    if logged_in? && current_user.linked_users.where(id: user.id).present?
      self.current_user.forget_me if logged_in?
      cookies.delete(:aid) if cookies[:aid].present?
      if @current_user.present?
        @current_user.assign_attributes(logged_in_at: nil, current_user_token: nil, last_sign_in_at: @current_user.logged_in_at)
        @current_user.save!(validate: false)
      end
      self.current_user = user
      self.current_user.remember_me unless self.current_user.remember_token?
      cookies[:auth_token] = { :value => self.current_user.remember_token , :expires => self.current_user.remember_token_expires_at }
      flash.clear
      @current_user = user
      self.mark_user_logged_in!
      log_json("Successfully logged in", user)
      redirect_to(dashboard)
    else
      flash[:error] = "Not a Valid User"
      redirect_back_or_default dashboard
    end
  end

  def update_password_detail
    @user = User.find_by_id(current_user.id)
    respond_to do |format|
        @user.accepted_term_at = Time.current
        status = @user.update_attributes((params[:user] || {}).slice(:password, :password_confirmation))
        format.json { render json: (status ? @user : @user.errors)}
    end
  end

  def create_with_captcha
    custom_url = params[:logout_url]
    attempt_user = User.find_by_login_or_email(params[:login])
    log_user = attempt_user&.login || params[:login]
    if params[:user][:captcha] != SimpleCaptcha::SimpleCaptchaData.where(key: params[:user][:captcha_key]).first.try(:[], :value)
      flash[:error] = "Incorrect captcha"
      log_json("Incorrect captcha", log_user)
      redirect_to new_with_captcha_url
    else
      self.current_user = User.authenticate(params[:login], params[:password])
      self.custom_logout_url = custom_url if logged_in? && custom_url
      if current_user.present? && current_user.is_password_expired?
        attempt_user = self.current_user
        self.current_user = nil
        log_json("Expired password", log_user)
        redirect_to reset_expired_password_users_url(id: attempt_user)
        return
      end
      if attempt_user.blank?
        flash[:error] = "Incorrect login or password"
        log_json("Invalid credentials", log_user)
        redirect_to new_with_captcha_url
      elsif !logged_in?
        flash[:error] = "Incorrect login or password"
        log_json("Invalid credentials", log_user)
        redirect_to new_with_captcha_url
        attempt_user.unsuccessful_login if attempt_user.present?
      elsif current_user.suspended_or_rejected?
        log_json("Suspended user", log_user)
        logout("Account suspended", :error)
      elsif !compatible_browser?
        log_json("Incompatabile browser", log_user)
        error_message = "Incompatible browser. Please use Chrome, Firefox, or IE 10+"
        logout(error_message, :error)
      else
        if params[:remember_me] == "1"
          current_user.remember_me unless current_user.remember_token?
          cookies[:auth_token] = { :value => self.current_user.remember_token , :expires => self.current_user.remember_token_expires_at }
        end
        flash.clear
        if current_user.ui_notify_user?
          error = "Your password will expire <strong>".html_safe + "#{expires_in_days(current_user.password_expire_date)}" + "</strong>".html_safe  #Safe
          error += ". Please change the password well before <strong>#{current_user.password_expire_date.to_date}</strong> for continued access. <br/> <strong>Click on Profile -> Change Password. for password change.</strong>".html_safe  
          flash[:error] = error
        end
        self.mark_user_logged_in!
        log_json("Successfully logged in", log_user)
        redirect_back_or_default dashboard
      end
    end
  end

  def secure
    create
  end

  def destroy
    #flash[:notice] = "You have been logged out."
    log_json("Logged out")
    self.mark_user_logged_out!
    logout(nil, :notice)
  end

  def login
    @body_id = "body-logged-out"
    if current_user
      redirect_to dashboard
    end
  end

  def feature_not_available
    if current_user.present?
      flash[:notice] = "Feature currently not available, coming real soon!"
      redirect_back_or_default(login_path)
    else
      redirect_to registration_form_users_path
    end
  end

  def update_tracked_field
    current_user.update_tracked_fields(request.try(:remote_ip)) if current_user
  end

  def check_conditions_before_generate_otp
    custom_url = params[:logout_url]
    attempt_user = User.find_by_login_or_email(params[:login])
    current_user = User.authenticate(params[:login], params[:password])
    custom_logout_url = custom_url if logged_in? && custom_url
    log_user = attempt_user&.login || params[:login]
    attempt_user.enable_user! if attempt_user.present? && attempt_user.unlock_user?
    if current_user.present? && current_user&.is_password_expired?
      response = { redirect_url: reset_expired_password_users_url(id: current_user), success: true }
      return render json: response
    end
    if attempt_user.present? && attempt_user.try(:unsuccessful_login_attempts) >= Rails.application.config.shipx_login_attempts_limit
      current_user = nil
      if Rails.application.config.shipx_lock_user_after_login_attempts_limit
        unless attempt_user&.is_disabled?
          attempt_user&.lock_user!
          return render json: { error: 'Exceeded unsuccessful logins. Locking User' }, status: :unprocessable_entity
        else
          return render json: { error: 'Exceeded unsuccessful logins. User is locked' }, status: :unprocessable_entity
        end
        return render json: { error: 'Account locked due to multiple login failures. Please contact the Admin' }, status: :unprocessable_entity
      else
        response = { redirect_url: new_with_captcha_url(login: params[:login]), success: true }
        return render json: response
      end
    elsif attempt_user.present? && attempt_user&.is_disabled
      return render json: { error: 'User Suspended, please contact admin' }, status: :unprocessable_entity
    elsif current_user&.suspended_or_rejected?
      return render json: { error: 'Suspended user' }, status: :unprocessable_entity
    elsif !compatible_browser?
      return render json: { error: 'Incompatible browser' }, status: :unprocessable_entity
    elsif !current_user.present?
      return render json: { error: 'Invalid Email or Password' }
    else
      return render json: { success: true }
    end
  end

  # this method is responsible for the generate otp
  def generate_otp
    begin
      # here i verify the credentials valid or not
      self.current_user = User.authenticate(params[:login], params[:password])
      session[:otp_verified] = false
      if (current_user.present? && (!current_user.is_disabled))
        remaining_time = calculate_remaining_time(current_user)
        if remaining_time > 0
          current_user&.otp_secret_key.blank? && (current_user.tap { |user| user.otp_secret_key = rand(100000..999999).to_s.rjust(6, '0') }.save(validate: false))
          NotificationMailer.send_otp_email(current_user, current_user&.otp_secret_key).deliver!
          # NotificationMailer.delay(queue: 'high_priority_queue', priority: 10).send_otp_email(current_user, current_user&.otp_secret_key)
          render_json_success("Login successful. OTP sent.", remaining_time, current_user&.id)
        else
          current_user.regenerate_and_send_otp
          remaining_time = calculate_remaining_time(current_user)
          NotificationMailer.send_otp_email(current_user, current_user&.otp_secret_key).deliver!
          # NotificationMailer.delay(queue: 'high_priority_queue', priority: 10).send_otp_email(current_user, current_user.otp_secret_key)
          render_json_success("Login successful. OTP sent.", remaining_time, current_user&.id)
        end
      elsif current_user.present? && current_user.is_disabled
        render_user_disabled
      else
        render_unauthorized_error
      end
    rescue StandardError => e
      render_error("An error occurred: #{e.message}")
    end
  end

  #this method is responsible for the resend the otp
  def resend_otp
    begin
      self.current_user = User.find(params[:user_id])
      if current_user.present?
        remaining_time = calculate_remaining_time(current_user)
        if remaining_time > 0
          current_user&.otp_secret_key.blank? && (current_user.tap { |user| user.otp_secret_key = rand(100000..999999).to_s.rjust(6, '0') }.save(validate: false))
          NotificationMailer.send_otp_email(current_user, current_user&.otp_secret_key).deliver!
          # NotificationMailer.delay(queue: 'high_priority_queue', priority: 10).send_otp_email(current_user, current_user&.otp_secret_key)
          render_json_success("Login successful. OTP sent.", remaining_time, current_user&.id)
        else
          current_user.regenerate_and_send_otp
          remaining_time = calculate_remaining_time(current_user)
          NotificationMailer.send_otp_email(current_user, current_user&.otp_secret_key).deliver!
          # NotificationMailer.delay(queue: 'high_priority_queue', priority: 10).send_otp_email(current_user, current_user.otp_secret_key)
          # If remaining time is non-positive, the OTP has expired
          render_json_success("Login successful. OTP sent.", remaining_time, current_user&.id)
        end
      else
        render_unauthorized_error
      end
    rescue StandardError => e
      render_error("An error occurred: #{e.message}")
    end
  end

  # this method is responsible for the verify otp
  def verify_otp
    begin
      user = User.find(params[:user_id])
      otp = params[:otpValue]
      if user && (user.otp_secret_key == otp)
        session[:otp_verified] = true# adjust drift as needed
        render json: { success: true, message: 'OTP verification successful' }
      elsif user.nil?
        session[:otp_verified] = false
        render json: { success: false, message: 'User not found' }, status: :not_found
      else
        session[:otp_verified] = false
        render json: { success: false, message: 'Invalid OTP Entered' }, status: :unprocessable_entity
      end
    rescue StandardError => e
      render json: { error: "An error occurred: #{e.message}" }, status: :unprocessable_entity
    end
  end


protected

  def logout(message, type)
    self.current_user.forget_me if logged_in?
    cookies.delete :auth_token
    sso_logout
    _custom_url = custom_logout_url
    reset_session
    redirect_to_logout(message, type, _custom_url)
  end

  def sso_logout
    env_check = request.url.include?("mlldev") ? true : false
    access_token = cookies[:access_token]
    if access_token.present?
      SSOIntegration.new(access_token, env_check).revoke_token_api
      cookies.delete(:access_token, domain: :all) if get_sso_custom_url(env_check)
    end
  end

  def dashboard
    (current_user&.is_tt? ? messages_path : dashboard_path)
  end

  def calculate_remaining_time(user)
    otp_lifetime_minutes = 15
    user&.generated_at ||= Time.now and user.save(validate: false)
    expiration_time = user.generated_at + otp_lifetime_minutes.minutes
    (expiration_time - Time.now).to_i
  end

  def regenerate_and_send_otp(user)
    otp = rand(100000..999999).to_s.rjust(6, '0')
    user.generated_at = Time.now
    user.otp_secret_key = otp
    user.save(validate: false)
  
    send_otp(user.otp_secret_key)
  end

  def render_json_success(message, remaining_time, current_user_id)
    render json: { message: message, remaining_time: remaining_time, current_user_id: current_user_id }
  end

  def render_unauthorized_error
    render json: { error: 'Invalid email or password' }, status: :unauthorized
  end

  def render_error(message)
    render json: { error: message }, status: :unprocessable_entity
  end

  def render_user_disabled
    render json: { error: 'User Suspended, please contact admin' }, status: :unprocessable_entity
  end

  def get_sso_custom_url
    trigger_set_env_key(true)
    env_key = AppRequestConcern.env_url_keyword
    Rails.logger.info("SSO Integration: Session Controller env concern value:: env_key: #{env_key}, request.host:: #{request.host} and Rails.env: #{Rails.env}")
    sso_params ||= defined?(SSO_INTEGRATION_PARAMS) && SSO_INTEGRATION_PARAMS[env_key] || {}
    sso_params["singal_sign_on_url"] || ""
  end

  def custom_sso_login(sso_url, env_check)
    access_token = cookies[:access_token]
    if access_token.present?
      sso_integration = SSOIntegration.new(access_token, env_check)
      response = sso_integration.fetch_sso_token
      if response.present? && response["user_name"].present?
        authenticate_sso_user({login: response["user_name"]}, sso_url)
        # redirect_to dashboard and return
      else
        redirect_to sso_url and return
      end
    else
      redirect_to sso_url and return
    end
  end

  def authenticate_sso_user(params, sso_url)
    custom_url = params[:logout_url]
    attempt_user = User.find_by_login_or_email(params[:login])
    log_user = attempt_user&.login || params[:login]
    if !attempt_user.present?
      log_json("Invalid user")
      redirect_to sso_url and return
    elsif attempt_user.present? && attempt_user.is_disabled
      log_json("Disabled User", log_user)
      logout("Account Disabled, Please contact the Admin", :error)
    elsif attempt_user.suspended_or_rejected?
      log_json("Suspended user", log_user)
      logout("Account suspended", :error)
    else
      self.current_user = attempt_user
      self.custom_logout_url = custom_url if logged_in? && custom_url
      log_user = attempt_user&.login || params[:login]
      attempt_user.enable_user! if attempt_user.present? && attempt_user.unlock_user?
      self.mark_user_logged_in!
      log_json("Successfully logged in", log_user)
      redirect_to dashboard and return
    end
  end

  def authenticate_sso_user11(params)
    custom_url = params[:logout_url]
    attempt_user = User.find_by_login_or_email(params[:login])
    self.current_user = attempt_user
    self.custom_logout_url = custom_url if logged_in? && custom_url
    log_user = attempt_user&.login || params[:login]
    attempt_user.enable_user! if attempt_user.present? && attempt_user.unlock_user?
    if current_user.present? && current_user.is_password_expired?
        attempt_user = self.current_user
        self.current_user = nil
        log_json("Expired password", log_user)
        redirect_to reset_expired_password_users_url(id: attempt_user)
    else
      if attempt_user.present? && attempt_user.try(:unsuccessful_login_attempts) >= Rails.application.config.shipx_login_attempts_limit
        self.current_user = nil
        if Rails.application.config.shipx_lock_user_after_login_attempts_limit
          unless attempt_user.is_disabled?
            attempt_user.lock_user!
            log_json("Exceeded unsuccessful logins. Locking User", log_user)
          else
            log_json("Exceeded unsuccessful logins. User is locked", log_user)
          end
          error_message = "Account locked due to multiple login failures. Please contact the Admin"
          logout(error_message, :error)
        else
          log_json("Exceeded unsuccessful logins. Redirecting to captcha", log_user)
          redirect_to new_with_captcha_url(login: params[:login])
        end
      elsif !logged_in?
        log_json("Invalid Password", log_user)
        redirect_to_logout("Incorrect login or password", :error, custom_url)
        attempt_user.unsuccessful_login if attempt_user.present?
      elsif attempt_user.present? && attempt_user.is_disabled
        log_json("Disabled User", log_user)
        logout("Account Disabled, Please contact the Admin", :error)
      elsif current_user.suspended_or_rejected?
        log_json("Suspended user", log_user)
        logout("Account suspended", :error)
      elsif !compatible_browser?
        log_json("Incompatible browser", log_user)
        error_message = "Incompatible browser. Please use Chrome, Firefox, or IE 10+"
        logout(error_message, :error)
      else
        if self.current_user.term_acceptance_required?
          log_json("Acceptance required", log_user)
          redirect_to :action => :acceptance
        else
          if params[:remember_me] == "1"
            current_user.remember_me unless current_user.remember_token?
            cookies[:auth_token] = { :value => self.current_user.remember_token , :expires => self.current_user.remember_token_expires_at }
          end
          flash.clear
          if current_user.ui_notify_user?
            error = "Your password will expire <strong>".html_safe + "#{expires_in_days(current_user.password_expire_date)}" + "</strong>".html_safe  #Safe
            error += ". Please change the password well before <strong>#{current_user.password_expire_date.to_date}</strong> for continued access. <br/> <strong>Click on Profile -> Change Password. for password change.</strong>".html_safe
            flash[:error] = error
          end
          self.mark_user_logged_in!
          log_json("Successfully logged in", log_user)
        end
      end
    end
  end

end