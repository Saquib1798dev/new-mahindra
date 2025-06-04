# Filters added to this controller apply to all controllers in the application.
# Likewise, all the methods added will be available for all controllers.

require 'barby'
require 'barby/barcode/code_39'
require 'barby/outputter/png_outputter'
require 'barby/barcode/qr_code'

class ApplicationController < ActionController::Base
  include AuthenticatedSystem
  include Userstamp
  include SimpleCaptcha::ControllerHelpers

  #uncommented
  include FaceboxRender

  include RequestsHelper
  include ActionView::Helpers::DateHelper

  #this is the older syntax
  
  # before_filter :set_body_id
  # before_filter :set_current_user
  # before_filter :set_mobile
  # before_filter :log_additional_data
  # before_filter :validate_user_accepted_term

  before_action :set_body_id
  before_action :set_current_user
  before_action :set_mobile
  before_action :log_additional_data
  before_action :validate_user_accepted_term
  # Comment following line after ACL exercise is completed. @nkj
  before_action :log_request
  #around_action :log_statistics
  around_action :log_request_to_api_metadata_default
  around_action :restrict_concurrent_request_default
  around_action :change_time_zone, if: :current_user
  before_action :convert_xml_to_json
  before_action :set_env_url_keyword

  rescue_from ActionController::InvalidAuthenticityToken, :with => :redirect_to_root_path


