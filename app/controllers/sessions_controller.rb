    # This controller handles the login/logout function of the site.
class SessionsController < ApplicationController
  before_filter :login_required,  :except => [:new, :create, :new_with_captcha, :create_with_captcha, :secure, :destroy, :login]
  skip_before_filter :verify_authenticity_token
  skip_before_filter :validate_user_accepted_term
  after_filter :update_tracked_field, :only => [:create, :create_with_captcha, :switch_session]
  #ssl_required :secure

  def new
    @selected_nav_link = 'home' # for highlighting top navigation link
    if current_user
      redirect_to dashboard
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
          redirect_back_or_default dashboard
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

protected

  def logout(message, type)
    self.current_user.forget_me if logged_in?
    cookies.delete :auth_token
    _custom_url = custom_logout_url
    reset_session
    redirect_to_logout(message, type, _custom_url)
  end

  def dashboard
    (current_user.is_tt? ? messages_path : dashboard_path)
  end
end
