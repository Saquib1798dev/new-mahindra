class SsoController < SessionsController
  before_action :get_sso_config
  before_action :login_required,  :except => [:init, :login, :mobile2, :metadata]
  
  def init
    req = OneLogin::RubySaml::Authrequest.new
    redirect_to(req.create(@sso_settings, RelayState: session[:return_to]))
  end

  def mobile2
    session[:return_to] = "/mobile2/"
    req = OneLogin::RubySaml::Authrequest.new
    redirect_to(req.create(@sso_settings, RelayState: session[:return_to]))
  end

  def login
    resp = OneLogin::RubySaml::Response.new(params[:SAMLResponse], settings: @sso_settings)
    if resp.is_valid?
      login_id = resp.nameid
      self.current_user = User.find_by_login_or_email(login_id)
      if self.current_user.blank? 
        logger.error("SSO Login: User not found in Shipx: #{login_id}")
        # It is ok to send this message as user is already authenticated. No security issue
        reset_session
        redirect_to_logout("User not configured", :error)
        return
      end
      if self.current_user.employed_by.self_or_shipx_customer_sso_config&.id != @sso_config.id
        logger.error("SSO Login: Company not conifgured for SSO")
        reset_session
        redirect_to_logout("Invalid Configuration", :error)
        return
      end
      self.mark_user_logged_in!
      self.custom_logout_url = @sso_config.custom_logout_url if @sso_config.custom_logout_url.present?
      session[:return_to] = params[:RelayState] if params[:RelayState].present?
      set_sso_cookie(params[:id])
      logger.info("SSO Login: user_id: #{login_id}")
      redirect_back_or_default dashboard
    else
      logout(resp.errors.join(','), :error)
    end
  end

  def metadata
    render xml: @sso_config.metadata(root_url)
  end

# Below code is applicable for IDP initiated slo. We are not implementing SP
# inititated slo. Our normal logout and can redirect to a custom url which
# can be IDP portal.

  def logout
    if params[:SAMLRequest].present?
      logout_req = OneLogin::RubySaml::SloLogoutrequest.new(params[:SAMLRequest], settings: @sso_settings)
      if !logout_req.is_valid?
        logger.error "IDP logout request is invalid"
        return render inline: logger.error
      end
      logger.info "IDP Logout request for #{logout_req.name_id}"
      self.current_user.forget_me if logged_in?
      cookies.delete :aid
      reset_session
      logout_response = OneLogin::RubySaml::SloLogoutresponse.new.create(@sso_settings, logout_req, nil, :RelayState => params[:RelayState])
      redirect_to logout_response
    else
      return render inline: "Unsupported"
    end
  end

  protected

  def get_sso_config
    sso_configs = SsoConfig.where(uid: params[:id])
    if sso_configs.blank? || sso_configs.size > 1
      redirect_to_logout("Invalid Url", :error)
    end
    @sso_config = sso_configs.first
    @sso_settings =  @sso_config&.settings(root_url)
  end

end