#  rescue_from ShipxException do |exception|
#      flash[exception.type] = exception.message
#      if exception.culprit == "iquote"
#        redirect_to quotes_path
#      end
#  end

  
  rescue_from StandardError do |exception|
    ERROR_COUNTER.increment(
      labels: {
        exception: exception.class.to_s,
        controller: params[:controller],
        action: params[:action]
      }
    )

    Rails.logger.error("[EXCEPTION] #{exception.class}: #{exception.message}")
    raise exception # optional: re-raise to let Rails render 500 page
  end

  helper :all # include all helpers, all the time

  # See ActionController::RequestForgeryProtection for details
  # Uncomment the :secret if you're not using the cookie session store
  protect_from_forgery # :secret => 'd56e94dd196d75bf4db7267a54d1e6cd'
  
  # See ActionController::Base for details 
  # Uncomment this to filter the contents of submitted sensitive data parameters
  # from your application log (in this case, all fields with names like "password"). 
  #filter_parameter_logging :password -- Rails3 moved application.rb
  #include SslRequirement


  def convert_xml_to_json
    if request.content_type == "application/xml"
      @xml_params = Hash.from_xml(request.raw_post)
      params[@xml_params.keys.first] = @xml_params[@xml_params.keys.first]
    end
  end

  def permission_denied
    flash[:error] = "Sorry, you are not allowed to access that page."
    redirect_to_referer_or_default dashboard_path
    #redirect_back_or_default root_url
  end

  def validate_user_accepted_term
    if current_user.present? && current_user.employed_by.accepted_term_required && !current_user.accepted_term_at.present?
      flash[:error] = "Sorry, you are not allowed to access that page."
      redirect_to :controller => "sessions", :action => "acceptance"
    end
  end

  def build_new_event(eventable, attrs={})
    _location_type = eventable.is_a?(Manifest) && eventable.can_trasloading_trip_dispacted_from_city(current_user) ? 'city' : 'event_facility'
    attrs = {:location_type => _location_type, :event_location_facility_id => current_user.facility_id}.merge(attrs)
    eventable.events.build(attrs)
  end

  def log_json(message, user_id=nil)
    logger.info({user_id: user_id.presence || current_user.try(:login), controller: controller_name, action: action_name, message: message}.to_json)
  end

  def log_request
    logger.info("### ACL_exercise: Controller accessed | user_id: #{current_user.try(:login).presence || current_user.try(:id)} | privilege_group: #{current_user.try(:privilege_group).try(:name)} | company: #{current_user.try(:company).try(:name)} | controller: #{controller_name} | action: #{action_name} | url: #{request.original_fullpath} | privileges: na ");
  end

  def authorize_filter(privilege_symbols, skip_check=false)
    logger.info("### ACL_exercise: Checking if current_user_has_privilege to #{privilege_symbols.to_s} ; skip_check: #{skip_check.to_s}")
    # Comment following line after acl exercise is compelted. @nkj
    logger.info("### ACL_exercise: Checking if user has privilege; user_id: #{current_user.try(:login).presence || current_user.try(:id)} | privilege_group: #{current_user.try(:privilege_group).try(:name)} | company: #{current_user.try(:company).try(:name)} | controller: #{controller_name} | action: #{action_name} | url: #{request.original_fullpath} | privileges: #{privilege_symbols.to_s} ");
    return if skip_check
    unless has_one_of_privileges?(privilege_symbols)
      logger.error("### ACL_exercise: Current user doesn't have access" )
      permission_deny_on_privilege_issue = Rails.application.config.permission_deny_on_privilege_issue.presence || false
      if permission_deny_on_privilege_issue
        permission_denied
      else
        logger.info("### ACL_exercise: Ignoring privilege not available; user_id: #{current_user.try(:login).presence || current_user.try(:id)} | privilege_group: #{current_user.try(:privilege_group).try(:name)} | company: #{current_user.try(:company).try(:name)} | controller: #{controller_name} | action: #{action_name} | url: #{request.original_fullpath} | privileges: #{privilege_symbols.to_s} ");
        #Let user continue with logging only
      end
    end
  end

  def log_request_to_api_metadata_default
    if self.controller_path.present? &&  !controller_path.starts_with?("integration/")
      # We are handling for integration from integrations_controller. We should finally merge and do for integration also here. For, now keeping separate. And do not log even if somebody has configured for integration
      conf = Rails.application.config.api_metadata.send(self.controller_name.to_sym)
      ### Check if conf is hash  or :_all with ref configuration or any action name with or array with action name
      if conf.present? && ((conf.is_a?(Hash) && (conf.keys.include?(:_all) || conf.keys.include?(self.action_name.to_sym))) ||
                           (conf  == :_all || conf == self.action_name.to_sym || (conf.is_a?(Array) && conf.include?(self.action_name.to_sym) ) ) )
        attrs = conf.is_a?(Hash) ?  conf[self.action_name.to_sym] || conf[:_all] : {}
        log_request_to_api_metadata(attrs)
        yield
        update_api_metadata(attrs)
      else
        yield
      end
    else
     yield
    end
  end

  def log_request_to_api_metadata(attrs)
    api_metadata = ApiMetadata.new()
    api_metadata.user_agent =    request.headers["HTTP_USER_AGENT"]
    api_metadata.user_id = current_user&.id
    if request.headers["HTTP_X_SHIPX_API_KEY"].present?
     api_metadata.login_type =    "api_key"
    else
     api_metadata.login_type =    "session"
    end
    api_metadata.shipx_customer_id = current_company&.shipx_customer_id
    api_metadata.api_input = params.to_json if ApiMetadata.api_tracking_mode_is_full? &&  params[:action] != "login"
    api_metadata.guid = request.uuid
    api_metadata.request_tag = params[:mtag] if params.present? && params[:mtag].present?
    api_metadata.client_ip = request.ip
    api_metadata.format = params[:format] || request.content_type
    api_metadata.controller = params[:controller]
    api_metadata.action = params[:action]
    api_metadata.uri = request.url
    [:ref1, :ref2, :ref3].each  do |method|
      next unless attrs.present? && attrs[method].present?
      case attrs[method][:location]
      when :params
        api_metadata.send("#{method}=", params[attrs[method][:prop]]) if params.present? && attrs[method][:prop].present?
      else
        Rails.logger.info("API Metadata configuration issue - #{attrs[method][:location]} is not supported")
      end
    end
    api_metadata.save
    @api_metadata = api_metadata

  end

  def update_api_metadata(attrs)
    @api_metadata.response_http_code = status
    @api_metadata.save!
  end


  def restrict_concurrent_request_default
    if self.controller_name.present? && Rails.application.config.restrict_concurrent_requests.send(self.controller_name.to_sym).present? && Rails.application.config.restrict_concurrent_requests.send(self.controller_name.to_sym).include?(self.action_name.to_sym)
      restrict_concurrent_request
      yield
      remove_concurrent_request_lock
    else
      yield
    end
  end

  def restrict_concurrent_request(expiry_time=5.minutes, hash_params=false, hash_data=nil , redirect_path=dashboard_path, error_first_stmt = "An instance of this action is already being performed by you.")
    return unless current_user.present?
    hash_data = params[:id] if !hash_params.present? && !hash_data.present? && params[:id].present?
    last_cached_time = User.cache_read(:restrict_concurrent_request, concurrent_request_lock_cache_key(hash_params, hash_data))
    if last_cached_time.present?
      logger.info("Found concurrent requests. Blocking user from proceeding")
      flash[:error] = "#{error_first_stmt.to_s} Please wait for it to get completed or try again in sometime"
      redirect_to_referer_or_index_or_default redirect_path
    else
      User.cache_fetch(expiry_time, concurrent_request_lock_cache_key(hash_params, hash_data)) do
        DateTime.now.to_i
      end
    end
  end

  def remove_concurrent_request_lock(hash_params=false, hash_data=nil)
    return true unless current_user.present?
    hash_data = params[:id] if !hash_params.present? && !hash_data.present? && params[:id].present?
    begin
      User.cache_delete(:restrict_concurrent_request, concurrent_request_lock_cache_key(hash_params, hash_data))
    rescue Exception => e
      logger.error("Exception occurred while deleting cache #{concurrent_request_lock_cache_key(hash_params, hash_data)}");
      logger.error("e.to_s")
    end
    true #Always return true.
  end

  def concurrent_request_lock_cache_key(hash_params=false, hash_data=nil)
    cache_key = "User-#{current_user&.id}/#{params[:controller]}/#{params[:action]}"
    cache_key += "/#{Digest::MD5.hexdigest(hash_params.except(:authenticity_token, :controller, :action))}" if hash_params
    cache_key += "/#{Digest::MD5.hexdigest(hash_data.to_s)}" if !hash_params && hash_data.present? ## choosing to use hash_data only if hash_params = false
    cache_key
  end

  def expires_in_days(expiry_date)
    expiry_date.to_date == Date.today ? "today" : "in #{distance_of_time_in_words(expiry_date, Date.today)}"
  end

  def trigger_set_env_key(force=false)
    set_env_url_keyword(force)
  end

  protected

  def set_env_url_keyword(force=false)
    return if !force && AppRequestConcern.env_url_keyword.present? && AppRequestConcern.user_access_token.present?
    if request.host.include?("localhost") || request.host.include?("0.0.0.0")
      AppRequestConcern.env_url_keyword = "development"
    elsif request.host.include?("mlldev")
      AppRequestConcern.env_url_keyword = "development_env"
    elsif request.host.include?("qa")
      AppRequestConcern.env_url_keyword = request.host.include?("upgrade") ? "testing_upgrade" : "testing"
    else
      AppRequestConcern.env_url_keyword = request.host.include?("mycargo360") ? "production_upgrade" : "production"
    end
    AppRequestConcern.user_access_token = cookies[:access_token] if current_user.present?
    Rails.logger.info("SSO Integration: Application Controller env concern value:: AppRequestConcern.env_url_keyword: #{AppRequestConcern.env_url_keyword}, request.host:: #{request.host}")
  end

  def has_permission?(permission, object)
    permissioned_object?(object) &&
      object.is_user_permitted?(current_user, permission)
  end

  def is?(company_roles, object)
    if permissioned_object?(object)
      company_role_proc = Proc.new { |company_role| object.company_has_role?(current_company_id, company_role) }
      if company_roles.is_a?(Array)
        company_roles.any? { |company_role| company_role_proc.call(company_role) }
      else 
        company_role_proc.call(company_roles)
      end
    else
      false
    end
  end

  def permissioned_object?(object)
    object.present? &&
      PERMISSIONED_MODELS.include?(object.class.base_class.name)
  end


  #is this actually commented
