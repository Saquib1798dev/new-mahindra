require 'jwt'
class AnalyticsController < DesktopController

  before_action :get_company_analytics_config
  before_action :get_view
  before_action :validate_config
  before_action :validate_config_redirect,    :only   => [:redirect]

  def show_view
    
    api_key = @company_analytics_config.api_key || Rails.application.config.metabase_api_key || nil
    unless api_key.present?
      logger.info("api_key not found")
      flash[:error] = "Configuration Issue with api key" 
      redirect_to_referer_or_default(dashboard_path) and return
    end
    param_view = params[:view]
    view = @view
    @view_type = @view[CompanyAnalyticsConfig::VIEW_TYPE]
    custom = view['custom']
    unless view.present?
      logger.info("view not found")
      flash[:error] = "View Not Found"
      redirect_to_referer_or_default(dashboard_path) and return
    end
    unless (!custom && has_privilege?("analytics_" + param_view)) ||  (custom && has_privilege?("__custom_analytics_" + param_view))
      # If we have out of box dashboard with view name "abcd". And customer company is not given privilege to it. But he may be able to access to it by creating __custom_analytics_abcd
      logger.info("Not found privilege for analytics"+param_view)
      flash_no_permission_error
      return
    end
    # Setting expiring of json web token to 1800s. It will work for 28 minutes as Metabase resets jwt library now to + 2 minutes. :) 
    exp = Time.now.to_i + 1800
    view_params = CompanyAnalyticsConfig.view_params(view[CompanyAnalyticsConfig::VIEW_PARAMS])
    begin
      mb_params = view_params.map{|v| [v,  @current_user.send(v.to_sym).is_a?(Array) ? @current_user.send(v.to_sym) : @current_user.send(v.to_sym).to_s] }.to_h
    rescue NoMethodError => e
	    flash[:error] = "Invalid Param: #{e&.name.to_s}. Please check Report Configuration"
      redirect_to_referer_or_default(dashboard_path)
    end
    payload = {
      :resource => {@view_type => view["metabase_id"]},
      :params => mb_params,
      :exp => exp
    }
    logger.info("payload to metabase is " + payload.to_s)
    token = JWT.encode payload, api_key

    unlocked_parameters = request.query_parameters.map{|k,v| "#{k.to_s.gsub(/^_mb_/, "")}=#{v.to_s}" if k.to_s.starts_with?("_mb")}.compact.join('&')

    @iframe_url = "#{@metabase_base_url.to_s}/embed/#{view["type"]}/#{token}#{'?' if unlocked_parameters.present?}#{unlocked_parameters}#bordered=false&titled=true"
    @view_height = view[CompanyAnalyticsConfig::VIEW_HEIGHT].presence || "520"

  end

  def redirect
    unless has_privilege?("analytics_redirect")
      logger.info("No privilege for analytics_redirect")
      flash_no_permission_error
      return
    end
    url = URI.encode(@metabase_base_url.to_s + "/api/session")
    payload = {"username": @analytics_company_admin_user, "password": @analytics_company_admin_passwd }
    response = HttpSender.new(url, nil).post_json(payload.to_json)
    case response
    when Net::HTTPSuccess then 
      response_json = JSON.parse(response.try(:body))
      cookie_val = response_json['id']
      if cookie_val.present?
        cookies['metabase.SESSION_ID'] = { value: cookie_val, domain: @root_domain}
        cookies['metabase.SESSION'] = { value: cookie_val, domain: @root_domain}
        redirect_to @metabase_base_url 
      else 
        logger.info("Login to metabase issue. Response from Metabase " + response.try(:body).to_s)
        flash_no_permission_error
      end
    else 
      logger.info("Unexpected respone received from metabase. Response code " + response.try(:code).to_s)
      logger.info("Response Body " + response.try(:body).to_s)
      flash_no_permission_error
    end
 end

  private

  def get_company_analytics_config
    @company_analytics_config = @current_company.try(:company_analytics_config).presence || @current_company.try(:first_shipx_customer_vendor).try(:company_analytics_config).presence || @current_company.try(:shipx_customer).try(:company_analytics_config)
    flash_no_permission_error unless @company_analytics_config.present? && @company_analytics_config.analytics_enabled
  end

  def get_view
    @view = @company_analytics_config.view(params[:view])
  end

  def flash_no_permission_error
    flash[:error] = "You do not have permission to access this page"
    redirect_to_referer_or_default(dashboard_path)
  end

  def validate_config
    @metabase_base_url = @company_analytics_config.analytics_base_url || Rails.application.config.default_metabase_base_url || nil
    logger.info("Metabase Base URL " + @metabase_base_url.to_s)
    flash_no_permission_error and return unless @metabase_base_url.present? 
  end
      
  def validate_config_redirect
    logger.info("In validate_config_redirect")
    @analytics_company_admin_user = @company_analytics_config.analytics_company_admin_user
    @analytics_company_admin_passwd = @company_analytics_config.analytics_company_admin_passwd
    logger.info("user: "+@analytics_company_admin_user)
    flash_no_permission_error and return unless @analytics_company_admin_user.present? &&  @analytics_company_admin_passwd.present? 
    @root_domain = Rails.application.config.root_domain
    unless @metabase_base_url.include?(@root_domain) 
      flash[:error] = "Configuration issue with metabase url or root domain" 
      redirect_to_referer_or_default(dashboard_path) and return
    end
  end
end
