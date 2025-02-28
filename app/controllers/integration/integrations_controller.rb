require 'open-uri'

class Integration::IntegrationsController < ApplicationController
  require "yaml"

  before_action :cors_preflight_check
  after_filter :cors_set_access_control_headers
  around_action :handle_exceptions
  around_action :map_request_response
  around_action :log_api_meta_data,  if: -> { !ApiMetadata.api_tracking_mode_is_none? } 
  #ssl_required :cors_preflight_check
  skip_before_action :verify_authenticity_token
  before_action :log_request

  INTEGRATION_MAX_RECORDS = 100

  USER_INCLUDE_LIST     = [:id, :name, :designation, :mobile_number, :email]
  COMPANY_INCLUDE_LIST  = [:id, :name, :website, :code ,:payment_terms, :company_type]
  FACILITY_INCLUDE_LIST = [:id, :name, :code, :address_line1, :address_line2, :address_line3, :city, :district, :pin, :state, :is_ship_from_address, :is_ship_to_address, :phone_number, :fax_number, :gst_no, :tin, :facility_ref1, :facility_ref2, :facility_ref3,:is_invoice_facility,:payment_terms, :is_sez]

  OPS_SYNTAX = {
             "from" => {"op"=>">"},
             "to"   => {"op"=>"<="},
             "ge"   => {"op"=>">="},
             "le"   => {"op"=>"<="},
             "gt"   => {"op"=>">" },
             "lt"   => {"op"=>"<" },
             "not"  => {"op"=>"!="},
             "list"   => {"op"=>"IN", "format"=>proc{|x| x.split(",").map(&:strip)}, "validate" => :is_string_column},
             "contains"   => {"op"=>"LIKE", "format"=>proc{|x| "%#{x}%"}, "validate" => :is_string_column},
             "startswith" => {"op"=>"LIKE", "format"=>proc{|x| "#{x}%" }, "validate" => :is_string_column},
             "endswith"   => {"op"=>"LIKE", "format"=>proc{|x| "%#{x}" }, "validate" => :is_string_column},
             }

  def cors_set_access_control_headers
    headers['Access-Control-Allow-Origin'] = '*'
    headers['Access-Control-Allow-Methods'] = 'POST, GET, OPTIONS'
    headers['Access-Control-Allow-Headers'] = '*'
    headers['Access-Control-Request-Method'] = '*'
    headers['Access-Control-Max-Age'] = "1728000"
  end

  def cors_preflight_check
    if request.method == 'OPTIONS'
      headers['Access-Control-Allow-Origin'] = '*'
      headers['Access-Control-Allow-Methods'] = 'POST, GET, OPTIONS'
      headers['Access-Control-Allow-Headers'] = 'Origin, X-Requested-With, Content-Type, Accept, Authorization, X-ShipX-API-Key'
      headers['Access-Control-Max-Age'] = '1728000'
      headers['Access-Control-Request-Method'] = '*'
      render :text => '', :content_type => 'text/plain'
    end
  end

  def get_driver_and_consignment_details(mo, lr_id, lr_number=nil)
    mobile_number = TranstechHelper.normalize_phone(mo)
    raise APIError.new(message: "Invalid driver mobile number", status: APIError::RecordInvalid, code: "API000121") if mobile_number.blank?
    driver = Driver.get_driver(mobile_number)
    consignment = get_consignment_wrt_driver_info(driver, lr_id, lr_number)
    return consignment
  end

  def get_consignment_wrt_driver_info(driver, lr_id, lr_number=nil)
    raise APIError.new(message: "Driver with the input mobile number not found", status: APIError::RecordInvalid, code: "API00071") if driver.blank?
    consignment = lr_id.to_i.zero? ? nil : Lr.find(lr_id)
    consignment = Lr.find_by_number(lr_number) if consignment.blank? && lr_number.present?
    return nil if consignment.blank?
    c = consignment.last_active_manifest_challan
    c = consignment.secondary_transport_order if c.blank? && consignment.secondary_transport_order.is_a?(Challan)
    c = consignment if c.blank? && consignment.challan.present? && consignment.challan.requestable.present? && (consignment.challan.requestable.is_a? Quote)
    consignment = c.present? && (c.driver1.try(:mobile_number) == driver.try(:mobile_number) || c.driver2.try(:mobile_number) == driver.try(:mobile_number)) ? consignment : nil
    consignment
  end

  def api_authorize_filter(privilege_symbols, skip_check=false)
    logger.info("### ACL_exercise: Checking if current_user_has_privilege to #{privilege_symbols.to_s} ; skip_check: #{skip_check.to_s}")
    # Comment following line after acl exercise is compelted. @nkj
    logger.info("### ACL_exercise: Checking if user has privilege; user_id: #{current_user.try(:login).presence || current_user.try(:id)} | privilege_group: #{current_user.try(:privilege_group).try(:name)} | company: #{current_user.try(:company).try(:name)} | controller: #{controller_name} | action: #{action_name} | url: #{request.original_fullpath} | privileges: #{privilege_symbols.to_s} | request_type: integration")
    return if skip_check || current_user&.is_tt?
    unless has_one_of_privileges?(privilege_symbols)
      logger.error("### ACL_exercise: Current user doesn't have access" )
      permission_deny_on_privilege_issue = [true,false].include?(Rails.application.config.permission_deny_on_api_privilege_issue) ? Rails.application.config.permission_deny_on_api_privilege_issue : false
      if permission_deny_on_privilege_issue
        raise APIError.new(message: "Permission Denied", status: APIError::Forbidden)
      else
        logger.info("### ACL_exercise: Ignoring privilege not available; user_id: #{current_user.try(:login).presence || current_user.try(:id)} | privilege_group: #{current_user.try(:privilege_group).try(:name)} | company: #{current_user.try(:company).try(:name)} | controller: #{controller_name} | action: #{action_name} | url: #{request.original_fullpath} | privileges: #{privilege_symbols.to_s} | request_type: integration");
        #Let user continue with logging only
      end
    end
  end

  protected

  def log_request
    logger.info("### ACL_exercise: Controller accessed | user_id: #{current_user.try(:login).presence || current_user.try(:id)} | privilege_group: #{current_user.try(:privilege_group).try(:name)} | company: #{current_user.try(:company).try(:name)} | controller: #{controller_name} | action: #{action_name} | url: #{request.original_fullpath} | privileges: na | request_type: integration");
    logger.info("##### ACL_exercise: Checking audit tag present in payload #{params[:m_tag]}") if params[:m_tag].present?
  end

  def authenticate_api_user
    handle_exceptions {
      self.current_user = nil
      user = User.authenticate_by_api_key(request.headers["X-ShipX-API-Key"])
      raise APIError.new(message: "Authentication failed", status: APIError::RecordInvalid, code: "AUTH0002") unless user
      self.current_user = user
      set_stamper
    }
  end

  def preload_api_user
    #Just try to get user without
    user = User.authenticate_by_api_key(request.headers["X-ShipX-API-Key"])
    self.current_user = user if user.present?
  end

  def authenticate_api_tt_user
    authenticate_api_user
    raise APIError.new(message: "Access Denied", status:APIError::RecordInvalid, code:"AUTH0002") if current_user.present? && !current_user.is_tt?
  end

  def map_request_response
    preload_api_user unless current_user.present?

    # @original_params = params.to_json
    # here the file not convert to the json (error: Encoding::UndefinedConversionError) so for we added the below solution
    if params[:file].present?
      # getting undefined original_filename & content_type so for resolve this issue added below code
      params_with_file_info = if params[:file].class == String
                                open(params[:file]) do |file|
                                  # Extract the file's metadata from the open file
                                    params.to_h.merge(
                                      "file" => {
                                        "original_filename" => File.basename(params[:file]),
                                        "content_type"        => file.content_type,
                                        "size"                => file.size
                                      }
                                    )
                                end
                              else
                                params.to_h.merge(
                                  "file" => {
                                    "original_filename" => params[:file].original_filename,
                                    "content_type"        => params[:file].content_type,
                                    "size"                => params[:file].size
                                  }
                                )
                              end

      @original_params = params_with_file_info.to_json
    else
      @original_params = params.to_json
    end
    Rails.logger.info "----------map_request_response----#{@original_params.inspect}"

    map_request

    yield

    map_response("response", @original_params)
  end

  def log_api_meta_data
    api_metadata = ApiMetadata.new()
    api_metadata.user_agent =    request.headers["HTTP_USER_AGENT"]
    api_metadata.user_id = current_user&.id
    if request.headers["HTTP_X_SHIPX_API_KEY"].present?
     api_metadata.login_type =    "api_key"
    else
     api_metadata.login_type =    "session"
    end
    api_metadata.shipx_customer_id = current_company.shipx_customer_id if current_company.respond_to?(:shipx_customer_id)
    api_metadata.api_input = params.to_json if ApiMetadata.api_tracking_mode_is_full? &&  params[:action] != "login"
    api_metadata.guid = request.uuid
    api_metadata.request_tag = params[:mtag] if params.present? && params[:mtag].present?
    api_metadata.client_ip = request.ip
    api_metadata.format = params[:format] || request.content_type
    api_metadata.controller = params[:controller]
    api_metadata.action = params[:action]
    api_metadata.uri = request.url
    api_metadata.save
    @api_metadata = api_metadata
    yield
    api_metadata.update_attributes(response_http_code: status )
  end


  def mapping_extension_point
    mapping_tag = params[:m_tag].presence || ""
    format = params[:format].presence || request.format&.ref.to_s
    mapping_tag.present? ? "#{controller_name}_#{action_name}_#{format}_#{mapping_tag}" : "#{controller_name}_#{action_name}_#{format}"
  end

  def mapping_participants
    [{role: :company, company_id: current_company_id}]
  end

  def map_request
    params_obj = {params: params, original_params: params.dup.freeze}
    map("request", params_obj)
  end

  def map_response(response_type="response", original_params)
    original_params = JSON.parse(original_params).try(:to_h)
    response_obj = {response_body: response.body, original_response_body: response.body.dup.freeze, original_params: original_params}
    map(response_type, response_obj)
    response.body = response_obj[:response_body]
  end

  def map(map_type, obj)
    ExtensionManager.call_extension("#{map_type}_#{mapping_extension_point}".to_sym, mapping_participants, obj )
  end

  def handle_exceptions
    yield

    rescue => e
      wrapper = APIExceptionWrapper.new(e)
      status = reprocessable? ? 202 : wrapper.status
      root =  reprocessable? ? "saved_for_reprocess" : "exception"
      respond_to do |format|
        cors_set_access_control_headers
        format.xml  { render xml: wrapper.xml(root),   status: status }
        format.json { render json: wrapper.json(root), status: status }
      end
      map_response("error", @original_params)
      ReprocessableApiRequest.save_for_reprocess(request, @original_params, response, current_user&.id, current_company_id, self.class.name, action_name) if reprocessable?
      code = wrapper.exception.code if wrapper.exception.respond_to?(:code)
      msg = wrapper.exception.message  if wrapper.exception.respond_to?(:message)
      @api_metadata.update_attributes(response_http_code: status, api_error_code: code, api_error_message: msg) if @api_metadata.present?
  end

  def reprocessable?
    return false if params[:reprocess].present? # This is only added by reprocessor
    return true if  params[:reprocessable].present? && params[:reprocessable].to_s == "true"
  end

  def add_criteria_filter(model, crit, query)
    return query if crit.blank?
    crit.keys.each do |c|
      cvalue = crit[c]
      #added cvalue != false to take care of boolean. Should have worked with cvalue.nil? also. But this seems to be less risky now.
      next if cvalue.blank? and cvalue != false

      cname = c.gsub("-", "_")

      if model.column_names.include?(cname)
        query = cvalue.is_a?(Array) ? add_to_condition(model, cname, cvalue, "IN", query) : add_to_condition(model, cname, cvalue, "=", query)
      else
        prefix, cname = cname.split("_")[0], cname.split(%r/^[^_]*_/)[1]

        next if prefix.blank? || cname.blank? || (! model.column_names.include?(cname))

        if OPS_SYNTAX[prefix].present? &&
              (OPS_SYNTAX[prefix]["validate"].blank? || send(OPS_SYNTAX[prefix]["validate"], model, cname))
          cvalue =  OPS_SYNTAX[prefix]["format"].call(cvalue) if OPS_SYNTAX[prefix]["format"].present?
          query = add_to_condition(model, cname, cvalue, OPS_SYNTAX[prefix]["op"], query)
        end
      end
    end
    query
  end

  def add_permission_filter(model, company_id,  permission, query)
    inner_query = EntityPermission.select('1').
                                   where(:permissioned_entity_type => model.base_class.name).
                                   where("permissioned_entity_id = #{model.table_name}.id").
                                   where(:company_id => company_id).
                                   where('permission_bits & ? = ?', permission, permission)
    query.where(inner_query.exists)
    #model.base_class.name  will return inherited(?) class name (e.g.: Response for QuoteServiceProviderResponse)
  end

  def add_to_condition (model, cname, cvalue, operator, query)
    if model.column_names.include?(cname)
      act_value = convert_value(cvalue, data_type(model, cname))
      q = act_value.is_a?(Array) && operator == 'IN' ? '(?)' : '?'
      query = query.where("#{cname} #{operator} #{q}", act_value)
    end
    query
  end

  def data_type (model, cname)
    model.columns_hash[cname].type
  end

  def convert_value(data_string, dtype)
    case dtype
    when :boolean
      if data_string.is_a?(String)
        (data_string == "true") ? true : false #database has 0 or 1
      else
        data_string # In Json request, boolean may come as boolean instead of boolean string
      end
    when :date, :datetime, :time
      Time.zone.parse(data_string) #input time should be in app server time zone IST
    else
      data_string
    end
  end

  def is_string_column(model, cname)
    [:string, :text].include?(data_type(model, cname))
  end

  def sanitize_multi_child_nodes(input)
    return input unless input.present? and input.kind_of?(Hash)
    input.keys.each{|k| input.delete(k) if input[k].nil?}

    input.keys.select{|k| k.include?("_attributes") && input[k].kind_of?(Hash)}.each do |key|
      value_hash = input[key]
      value_hash.keys.each{|k| value_hash.delete(k) if value_hash[k].nil?}
      unsanitized = value_hash.values.first
      next unless unsanitized.kind_of?(Array)
      input[key] = unsanitized.inject([{},0]) {|temp, element| temp.first[temp[1].to_s] = sanitize_multi_child_nodes(element); temp[1] += 1; temp}.first
    end
    input
  end

  def render_response(_xml)
    respond_to do |format|
      format.xml  { render xml: apply_template(_xml) }
      format.json { render json: TranstechHelper.convert_xml_to_json(apply_template(_xml)) }
    end
  end

  def apply_template(in_xml)
    template = TemplateHelper.template(CustomTemplate::API, template_name, [current_company_id]) if template_name.present?
    (template.present? && in_xml.present?) ? ShipX::Xslt.new(template).apply_to(in_xml) : in_xml
  end

  def template_name
    params[:xslt].presence
  end
end