#  def has_company_privilege?(privilege_symbol)
#    if !current_user.is_management && current_user.designation =~ /store/i
#      company = Company.find_by_name(CONSUMER_COMPANY)
#      company.has_company_privilege?(privilege_symbol)
#    else
#      current_company.has_company_privilege?(privilege_symbol)
#    end
#  end

  def has_privilege?(privilege_symbol)
    current_user.present? && current_user.has_privilege?(privilege_symbol)
  end

  alias has_company_privilege? has_privilege? 

  def has_one_of_privileges?(privilege_symbols)
    privilege_symbols = [privilege_symbols].flatten
    privilege_symbols.each do |privilege_symbol|
      if has_privilege?(privilege_symbol)
        return true
      end
    end
    return false
  end

  helper_method :has_permission?, :is?, :permissioned_object?, :has_company_privilege?, :has_privilege?

  def formatted_date2(date=Time.current, with_time=false)
    if date.present?
      if date.is_a?(String)
        date
      else
        date = date.in_time_zone if date.is_a?(DateTime) || date.is_a?(Time)
        with_time ? date.strftime('%d-%b-%Y %I:%M %p') : date.strftime('%d-%b-%Y')
      end
    end
  end
  helper_method :formatted_date2



  def render_facebox_block
    respond_to do |format|
      format.html
      format.js { render_to_facebox}
    end
  end

  def send_new_quote_email
    if Rails.application.config.shipx_production
      recepients = NEW_QUOTE_NOTIFICATION_EMAIL_LIST
      if SidekiqWorker.is_worker_active?(QuoteSummaryToOpsWorker)
        Rails.logger.info("ApplicationController---send_new_quote_email---QuoteSummaryToOpsWorker---")
        QuoteSummaryToOpsWorker.perform_async(@quote.id, recepients)
      else
        Rails.logger.info("ApplicationController---send_new_quote_email---DelayedJob---")
        QuoteMailer.delay.summary_to_ops(@quote, recepients)
      end
    end
  end

  def set_body_id
    if !current_user.blank? && current_user
      @body_id = 'body-inside'
    else
      @body_id = 'body-index'
    end
  end

  ['invoices', 'quotes', 'proposals', 'bookings', 'settings', 'home', 'reports', 'deliveries', 'vehicles', 'inventories','tasks','challans'].each do |name|
    define_method "set_menu_to_#{name}" do
      @selected_menu = name
    end
  end

  def set_menu_to_service_providers_or_shippers(company)
    if company.instance_of? ServiceProvider
      @selected_menu = 'service_providers'
    elsif company.instance_of? Shipper
      @selected_menu = 'shippers'
    end
  end

  def shipper?
    @is_shipper ||= (current_user && current_user.employed_by.is_a?(Shipper) ? true : false)
  end
  alias current_company_is_a_shipper? shipper?
  helper_method :current_company_is_a_shipper?

  def service_provider?
    @is_service_provider ||= (current_user && current_user.employed_by.is_a?(ServiceProvider) ? true : false)
  end

  alias current_company_is_a_service_provider? service_provider?
  helper_method :current_company_is_a_service_provider?

  def mediator?
    @is_mediator ||= (current_user && current_user.employed_by.try(:is_mediator) ? true : false)
  end

  alias current_company_is_a_mediator? mediator?
  helper_method :mediator?, :current_company_is_a_mediator?

  def tt?
    @is_tt ||= (current_user && current_user.is_tt?)
  end

  def mediator_for_atleast_one_company?
    @mediator_for_atleast_one_company ||= (current_company && current_company.is_mediator_for_atleast_one_company?)
  end
  helper_method :mediator_for_atleast_one_company?

