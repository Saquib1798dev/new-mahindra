class CygnetEwayBillIntegration
  ACTION_STATUS_CALLBACK         = 'status_callback'
  ACTION_VALIDATION              = 'validation'
  ACTION_AUTHENTICATION          = 'authentication'
  ACTION_PART_A                  = 'part_a'
  ACTION_PART_B                  = 'part_b'
  ACTION_EXTEND_VALIDITY         = 'extend_validity'
  ACTION_SYNC                    = 'sync'
  ACTION_UPDATE_LOCATION         = 'update_location'
  ACTION_CONSOLIDATE_PREPARE     = 'consolidate_prepare'
  ACTION_CONSOLIDATE_GENERATE    = 'consolidate_generate'
  ACTION_UPDATE_TRANSPORTER      = 'update_transporter'

  API_VERSION_1                  = 'v0.1'
  API_VERSION_2                  = 'v0.2'

  ENUM_SUPPLY_TYPE_SALE          = "S"
  ENUM_SUPPLY_TYPE_PURCHASE      = "P"

  ENUM_TRANSMODE_ROAD            = "Road"
  ENUM_TRANSMODE_RAIL            = "Rail"
  ENUM_TRANSMODE_AIR             = "Air"
  ENUM_TRANSMODE_SHIP            = "Ship"
  ENUM_TRANSMODE_IN_TRANSIT      = "InTransit"

  ENUM_REASON_FIRST_TIME         = "FirstTime"
  ENUM_REASON_BREAKDOWN          = "DueToBreakdown"
  ENUM_REASON_TRANSHIPMENT       = "DueToTranshipment"
  ENUM_REASON_OTHERS             = "Others"
  ENUM_REASON_DELIVERYDELAY      = "Delivery delay"

  ENUM_TRANSIT_TYPE_ROAD         = "R"
  ENUM_TRANSIT_TYPE_WAREHOUSE    = "W"
  ENUM_TRANSIT_TYPE_OTHERS       = "O"

  ENUM_CONSIGNMENT_STATUS_IN_TRANSIT  = "N"
  ENUM_CONSIGNMENT_STATUS_IN_MOVEMENT = "M"

  ENUM_VEHICLE_TYPE_REGULAR      = "R"
  ENUM_VEHICLE_TYPE_OVERWT_CARGO = "O"

  ENUM_GENERATED_AGAINST_ME_SOURCE_TYPE           = "GeneratedAgainstMe"
  ENUM_GENERATED_BY_ME_SOURCE_TYPE                = "GeneratedByMe"
  ENUM_ASSIGNED_FOR_TRANSPORTATION_SOURCE_TYPE    = "AssignedForTransportation"
  ENUM_DOWNLOAD_TYPE_AGAINST_ME_BY_DATE           = "EwayBillAgainstMeByDate"
  ENUM_DOWNLOAD_TYPE_BY_ME_BY_DATE                = "EwayBillByMeByDate"
  ENUM_DOWNLOAD_TYPE_EWB_FOR_TRANSPORTER_BY_DATE  = "EwayBillForTransporterByDate"
  ENUM_DOWNLOAD_TYPE_EWB_BY_ME_BY_EWB_NUMBER      = "EwayBillByMeByEwbNumber"

  ENUM_DOC_TYPE_CHALLAN          = "CHL"
  ENUM_DOC_TYPE_INVOICE          = "INV"

  ERR_RECORD_NOT_FOUND           = "VAL0114"
  ERR_INV_EWB_FORMAT             = "VAL0018"
  ERR_EWB_EXPIRED                = "VAL0287"
  ERR_INVALID_LOCATION           = "VAL0008"
  ERR_CONVERTING_VALUE           = "VAL0155"
  ERR_SERVER_NOT_RESPONDING      = "VALD0068"
  ERR_INVALID_AUTH_TOKEN         = "AUTH0013"
  ERR_INCORRECT_CREDENTIALS      = "AUTH0003"
  ERR_MISMATCH_AUTH_KEY          = "AUTH0002"

  AUTH_ERRORS                    = [ERR_INCORRECT_CREDENTIALS, ERR_INVALID_AUTH_TOKEN, ERR_MISMATCH_AUTH_KEY]



  STATUS_YET_NOT_STARTED         = "YNS"
  STATUS_INPROGRESS              = "IP"
  INCOMPLETE_STATUS              = [STATUS_INPROGRESS, STATUS_YET_NOT_STARTED]

  class << self
    def cyg_params
      return @cyg_params if @cyg_params
      begin
        _params = YAML.load_file('app/custom_extensions/cygnet_location_attributes.yml')
      rescue
        puts("########## Unable to load CYGNET location attributes")
        _params = Hash.new
      end
      @cyg_params = _params
      @cyg_params
    end

    def eway_params
      @eway_params ||= defined?(EWAY_BILL_GSP_INTEGRATION_PARAMS) && EWAY_BILL_GSP_INTEGRATION_PARAMS.try(:[], :cygnet)
    end

    def eway_params_for(company_id)
      company_id.present? && eway_params[company_id.to_s.to_sym] || eway_params
    end

    def location_params(state_name)
      @cyg_attrs ||= cyg_params.present? ? cyg_params[:location_names] : nil
      raise ShipxException.new("CYGNET: Location attributes not specified - YAML file missing", self) unless @cyg_attrs.present?
      @cyg_attrs[state_name.upcase.to_sym]
    end

    def can_location_changed_for?(company_id)
      eway_params_for(company_id).keys.map{|k| k.to_s.downcase}.include?(ACTION_UPDATE_LOCATION)
    end

    def should_match_gstn_from_custom_file?(company_id)
      return eway_params_for(company_id)[:fetch_gstin_from_file]
    end

    def does_gstn_match_from_configured_file?(gst_no, company_id)
      if eway_params_for(company_id)[:match_gstn_from_custom_file]
        @cyg_attrs ||= cyg_params.present? ? cyg_params[:location_names] : nil
        raise ShipxException.new("CYGNET: Location attributes not specified - YAML file missing", self) unless @cyg_attrs.present?
        @cyg_attrs.detect{|k,v| v.flatten.include?(gst_no)}.present?
      else
        false
      end
    end

    def validate_ewb_location(eway_api, company_id, transporter_gstno)
      if eway_params_for(company_id)[:match_gstn_from_custom_file]
        location_params(eway_api.lr&.origin_state&.presence || "DEFAULT")[:gstin] != transporter_gstno
      end
    end

    def asynchronous_response?(api_process_type)
      return false unless eway_params[:asynchronous_response]
      eway_params[:asynchronous_response][api_process_type.to_s.to_sym].present?
    end

    def domain_url(company_id)
      domain_url = eway_params_for(company_id)[:domain_url]
      raise ShipxException.new("CYGNET: No Domain URL specified", self) unless domain_url.present?
      domain_url
    end

    def get_url_for(action, company_id, reference_id=nil)
      action_url = eway_params_for(company_id)[action.to_sym]
      raise ShipxException.new("CYGNET: URL for #{action.to_s} not configured", self) unless action_url.present?
      raise ShipxException.new("CYGNET: ReferenceID cannot be blank for status callback", self) if action == ACTION_STATUS_CALLBACK && reference_id.blank?
      return if action_url.blank? || (action == ACTION_STATUS_CALLBACK && reference_id.blank?)

      version = (action == ACTION_SYNC) ? API_VERSION_2 : API_VERSION_1
      ( action == ACTION_STATUS_CALLBACK ) ? domain_url(company_id) + version + action_url + reference_id : domain_url(company_id) + version + action_url
    end

    def read_authorized_attribute(attr, company_id)
      eway_params_for(company_id)[attr.to_s.to_sym]
    end

    def skip_ssl_validation(company_id)
      eway_params_for(company_id)[:skip_ssl_validation].nil? ? true : eway_params_for(company_id)[:skip_ssl_validation].present?
    end

    def access_token_file_path(company_id)
      access_token_file_path = eway_params_for(company_id).try(:[], :access_token_file_path)
      raise ShipxException.new("CYGNET: Access token file path not configured", self) unless access_token_file_path.present?
      access_token_file_path
    end

    def access_token(company_id)
      access_token = YAML.load_file(access_token_file_path(company_id)).try(:[], :access_token).presence ||
                       ActiveRecord::Base.cache_read('cygnet_eway_access_token', company_id)
      access_token = fetch_access_token(company_id) if access_token.blank? &&
                                                         YAML.load_file(access_token_file_path(company_id)).try(:[], :can_update_access_token) &&
                                                         Semaphorizer.semaphore_for!("cygnet_can_update_access_token", "true")
      access_token

    end

    def gstn_for(company_id)
      eway_params_for(company_id)[:location_gstn]
    end

    def location_name(company_id)
      eway_params_for(company_id)[:location_name]
    end

    def authentication_hash(company_id)
      {
        forceRefresh: false,
        username: read_authorized_attribute("username", company_id),
        password: read_authorized_attribute("password", company_id)
      }
    end

    def header_with_client_id_secret_pair(company_id)
      {
        "client-id"     => read_authorized_attribute("client_id", company_id),
        "client-secret" => read_authorized_attribute("secret_key", company_id)
      }
    end

    def fetch_access_token(company_id)
      return unless YAML.load_file(access_token_file_path(company_id)).try(:[], :can_update_access_token)
      # update_access_token_in_file("", false, company_id)

      auth_response = HttpSender.new(get_url_for(ACTION_AUTHENTICATION, company_id), skip_ssl_validation(company_id)).post_json(authentication_hash(company_id).to_json, header_with_client_id_secret_pair(company_id))
      Rails.logger.info("CYGNET API CALL: Executed AUTH call")


      if [200, 204].include?(auth_response.code.to_i)
        response_body            = JSON.parse(auth_response.body)
        _access_token            = response_body["token"]
        _expiry_time_in_minutes  = response_body["expiryTimeInMinutes"]
        token_expiry_in_seconds  = _expiry_time_in_minutes*60
        if Semaphorizer.semaphore_for!("cygnet_can_update_access_token", _access_token)
          Rails.logger.info("CYGNET AUTH NEW TOKEN: #{_access_token} expiry: #{_expiry_time_in_minutes} minutes, CompanyId: #{company_id}") if _access_token.present?
          update_access_token_in_file(_access_token, true, company_id)
          ActiveRecord::Base.cache_write(token_expiry_in_seconds, 'cygnet_eway_access_token', company_id, _access_token)
        end
        _access_token
      else
        Rails.logger.info("CYGNET AUTH TOKEN: Error - #{auth_response}")
        raise_error(auth_response)
      end
    end

    def update_access_token_in_file(_token, _can_update_flag, company_id)
      begin
        _rec                           = YAML.load_file(access_token_file_path(company_id))
        _rec[:access_token]            = _token.to_s
        _rec[:can_update_access_token] = _can_update_flag unless _can_update_flag.nil?
        Rails.logger.info("CYGNET AUTH: Written {#{_token}} to acces_token_storage_file with update_flag as {#{_can_update_flag}}")
        File.open(access_token_file_path(company_id), 'w') {|f| f.write _rec.to_yaml }
      rescue
        puts("########## Unable to update CYGNET access_token")
        Rails.logger.info("########## Unable to update CYGNET access_token")
      end
    end

    def raise_error(response)
      if response.code.to_i == 404
        err = "404:URL Not Found"
      else
        err = JSON.parse(response.body)["errors"].map{|e| "#{e['code']}:#{e['message']}"}.join(",")
      end
      raise ShipxException.new("Cygnet : #{err.presence || JSON.parse(response.body)}", self)
    end
  end

  def validate(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    GetResponse.new(eway_api_rec).sync_ewb
    if SidekiqWorker.is_worker_active?(ValidateAfterSyncWorker)
      Rails.logger.info("CygnetEwayBillIntegration---validate---ValidateAfterSyncWorker---")
      ValidateAfterSyncWorker.perform_in(2.minutes, eway_api_rec.eway_impl_klass, eway_api_rec&.id)
    else
      Rails.logger.info("CygnetEwayBillIntegration---validate---DelayedJob---")
      eway_api_rec.eway_impl_klass.new.send_later_at(2.minute.since, :validate_after_sync, eway_api_rec&.id)
    end
    nil
  end

  def validate_after_sync(eway_api_rec_id)
    eway_api_rec = EwayApi.find_by_id(eway_api_rec_id)
    return unless eway_api_rec.present?
    _response    = GetResponse.new(eway_api_rec).send_request
    eway_api_rec.update_eway_response(_response)
  end

  def register_part_b(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    GetResponse.new(eway_api_rec).send_request
  end

  def extend_validity(eway_api_rec)
    ci = eway_api_rec.lr.consignment_invoice.
           where(eway_bill_number: eway_api_rec.eway_bill_number, invoice_number: eway_api_rec.invoice_number).last
    return nil if ci.nil? || ci.closed_for_eway_bill_processing?
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    GetResponse.new(eway_api_rec).send_request
  end

  def update_location(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    GetResponse.new(eway_api_rec).send_request
  end

  def get_synchronous_response(eway_api_rec, response_obj)
    ci = eway_api_rec.lr.consignment_invoice.
           where(eway_bill_number: eway_api_rec.eway_bill_number, invoice_number: eway_api_rec.invoice_number).last
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process? || ci.closed_for_eway_bill_processing?
    _refId      = response_obj.response["referenceId"]
    GetSynchronousResponse.new.send_request(eway_api_rec, _refId)
  end

  def update_transporter(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    if eway_api_rec.api_process_type == EwayApi::API_TYPE_UPDATE_TRANSPORTER
      ewb_owner = eway_api_rec.eway_requestable.latest_proc_challan&.service_provider
      eway_api_rec.eway_requestable.consignment_invoice.
        where(invoice_number: eway_api_rec.invoice_number, eway_bill_number: eway_api_rec.eway_bill_number).
        map{|_ci| _ci.update_attributes!(ewb_owner_name: ewb_owner&.name, ewb_owner_id: ewb_owner&.id) }
    end
    GetResponse.new(eway_api_rec).send_request
  end
end

class CygnetEwayBillIntegration::GetResponse
  def initialize(eway_api)
    @eway_api = eway_api
  end

  def send_request
    action = case @eway_api.api_process_type
             when EwayApi::API_TYPE_VALIDATE           then CygnetEwayBillIntegration::ACTION_VALIDATION
             when EwayApi::API_TYPE_PART_A             then CygnetEwayBillIntegration::ACTION_PART_A
             when EwayApi::API_TYPE_PART_B             then CygnetEwayBillIntegration::ACTION_PART_B
             when EwayApi::API_TYPE_EXTEND_VALIDITY    then CygnetEwayBillIntegration::ACTION_EXTEND_VALIDITY
             when EwayApi::API_TYPE_UPDATE_LOCATION    then CygnetEwayBillIntegration::ACTION_UPDATE_LOCATION
             when EwayApi::API_TYPE_UPDATE_TRANSPORTER then CygnetEwayBillIntegration::ACTION_UPDATE_TRANSPORTER
             end

    _company_id  = @eway_api.lr.try(:shipx_customer).try(:id)
    uri          = CygnetEwayBillIntegration::get_url_for(action, _company_id)
    json         = CygnetMasterCode.new(@eway_api).generate_json_for(action)

    Rails.logger.info("CYGNET #{action} JSON for EwayApi:::#{@eway_api.id} --- \n #{json}")
    response     = HttpHandler.new.send_request(uri, json, _company_id, request_type="post")
    Rails.logger.info("CYGNET #{action} Response for EwayApi:::#{@eway_api.id} --- \n #{response}")

    response     = response.kind_of?(Array) && response.size == 1 ? response.last : response
    is_async     = CygnetEwayBillIntegration.asynchronous_response?(@eway_api.api_process_type)
    ResponseHandler.new(@eway_api).handle_response(response.with_indifferent_access, is_async)
  end

  def sync_ewb
    company_id = @eway_api.lr.try(:shipx_customer).try(:id)
    uri        = CygnetEwayBillIntegration::get_url_for(CygnetEwayBillIntegration::ACTION_SYNC, company_id)
    json       = CygnetMasterCode.new(@eway_api).generate_json_for(CygnetEwayBillIntegration::ACTION_SYNC)

    Rails.logger.info("CYGNET ::: EWB #{@eway_api.eway_bill_number} sync JSON : #{json}")
    response   = HttpHandler.new.send_request(uri, json, company_id, request_type="post")
    Rails.logger.info("CYGNET ::: EWB #{@eway_api.eway_bill_number} synced @ #{Time.now} - EwayApiId: #{@eway_api.id},\n Response: #{response}")
  end
end

class ResponseHandler
  def initialize(eway_api)
    @eway_api = eway_api
  end

  def handle_response(response, is_async=false)
    errors = response[:errors].presence || response["dataReport"].try(:first).try(:[], :errors).presence || []
    err_codes = errors.map{|e| "#{e[:code]}"}.presence

    raise ShipxException.new("CYGNET: #{errors}", self) if err_codes.present? && CygnetEwayBillIntegration::AUTH_ERRORS.detect{|ae| err_codes.include?(ae) }.present?
    if is_async && err_codes.nil?
      OpenStruct.new(response: response)
    else
      if err_codes.present?
        err_msg = errors.present? ? errors.map{|e| "Errored #{e[:code]}:#{e[:message]}" }.join(",") : "CYGNET:UNKNOWN ERROR- Please contact Developer"
        raise ShipxException.new("Cygnet : #{err_msg}", self) if err_codes.include?(CygnetEwayBillIntegration::ERR_SERVER_NOT_RESPONDING)
        build_structured_response(response, err_msg)
      elsif response[:status].present? && CygnetEwayBillIntegration::INCOMPLETE_STATUS.include?(response[:status])
        if SidekiqWorker.is_worker_active?(GetSynchronousResponseWorker)
          Rails.logger.info("CygnetEwayBillIntegration::ResponseHandler---handle_response---GetSynchronousResponseWorker---")
          payload = serialize_for_sidekiq(res_obj) 
          GetSynchronousResponseWorker.perform_in(2.minutes, @eway_api.id, payload)
        else
          Rails.logger.info("CygnetEwayBillIntegration::ResponseHandler---handle_response---DelayedJob---")
          @eway_api.send_later_at(2.minute.since, :get_synchronous_response, OpenStruct.new(response: response))
        end
        return nil
      else
        if @eway_api.api_process_type == EwayApi::API_TYPE_UPDATE_TRANSPORTER
          @eway_api.update_attributes!(api_state: EwayApi::STATE_PROCESSED, response:  response)
          return nil 
        else
          data = case @eway_api.api_process_type
                 when EwayApi::API_TYPE_PART_B             then response["dataReport"][0]
                 when EwayApi::API_TYPE_EXTEND_VALIDITY    then response["dataReport"][0]
                 when EwayApi::API_TYPE_UPDATE_LOCATION    then response["dataReport"][0]
                 else response.with_indifferent_access["result"][0]
                 end
        end

        filter_data_json = {"locationGstin" => data[:locationGstin], "locationName" => data[:locationName], "documentDate" => data[:documentDate], "documentNumber" => data[:documentNumber], "billFromGstin" => data[:billFromGstin], "supplyType" => data[:supplyType]}

        if @eway_api.api_process_type == EwayApi::API_TYPE_VALIDATE && data[:validUpto].present? && expired?(data[:validUpto])
          build_structured_response(response, "EWB is expired. Please use a valid one", false, data[:validUpto])
        else
          build_structured_response(response, nil, true, data[:validUpto], data[:distance], data[:documentNumber], filter_data_json, data[:transporterName], data[:transporterId])
        end
      end
    end
  end

  def serialize_for_sidekiq(obj)
    case obj
    when OpenStruct                     then serialize_for_sidekiq(obj.to_h)
    when Hash                           then obj.transform_values { |v| serialize_for_sidekiq(v) }
    when Array                          then obj.map { |v| serialize_for_sidekiq(v) }
    when Time, Date, DateTime           then obj.iso8601
    when String, Numeric, TrueClass, FalseClass, NilClass
      obj
    else
      obj.respond_to?(:as_json) ? obj.as_json : obj.to_s
    end
  end

  def expired?(date)
    return false unless date.present?
    Time.zone.parse(date.to_s) < Time.zone.parse(Time.now.to_s)
  end

  def build_structured_response(response, err_msg=nil, is_success=false, expiry_date=nil, distance=nil, inv_number=nil, filter_data_json={}, transporter_name=nil, transporter_id=nil)
    _state = CygnetEwayBillIntegration.cyg_params[:location_names].select{|k,v| v[:gstin] == filter_data_json["locationGstin"]}.keys.first.to_s
    OpenStruct.new(eway_api_id:         @eway_api.id,
                   expiry_date:         expiry_date.presence || @eway_api.send(:consignment_invoices).last.try(:eway_bill_expiry_date),
                   actual_distance:     distance,
                   transporter_name:    transporter_name,
                   transporter_gstno:   transporter_id,
                   response:            response,
                   invoice_number:      inv_number,
                   err_msg:             err_msg,
                   is_success:          is_success,
                   filter_data_json:    filter_data_json.to_json,
                   last_known_location: @eway_api.is_update_location? ? @eway_api.last_known_location : _state)
  end
end

class CygnetEwayBillIntegration::GetSynchronousResponse
  def send_request(eway_api_rec, refId)
    Rails.logger.info("CYGNET Callback for #{eway_api_rec.id} #{refId}")
    company_id = eway_api_rec.eway_req_company.try(:id)
    uri = CygnetEwayBillIntegration.get_url_for(CygnetEwayBillIntegration::ACTION_STATUS_CALLBACK, company_id, refId )
    response = HttpHandler.new.send_request(uri, json={}, company_id, request_type="get")
    ResponseHandler.new(eway_api_rec).handle_response(response.with_indifferent_access)
  end
end

class HttpHandler
  def send_request(uri, json, company_id, req_type)
    retry_count = 0
    loop do
      retry_count += 1
      headers = {"auth-token" => "#{CygnetEwayBillIntegration.access_token(company_id)}"}
      Rails.logger.info("uri : #{uri} json: #{json}, company_id: #{company_id}, req_type: #{req_type}, headers: #{headers} ")
      response = case
                 when req_type=="get" && json.present? then HttpSender.new(uri).get(json.to_json, headers)
                 when req_type=="get"                  then HttpSender.new(uri).get(headers)
                 when req_type=="put" && json.present? then HttpSender.new(uri).put_json(json.to_json, headers)
                 when req_type=="post"&& json.present? then HttpSender.new(uri).post_json(json.to_json, headers)
                 end
     # Rails.logger.info("lalit : #{JSON.pretty_generate(response)}")
      @json_response = JSON.parse(response.body)
      break unless invalid_credential_failure(@json_response, retry_count, company_id)
    end
    @json_response
  end

  def invalid_credential_failure(response, retry_count, company_id)
    if response.kind_of?(Array)
      errors    = response.map{|r| r.with_indifferent_access[:errors]}.flatten.map{|e| "#{e[:code]} : #{e[:message]}"}.join(",")
    else
      errors    = response.with_indifferent_access[:errors].present? ? response.with_indifferent_access[:errors].map{|e| "#{e[:code]} : #{e[:message]}"}.join(",") : nil
    end

    return if errors.present? && log_and_skip_errors?(errors)

    if errors.present? && CygnetEwayBillIntegration::AUTH_ERRORS.detect{|ae| errors.include?(ae) }.present?
      ActiveRecord::Base.cache_delete('cygnet_eway_access_token', company_id)
      if retry_count == 3
        CygnetEwayBillIntegration.update_access_token_in_file("", true, company_id)
        raise ShipxException.new("Cygnet : #{response["message"]} Multiple authentication failure", self) 
      else
        Rails.logger.info("CYGNET: Retry-count: #{retry_count}")
        true
      end
    elsif errors.present?
      raise ShipxException.new("Cygnet : #{errors}", self)
    end
  end

  def log_and_skip_errors?(errors)
    errors.include?(CygnetEwayBillIntegration::ERR_RECORD_NOT_FOUND) || errors.include?(CygnetEwayBillIntegration::ERR_INV_EWB_FORMAT) || errors.include?(CygnetEwayBillIntegration::ERR_INVALID_LOCATION) || errors.include?(CygnetEwayBillIntegration::ERR_CONVERTING_VALUE)
  end
end

class CygnetMasterCode
  def initialize(eway)
    @eway       = eway
    @company_id = eway.eway_req_company.try(:id)
  end

  def requestable
    @requestable ||= @eway.eway_requestable
  end

  def actual_requestable
    return @actual_requestable if @actual_requestable.present?
    @actual_requestable = requestable.outsourced_lr.presence if requestable.is_a?(Lr) && requestable.outsourced?
    @actual_requestable ||= requestable
    @actual_requestable
  end

  def generate_json_for(action)
    if action ==  CygnetEwayBillIntegration::ACTION_VALIDATION
      {
        "locations": [
          {
            "locationGstin": get_location_gstin,
            "locationName":  get_location_name
          }
        ],
        "size": 1,
        "financialYear":   get_financial_year,
        "ewayBillNumbers": [get_ewb_number]
      }
    elsif action == CygnetEwayBillIntegration::ACTION_UPDATE_TRANSPORTER
        {
          transporterId: get_owner_gstin,
          transporterName: get_owner_name,
          criterias: [
            {
              locationGstin:  get_location_gstin,
              locationName:   get_location_name,
              documentNumber: get_document_number,
              documentDate:   get_document_date,
              supplyType:     get_supply_type,
              billFromGstin:  get_bill_from_gstn,
              documentType:   CygnetEwayBillIntegration::ENUM_DOC_TYPE_INVOICE
            }
          ]
        }
    else
      base_details_hash = {
        locationGstin:  get_location_gstin,
        locationName:   get_location_name,
        documentNumber: get_document_number,
        documentDate:   get_document_date,
        supplyType:     get_supply_type,
        billFromGstin:  get_bill_from_gstn
      }
      if action == CygnetEwayBillIntegration::ACTION_PART_A
        {}
      elsif action == CygnetEwayBillIntegration::ACTION_UPDATE_LOCATION
        {
          transporterId:   get_new_location_details("gstin"),
          transporterName: get_new_location_details("location_name"),
          criterias:       [ base_details_hash ]
        }
      elsif action == CygnetEwayBillIntegration::ACTION_PART_B
        {
          transportMode:           get_transmode,
          vehicleNumber:           get_vehicle_number,
          fromState:               get_from_state_code,
          fromCity:                get_from_city,
          reason:                  get_reason,
          transportDocumentNumber: get_transport_document_number,
          transportDocumentDate:   get_document_date,
          remarks:                 get_remarks,
          criterias:               [ base_details_hash ]
        }
      elsif action == CygnetEwayBillIntegration::ACTION_EXTEND_VALIDITY
        {
          transportMode:           get_transmode,
          vehicleNumber:           get_vehicle_number,
          fromState:               get_state_code(get_current_state),
          fromCity:                get_current_city,
          fromPincode:             get_current_pincode,
          transitType:             get_transit_type,
          transitAddressLine1:     transit_address_line_1,
          transitAddressLine2:     transit_address_line_2,
          transitAddressLine3:     transit_address_line_3,
          consignmentStatus:       get_consignment_status,
          reason:                  CygnetEwayBillIntegration::ENUM_REASON_OTHERS,
          transportDocumentNumber: get_transport_document_number,
          transportDocumentDate:   get_document_date,
          distance:                get_remaining_distance, #old_value get_remaining_distance  actual_distance
          remarks:                 get_remarks,
          criterias:               [ base_details_hash ]
        }
      elsif action == CygnetEwayBillIntegration::ACTION_SYNC
        {
          "locations": [
            {
              "locationGstin": get_location_gstin,
              "locationName":  get_location_name
            }
          ],
          "ewayBillNumbers": [get_ewb_number],
          "downloadType":    CygnetEwayBillIntegration::ENUM_DOWNLOAD_TYPE_EWB_BY_ME_BY_EWB_NUMBER
        }
      end
    end
  end

  def get_consignment_status
    get_vehicle_number.blank? ? CygnetEwayBillIntegration::ENUM_CONSIGNMENT_STATUS_IN_TRANSIT
                                       : CygnetEwayBillIntegration::ENUM_CONSIGNMENT_STATUS_IN_MOVEMENT
  end

  def transit_address_line_1
    return "" unless get_vehicle_number.blank?
    #requestable.consignor_address_line1.presence || "_"
    last_location_details[:address_line1].presence || "_"
  end

  def transit_address_line_2
    return "" unless get_vehicle_number.blank?
    #requestable.consignor_address_line2.presence || "_"
    last_location_details[:address_line2].presence || "_"
  end

  def transit_address_line_3
    return "" unless get_vehicle_number.blank?
    #requestable.consignor_address_line3.presence || "_"
    last_location_details[:address_line3].presence || "_"
  end

  def get_new_location_details(attr)
    @loc_cyg_params ||= CygnetEwayBillIntegration::location_params(@eway.last_known_location)
    raise ShipxException.new("CYGNET: Location attributes not specified - YAML file missing", self) unless @loc_cyg_params.present?
    @loc_cyg_params[attr.to_sym]
  end

  def get_location_details
    active_mlrs = requestable.active_manifest_lrs.last
    _state      = active_mlrs.present? ? active_mlrs.sub_manifest.try(:entry_facility).try(:state) : nil
    state       = _state.presence || last_location.try(:state).presence || requestable.consignor_address.try(:state)

    CategoryCode.find_by_reference_2(state)
  end

  def get_location_attribute
    CygnetEwayBillIntegration::location_params(requestable.origin_state.presence)
  end

  def get_location_gstin
    @loc_name ||= EwayApi.get_last_known_location_for(requestable)
    if @eway.is_update_location?
      CygnetEwayBillIntegration::cyg_params[:location_names][@loc_name.to_sym].try(:[], :gstin)
    else
      cyg_params = CygnetEwayBillIntegration::location_params(@loc_name.presence || requestable.origin_state.presence || "DEFAULT")
      raise ShipxException.new("CYGNET: Location attributes not specified - YAML file missing", self) unless cyg_params.present?
      cyg_params[:gstin]
    end
  end

  def get_location_name
    @loc_name ||= EwayApi.get_last_known_location_for(requestable)
    if @eway.is_update_location?
      CygnetEwayBillIntegration::cyg_params[:location_names][@loc_name.to_sym].try(:[], :location_name)
    else
      cyg_params = CygnetEwayBillIntegration::location_params(@loc_name.presence || requestable.origin_state.presence || "DEFAULT")
      raise ShipxException.new("CYGNET: Location attributes not specified - YAML file missing", self) unless cyg_params.present?
      cyg_params[:location_name]
    end
  end

  def get_financial_year
    date = ConsignmentInvoice.where(invoice_number: @eway.invoice_number, lr_id: @eway.lr_id).last.try(:invoice_date).presence || Date.today
    _century = date.strftime("%Y")[0..1].to_i
    _year    = date.strftime("%Y")[2..3].to_i
    date.strftime("%m").to_i > 3 ? "#{_century}#{_year}#{_year+1}".to_i : "#{_century}#{_year-1}#{_year}".to_i
  end

  def get_ewb_number
    @eway.eway_bill_number
  end

  def get_transit_type
    get_transmode == CygnetEwayBillIntegration::ENUM_TRANSMODE_IN_TRANSIT ? CygnetEwayBillIntegration::ENUM_TRANSIT_TYPE_WAREHOUSE : nil
  end

  def get_transmode
    if @eway.api_process_type == EwayApi::API_TYPE_EXTEND_VALIDITY && get_vehicle_number.blank?
      CygnetEwayBillIntegration::ENUM_TRANSMODE_IN_TRANSIT
    else
      requestable_transmode = case
                              when actual_requestable.is_a?(Lr) && actual_requestable.direct_procured?
                                then actual_requestable&.service&.transportation_mode
                              when actual_requestable.is_a?(Lr) && !actual_requestable.direct_procured?
                                then actual_requestable.active_manifest&.service_option&.service&.transportation_mode
                              when actual_requestable.is_a?(Manifest)
                                then actual_requestable&.service_option&.service&.transportation_mode
                              end
      requestable_transmode.presence || CygnetEwayBillIntegration::ENUM_TRANSMODE_ROAD
    end
  end

  def filter_json_from_validate_api
    filter_json = EwayApi.where(invoice_number: @eway.invoice_number,
                                eway_bill_number: @eway.eway_bill_number,
                                api_state: EwayApi::STATE_PROCESSED,
                                api_process_type: EwayApi::API_TYPE_VALIDATE).last.try(:filter_data_json)
    return nil unless filter_json.present?
    JSON.parse(filter_json).with_indifferent_access
  end

  def get_bill_from_gstn
    if @eway.is_update_location?
      @loc_name ||= EwayApi.get_last_known_location_for(requestable)
      CygnetEwayBillIntegration::cyg_params[:location_names][@loc_name.to_sym].try(:[], :gstin)
    else
      filter_json_from_validate_api.present? ? filter_json_from_validate_api[:billFromGstin] : CygnetEwayBillIntegration::gstn_for(@company_id)
    end
  end

  def get_consignment_invoice
    @consignment_invoice ||= @eway.lr.consignment_invoice.where(invoice_number: @eway.invoice_number, eway_bill_number: @eway.eway_bill_number).last
  end

  def get_document_number
    return @doc_number if @doc_number.present?
    @doc_number = filter_json_from_validate_api[:documentNo] if filter_json_from_validate_api.present?

    if @doc_number.blank?
      @doc_number = @eway.lr.additional_ref_data["is_third_party_invoice"].to_s.downcase == 'yes' && 
        get_consignment_invoice.try(:additional_ref_data).try(:[], "dealer_invoice_no").presence ||
        @eway.invoice_number
    end

    @doc_number
  end

  def get_document_date
    filter_json_from_validate_api.present? &&
      filter_json_from_validate_api[:documentDate].presence ||
      format_datetime(get_consignment_invoice.try(:invoice_date))
  end

  def get_transport_document_number
    @eway.eway_requestable.try(:number)
  end

  def get_supply_type
    s_type = requestable.shipper_id == requestable.consignee_company_id ? CygnetEwayBillIntegration::ENUM_SUPPLY_TYPE_PURCHASE
                                                                        : CygnetEwayBillIntegration::ENUM_SUPPLY_TYPE_SALE
    filter_json_from_validate_api.present? ? filter_json_from_validate_api[:supplyType] : s_type
  end

  def get_reason
    case
    when requestable.procurement_challans.size == 1 then CygnetEwayBillIntegration::ENUM_REASON_FIRST_TIME
    when requestable.is_partial_load?               then CygnetEwayBillIntegration::ENUM_REASON_TRANSHIPMENT
    when requestable.is_full_load                   then CygnetEwayBillIntegration::ENUM_REASON_BREAKDOWN
    end
  end

  def get_remarks
    requestable.active_manifest.try(:lane).try(:name).presence || requestable.service_lane.try(:name).presence || "Remarks"
  end

  def get_vehicle_number
    return @vehicle_number if @vehcile_fetched
    @vehcile_fetched, @vehicle_number = true, nil
    if requestable.is_a?(SubManifest)
      @vehicle_number = requestable.manifest.try(:challan).try(:vehicle_number)
    else
      @vehicle_number = actual_requestable.try(:challan).try(:vehicle_number).presence ||
                          actual_requestable.active_manifest.try(:challan).try(:vehicle_number) ||
                          actual_requestable.manifests.sort_by(&:id).last.try(:challan).try(:vehicle_number)
    end
    @vehicle_number = @vehicle_number.gsub(/^(..)(.)/, '\10\2') if @vehicle_number.to_s.match(/^[A-Z]{2}\d[^\d]/) #translate DL1AB to DL01AB
    @vehicle_number
  end

  def get_vehicle_type
    CygnetEwayBillIntegration::ENUM_VEHICLE_TYPE_REGULAR
  end

  def actual_distance
    @actual_distance ||= EwayApi.where(invoice_number: @eway.invoice_number,
                                    eway_bill_number: @eway.eway_bill_number,
                                    api_state: EwayApi::STATE_PROCESSED,
				    api_process_type: EwayApi::API_TYPE_VALIDATE).reject{|a| a.actual_distance.to_f <= 0}.last.try(:actual_distance).to_f.round
  end

  def get_remaining_distance
    return @remaining_distance if @remaining_distance.present?

    org  = last_location_details[:latlng]
    dest = requestable.destination_coordinate.try(:latlng)
    @remaining_distance = actual_distance if org.nil? || dest.nil? || last_location_details[:pin].to_s == requestable.consignor_pin.to_s

    if @remaining_distance.blank?
      arc_distance = requestable.arc_distance_between(org, dest).to_f.round
      arc_distance = 1 if arc_distance < 1
      @remaining_distance = [arc_distance, actual_distance].min
    end

    @remaining_distance
  end

  def format_datetime(datetime)
    return nil unless datetime.present?
    datetime.try(:strftime, "%d-%m-%Y")
  end

  def last_location
    actual_requestable.current_location_facility.presence || actual_requestable.last_known_transit_point
  end

  def last_location_details
    return @last_location_details if @last_location_details.present?
    @last_location_details = Hash.new
    last_loc = last_location.presence || requestable.consignor_address

    @last_location_details[:latlng] = last_loc.try(:latlng).presence || requestable.origin_coordinate.try(:latlng)
    @last_location_details[:state] = last_loc.try(:state).presence || requestable.consignor_state
    @last_location_details[:city]  = last_loc.try(:city).presence  || requestable.consignor_city
    @last_location_details[:pin] = last_loc.try(:pin).presence   || requestable.consignor_pin
    @last_location_details[:address_line1] = last_loc.try(:address_line1).presence   || requestable.consignor_address_line1
    @last_location_details[:address_line2] = last_loc.try(:address_line2).presence   || requestable.consignor_address_line2
    @last_location_details[:address_line3] = last_loc.try(:address_line3).presence   || requestable.consignor_address_line3

    @last_location_details
  end

  def get_from_state_code
    return nil unless requestable.present?
    requestable.is_a?(SubManifest) ? get_state_code(requestable.entry_facility.try(:state)) : get_state_code(requestable.origin_state)
  end

  def get_from_city
    requestable.consignor_city
  end

  def get_current_city
    #requestable.consignor_city
    get_remaining_distance == actual_distance ? requestable.consignor_city : last_location_details[:city]
  end

  def get_current_state
    #requestable.consignor_state
    get_remaining_distance == actual_distance ? requestable.consignor_state : last_location_details[:state]
  end

  def get_current_pincode
    #requestable.consignor_pin
    get_remaining_distance == actual_distance ? requestable.consignor_pin : last_location_details[:pin]
  end

  def get_owner_gstin
   _obj = (requestable.is_a?(Lr) && requestable.outsourced?) ? requestable.outsourced_lr : requestable
   _obj.procurement_challans&.last&.service_provider&.primary_facility&.gst_no
  end

  def get_owner_name
   _obj = (requestable.is_a?(Lr) && requestable.outsourced?) ? requestable.outsourced_lr : requestable
   _obj.procurement_challans&.last&.service_provider_name
  end

  def get_state_code(_state)
    return nil unless _state.present?
    _code = case
            when _state.upcase == "JAMMU AND KASHMIR"                           then 1
            when _state.upcase == "HIMACHAL PRADESH"                            then 2
            when _state.upcase == "PUNJAB"                                      then 3
            when _state.upcase == "CHANDIGARH"                                  then 4
            when _state.upcase == "UTTARAKHAND"                                 then 5
            when _state.upcase == "HARYANA"                                     then 6
            when _state.upcase == "DELHI"                                       then 7
            when _state.upcase == "RAJASTHAN"                                   then 8
            when _state.upcase == "UTTAR PRADESH"                               then 9
            when _state.upcase == "BIHAR"                                       then 10
            when _state.upcase == "SIKKIM"                                      then 11
            when _state.upcase == "ARUNACHAL PRADESH"                           then 12
            when _state.upcase == "NAGALAND"                                    then 13
            when _state.upcase == "MANIPUR"                                     then 14
            when _state.upcase == "MIZORAM"                                     then 15
            when _state.upcase == "TRIPURA"                                     then 16
            when _state.upcase == "MEGHALAYA"                                   then 17
            when _state.upcase == "ASSAM"                                       then 18
            when _state.upcase == "WEST BENGAL"                                 then 19
            when _state.upcase == "JHARKHAND"                                   then 20
            when _state.upcase == "ORISSA"                                      then 21
            when _state.upcase == "ODISHA"                                      then 21
            when _state.upcase == "CHHATTISGARH"                                then 22
            when _state.upcase == "MADHYA PRADESH"                              then 23
            when _state.upcase == "GUJARAT"                                     then 24
            when _state.upcase == "DAMAN AND DIU"                               then 25
            when _state.upcase == "DADRA AND NAGAR HAVELI"                      then 26
            when _state.upcase == "MAHARASHTRA"                                 then 27
            when _state.upcase == "KARNATAKA"                                   then 29
            when _state.upcase == "GOA"                                         then 30
            when ["LAKSHADWEEP", "LAKSHADWEEP ISLANDS"].include?(_state.upcase) then 31
            when _state.upcase == "KERALA"                                      then 32
            when _state.upcase == "TAMIL NADU"                                  then 33
            when ["PONDICHERRY", "PUDUCHERRY"].include?(_state.upcase)          then 34
            when _state.upcase == "PONDICHERRY"                                 then 34
            when _state.upcase == "ANDAMAN AND NICOBAR ISLANDS"                 then 35
            when _state.upcase == "TELANGANA"                                   then 36
            when _state.upcase == "ANDHRA PRADESH"                              then 37
            when _state.upcase == "OTHER TERRITORY"                             then 97
            when _state.upcase == "OTHER COUNTRY"                               then 99
            end
    return _code
  end
end