=begin  
  def current_company
    @current_company ||= current_user.try(:employed_by)
  end

  def current_company_id
    @current_company_id ||= current_user.company_id || current_company.id
  end
  helper_method :current_company_id
=end

  def show_names?
    true || current_company.try(:show_names) # for now
  end

  helper_method :shipper?, :service_provider?, :tt?, :show_names?

  def disallow_if_partner_is_shipx_primary_customer(partner_id)
    partner_id = partner_id.try(:to_i)

    if current_company.id != partner_id && Transtech.shipx_customer?(partner_id)
      flash[:notice] = "You don't have permission to view this company"
      redirect_to_referer_or_default dashboard_path
    end
  end

  def reference_number(quote_or_id)
    if quote_or_id.is_a?(Request)
      quote_or_id.reference_number
    else
      "R" + quote_or_id.to_s
    end
  end
  helper_method :reference_number

  def choose_and_render_response_template(quote, action, template_name = nil)
    if template_name.present?
      render :action => get_response_template_name(template_name, action)
    elsif @quote.is_ftl? || @quote.should_set_ftl_response_template?
      render :action => get_response_template_name("road_ftl", action)
    elsif @quote.is_ltl?
      render :action => get_response_template_name("road_ltl", action)
    end
  end

  def get_response_template_name(mode, action)
    mode.present? ? (mode + '_' + action + '.html.erb') : (action + '.html.erb')
  end

  def localize_ready_for_pickup_at
    if params[:quote][:ready_for_pickup_at].present?
      params[:quote][:ready_for_pickup_at].gsub!('/','-')
    end
  end

  def localize_expires_at
    if params[:expires_at].present?
      params[:expires_at].gsub!('/','-')
    end
  end

  def state(comma_separated_city_and_state_string)
    if comma_separated_city_and_state_string.present? && comma_separated_city_and_state_string != Quote::PROMPT_TEXT
      str_array = comma_separated_city_and_state_string.split(',')
      str_array = str_array.each{ |s| s.sanitize!}.select {|s| s.present?}
      (str_array.size == 1) ? "" : str_array.last
    end
  end

  def new_map(zoom_level=4, lat=BASE_LAT_LNG.first, lng=BASE_LAT_LNG.last)
    @map = GMap.new("map_div")
    @map.control_init(:large_map => true, :map_type => true)
    @map.center_zoom_init([lat, lng], zoom_level)
  end

  def show_city(city, city_icon=true)
    @map.icon_global_init( GIcon.new( :image => "/images/blue-dot.png", :icon_size => GSize.new( 32,32 ), :icon_anchor => GPoint.new(12,38), :info_window_anchor => GPoint.new(9,2) ), "city_icon")
    city_icon = Variable.new("city_icon")
    if city_icon == true
      marker = GMarker.new(city, :title => city, :icon => city_icon)
    else
      marker = GMarker.new(city, :title => city)
    end
    @map.overlay_init(marker)
  end

  def initialize_map(facilities, zoom_level=5, focus=false)
    facility = focus ? facilities.first : current_company.primary_facility
    lat, lng = facility.try(:lat), facility.try(:lng)
    new_map(zoom_level, lat, lng)
    facilities.each do |facility|
      @marker = GMarker.new(facility.city, :title => facility.name)
      @map.overlay_init(@marker)
    end
  end

  def show_hubs(cities=[])
    @map.icon_global_init( GIcon.new( :image => "/images/green-dot.png", :icon_size => GSize.new( 32,32 ), :icon_anchor => GPoint.new(12,38), :info_window_anchor => GPoint.new(9,2) ), "hub_icon")
    hub_icon = Variable.new("hub_icon")
    Hub.includes(:coordinate).all.each do |h|
      next if cities.include?(h.city)
      marker = GMarker.new(h.name, :title => h.name, :icon => hub_icon)
      @map.overlay_init(marker)
    end
  end

  def show_lanes(lanes)
    lanes.each do |lane|
      #show_city(lane.destination_coordinate.city, false) if lane.destination_is_facility?
      show_city(lane.destination_coordinate.city, false) if lane.try(:destination_coordinate).try(:city).present?
      polyline = GPolyline.new([lane.origin_latlng, lane.destination_latlng].compact, "#990000", 6, 0.5)
      @map.overlay_init(polyline)
    end
  end

  def show_geotrack(geolocations,zoom_level=14,focus=true)
    lat, lng = (focus == true ? [geolocations.first.lat, geolocations.first.lng] : BASE_LAT_LNG)
    new_map(zoom_level, lat, lng)

    @map.icon_global_init( GIcon.new( :image => "/images/blue-dot.png", :icon_size => GSize.new( 32,32 ), :icon_anchor => GPoint.new(12,38), :info_window_anchor => GPoint.new(9,2) ), "blue_icon")
    blue_icon = Variable.new("blue_icon")
    @map.icon_global_init( GIcon.new( :image => "/images/green-dot.png", :icon_size => GSize.new( 32,32 ), :icon_anchor => GPoint.new(12,38), :info_window_anchor => GPoint.new(9,2) ), "green_icon")
    green_icon = Variable.new("green_icon")
    
    path = [];
    last = geolocations.size - 1
		geolocations.each_with_index do |geo_location, i|
      current_location_marked = (i == last ? false : true)
      marker = GMarker.new([geo_location.lat,geo_location.lng], :title=> "#{geo_location.phone_number} at #{formatted_date2(geo_location.created_at, true)}",:clickable=>true, :icon=> (current_location_marked ? green_icon : blue_icon))
      @map.overlay_init(marker)
      path.push([geo_location.lat,geo_location.lng])
    end
    path.reverse!
    polyline = GPolyline.new(path, "#990000", 2, 0.5)
    @map.overlay_init(polyline)
  end

  # TODO Refactor this and possibly merge with show_city
  def show_lrs(lrs, type='normal')
    show_blue_icon = (type == 'normal' ? true : false)
    if show_blue_icon == true
      @map.icon_global_init( GIcon.new( :image => "/images/blue-dot.png", :icon_size => GSize.new( 32,32 ), :icon_anchor => GPoint.new(12,38), :info_window_anchor => GPoint.new(9,2) ), "blue_icon")
      city_icon = Variable.new("blue_icon")
    else
      @map.icon_global_init( GIcon.new( :image => "/images/green-dot.png", :icon_size => GSize.new( 32,32 ), :icon_anchor => GPoint.new(12,38), :info_window_anchor => GPoint.new(9,2) ), "green_icon")
      city_icon = Variable.new("green_icon")
    end
    lrs.each do |lr|
      #area = "#{lr.consignee_pin}, #{lr.consignee_city}"
      area = "#{lr.consignee_city}, #{lr.consignee_state}"
      marker = GMarker.new(area, :title => "Consignment # #{lr.number}", :icon => city_icon)
      @map.overlay_init(marker)
    end
  end

 def set_current_user
  #this worked as well
  Authorization.current_user = current_user
 end

 def print_headers
   return # @venky Remove this
   if logger.debug?  then
       logger.debug request.env.inspect
       logger.debug "HTTP_USER_AGENT=" + request.env["HTTP_USER_AGENT"]
   end
 end

  #MOBILE_AGENT_PATTERN = ["nokia","blackberry","iphone","samsung","^[;]lg[;]","'audiovox",
  MOBILE_AGENT_PATTERN = ["mobile", " android [0-9._-]*", "^[;]lg[;]","'audiovox",
    "^rim","palm", "windows ce","mitsu","up.browser", "up.link","^sie-", "netfront", "^mot[-o]" , "sagem",
    "^telit","xhtml browser","^ericy-", "^zte", "^nec-" , "^acs-" , "^philips", "^panasonic",
    "^vodafone", "^qc" , "^kwc","^sanyo", "^sharp","^kddi" ,"^hitachi","^compal","^raks" ,
    "^telme", "^dbtel", "^nem", "^sendo", "^benq","^bird","^docomo","avantgo",
    "minimo" ,"pie","xiino","ppc","opera mobi","opera mini","windows phone","symbian","regking",
    "epoc","j2me","armv[0-9]","elaine"]

=begin
 MOBILE_AGENT_PATTERN = 'nokia|blackberry|iphone|samsung|^[;]lg[;]|audiovox|' +
                       '^rim|palm|windows ce|mitsu|up.browser|up.link|^sie-|netfront|^mot[-o]|sagem|' +
                       '^telit|xhtml browser|ericsson|^ericy-|^zte|^nec-|^acs-|^philips|^panasonic|' +
                       '^vodafone|^qc|^kwc|^sanyo|mobile|^sharp|^kddi|^hitachi|^compal|^raks|' +
                       '^telme|^dbtel|^nem|^sendo|^benq|^bird|htc|^docomo|avantgo|' +
                       'minimo|pie|xiino|ppc|opera mobi|opera mini|windows phone|symbian|regking|' +
                       'epoc|j2me|armv[0-9]|elaine|'
=end
 
  def set_mobile
    print_headers
    @mobile = false
    # Perhaps some crawler is hitting shipx.in without any user_agent set. This
    # is generating exceptions everyday.
    if request.user_agent.present? && !["application/json", "application/xml"].include?(request.content_type)
      user_agent = request.user_agent.downcase
      MOBILE_AGENT_PATTERN.each do |pattern|
       if user_agent.match(pattern) && user_agent.match('mobile')
         @mobile = true
         break
       end
     end
     #request.format = :mobile if @mobile && params[:controller] != 'about'
   end
  end

  def redirect_if_mobile
    redirect_to mobile_dashboard_path if mobile?
  end

  def redirect_if_not_mobile
    redirect_to dashboard_path unless mobile?
  end

  def mobile?
    return false if params[:type] == "browser-view"
    @mobile
  end
  helper_method :mobile?

  def redirect_to_referer_or_default(default_path)
    if request.referer.present? && request.referer != request.url
      redirect_to request.referer
    else
      redirect_to default_path
    end
  end

  def redirect_to_referer_or_index_or_default(default_path)
    if request.referer.present? && request.referer != request.url
      redirect_to request.referer
    elsif (self.respond_to?(:index) || self.respond_to?(:home) ) && request.url != url_for(action: :index)
      redirect_to url_for(action: :index)
    else
      redirect_to default_path
    end
  end

  def requestable_params(requestable)
    {:requestable_type => requestable&.class&.base_class&.name, :requestable_id => requestable&.id}
  end
  helper_method :requestable_params

  def chargeable_params(chargeable_obj)
    {:chargeable_type => chargeable_obj&.class&.base_class&.name, :chargeable_id => chargeable_obj&.id}
  end
  helper_method :chargeable_params

  def attachable_params(attachable)
    {:attachable_type => base_model_name(attachable), :attachable_id => attachable.id}
  end

  helper_method :attachable_params

  def vendor_view?
    params[:partner].present? && params[:partner] == VENDOR
  end

  def hub_view?
    params[:partner].present? && params[:partner] == HUB_COMPANY
  end

  def vendor?
    @partner_type == VENDOR
  end
  helper_method :vendor?

  def customer?
    @partner_type == CUSTOMER
  end
  helper_method :customer?

  def hub_company?
    @partner_type == HUB_COMPANY
  end
  helper_method :hub_company?

  # TODO hack
  def consumer_company
    Company.consumer_company
  end
  helper_method :consumer_company

  def messageable_link(messageable)
    #if messageable.is_a?(Quote) && messageable.is_booked
    #  quote_response_path(messageable, messageable.booked_service_provider_response)
    #elsif messageable.is_a?(Quote)
    #  quotes_path
    if messageable.is_a?(Request)
      if has_permission?(READ, messageable)
        correct_request_path(messageable)
      else
        response = messageable.responses.detect { |r| r.readable?(current_company_id) }
        response.present? ? correct_request_response_path(messageable, response) : '#'
      end
    elsif messageable.is_a?(Challan)
      procurement_challan_path(messageable.response_id, messageable)
    elsif messageable.is_a?(Lr)
      consignment_path(messageable)
    elsif messageable.is_a?(ProposalResponse)
      rfp_headers_path
    elsif messageable.is_a?(Payment)
      show_advance_paid_entry_charges_path(chargeable_params(messageable.payment_entity).merge(:advance_paid_line_item_id => messageable.id))
    elsif messageable.is_a?(Ct::Task)
      messageable.trackable.class == MarketVehicleAuth ? pickup_request_path(messageable.trackable.request.id) : show_task_detail_path(messageable, :from_entity => true)
    elsif messageable.is_a?(Pod)
      consignment_path(messageable&.lr)
    else
      messageable
    end
  end
  helper_method :messageable_link

  def request_referer(controller, action)
    (request.referer.present? && params[:controller].present? && params[:controller] == controller &&
    params[:action].present? && params[:action] == action) ? request.referer : nil
  end

  def base_model_name(obj) 
    clz = obj.class
    if (obj.is_a?(TransportOrder) || obj.is_a?(QuoteServiceProviderResponse)) then 
      clz.try(:name) 
    elsif obj.is_a?(ActiveRecord::Base) 
      while (clz.superclass != ActiveRecord::Base && clz.superclass != nil) do 
        clz = clz.superclass
      end
    end
    clz.try(:name)
  end
  helper_method :base_model_name

  #exception_data :additional_data

  def log_additional_data
    if current_user.present?
      request.env['exception_notifier.exception_data'] = {:user_name  => @current_user.name,
       :user_email => @current_user.email,
       :company    => current_company.name}
    end
  end

  COMPATIBLE_BROWSER_PATTERN = ["chrome", "firefox", "msie 10", /trident.*rv:1[1-9]/]
  def compatible_browser?
    return mobile? ||
            (request.user_agent.blank? && !Rails.application.config.shipx_production) ||
            (request.user_agent.present? && COMPATIBLE_BROWSER_PATTERN.detect { |p| request.user_agent.downcase.match(p) })
  end

  def render_print(template_base_name, print_xml=nil, template_priority_order=[], reference=nil, template_date=Date.current, print_format = nil)
    print_xml = add_current_user_info_to_xml(print_xml) if print_xml.present? 
    template = TemplateHelper.template(SHIPX_PRINT, template_base_name, template_priority_order, reference, template_date, print_format)
    @content = ShipX::Xslt.new(template).apply_to(print_xml) if template.present? && print_xml.present?
    @print = true
    render :template => 'common_partials/xslt', :layout => 'print'
  end

  def redirect_to_logout(message=nil, type=:error, custom_url=nil)
    if custom_url
logger.info "Redirecting to #{custom_url}"
      custom_url = custom_url + "?message=#{message}&type=#{type.to_s}" if message.present?
      redirect_to URI.escape(custom_url)
    else
      if message
        type = :error unless [:error, :notice].include?(type)
        flash[type] = message
      end
logger.info "Redirecting to new_sessions_path"
      # redirect_to new_session_path
      redirect_to get_new_session_path
    end
  end

  def get_new_session_path
    request.original_url.include?('mobile2') ? new_mobile2_session_path : new_session_path
  end
  
  def js_redirect_to(path)
    render js: %(window.location.href='#{path}') and return
  end

  def generate_barcode(number)
    barcode_full_path = Rails.root.join('public','barcodes', 'barcode_'+number+'.png'); 
    barcode = Barby::Code39.new(number)
    File.open(barcode_full_path.to_s,'w') { |f| f.write barcode.to_png(:margin => 3,:xdim =>3 , :height=>40) }
  end
  
  def set_task_setting_action(path,diff_path=nil)
    diff_path = path if diff_path.blank?
    return (params[:type] == TASK ? (diff_path+"?type=#{TASK}") : path)
  end

  def create_safe_text_with_link(prefix, link_anchor, link_path, suffix=nil)
    [prefix, ActionController::Base.helpers.link_to(link_anchor, link_path), suffix].select(&:present?).safe_join_for_html(" ")
  end

  def change_time_zone(&block)
    Time.use_zone(current_user&.time_zone || Rails.application.config.time_zone, &block)
  end

  def add_current_user_info_to_xml(print_xml)
    doc = Nokogiri::XML.parse print_xml
    current_user_node = Nokogiri::XML::Node.new("current-user-info",doc)
    current_user_node << " <user-name>#{current_user&.name}</user-name> <user-mobile>#{current_user&.mobile_number}</user-mobile> <user-email>#{current_user&.email}</user-email> "
    doc.root << current_user_node
    print_xml = doc.to_xml
  end

  def check_for_valid_secondary_lr(doc)
    !doc.is_a?(Lr) || doc.requestable.present?
  end

  def log_statistics
    t0 = Time.current
    yield
    mem = `ps -o rss= -p #{Process.pid}`.to_i / 1024
    logger.info("Time_Memory_Stat|#{Process.pid}|#{controller_path}:#{action_name}|#{(Time.current - t0).to_i}| #{mem}")
  end

  # def is_worker_active?(worker_name)
  #   worker = SidekiqWorker.where(worker_name: worker_name&.to_s).last
  #   worker.present? && worker.is_active
  # end
end
