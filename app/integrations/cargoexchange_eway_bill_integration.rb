class CargoexchangeEwayBillIntegration

  REASON_CODE_BREAKDOWN      = 1
  REASON_CODE_TRANS_SHIPMENT = 2
  REASON_CODE_OTHERS         = 3
  REASON_CODE_FIRST_TIME     = 4

  VALIDITY_REASON_OTHERS     = 99

  VEHICLE_TYPE_REGULAR       = "R"

  CONS_STATUS_IN_MOVEMENT    = "M"
  CONS_STATUS_IN_TRANSIT     = "T"

  TRANSIT_TYPE_ROAD          = "R"
  TRANSIT_TYPE_WAREHOUSE     = "W"
  TRANSIT_TYPE_OTHERS        = "O"

  TRANSPORTATION_MODE_ROAD   = 1
  TRANSPORTATION_MODE_RAIL   = 2
  TRANSPORTATION_MODE_AIR    = 3
  TRANSPORTATION_MODE_SHIP   = 4

  class << self
    def eway_params
      @eway_params ||= defined?(EWAY_BILL_GSP_INTEGRATION_PARAMS) && EWAY_BILL_GSP_INTEGRATION_PARAMS.try(:[], :cargoexchange)
    end

    def eway_params_for(company_id)
      company_id.present? && eway_params[company_id.to_s.to_sym] || eway_params
    end

    def gstn_for(company_id)
      gstn = eway_params_for(company_id)[:gstn]
      Rails.logger.error("ERROR: No GSTN configured") unless gstn.present?
      gstn
    end

    def can_consolidate_for(company_id, trip_type)
      eligible_trip_types = eway_params_for(company_id)[:consolidate_eway_on_trip_type]
      return nil if eligible_trip_types.nil?
      eligible_trip_types.include?(trip_type)
    end

    def expires_in(company_id)
      expires_in = eway_params_for(company_id)[:expires_in]
      Rails.logger.warn("No Expiry time specified for eway validation") unless expires_in.present?
      expires_in
    end

    def authentication_url(company_id)
      authentication_url = eway_params_for(company_id)[:authentication_url]
      Rails.logger.warn("No URL specified for Authentication") unless authentication_url.present?
      authentication_url
    end

    def api_url(company_id)
      _api_url = eway_params_for(company_id)[:url]
      Rails.logger.warn("No URL specified API calls") unless _api_url.present?
      _api_url
    end

    def base_url(company_id)
      _base_url = eway_params_for(company_id)[:base_url]
      Rails.logger.warn("No Base URL specified") unless _base_url.present?
      _base_url
    end

    def api_base_url(company_id)
      api_url(company_id) + base_url(company_id)
    end

    def validation_url(company_id)
      api_base_url(company_id)
    end

    def extension_url(company_id, eway_bill_number)
      extn_url = eway_params_for(company_id)[:extend_validity_url]
      Rails.logger.warn("No URL specifed for eway extend validity") unless extn_url.present?
      api_base_url(company_id) + eway_bill_number + extn_url
    end

    def part_a_url(company_id)
      api_base_url(company_id)
    end

    def part_b_url(company_id, eway_bill_num)
      _part_b_url = eway_params_for(company_id)[:part_b_url]
      Rails.logger.warn("No URL specified for eway PART B") unless _part_b_url.present?
      api_base_url(company_id) + eway_bill_num + _part_b_url
    end

    def consolidation_url(company_id)
      consolidation_url = eway_params_for(company_id)[:consolidation_url]
      Rails.logger.warn("No URL specified for eway consolidation") unless consolidation_url.present?
      api_base_url(company_id) + consolidation_url
    end

    def authorized_username(company_id)
      eway_params_for(company_id)[:client_id]
    end

    def authorized_password(company_id)
      eway_params_for(company_id)[:secret_key]
    end

    def skip_ssl_validation(company_id)
      eway_params_for(company_id)[:skip_ssl_validation].nil? ? true : eway_params_for(company_id)[:skip_ssl_validation].present?
    end

    def access_token(company_id)
      ActiveRecord::Base.cache_read('ce_eway_access_token', company_id) || fetch_access_token(company_id)
    end

    def fetch_access_token(company_id)
      auth_hash = {
        client_id: authorized_username(company_id),
        client_secret: authorized_password(company_id),
        grant_type: "server"
      }
      res_auth = HttpSender.new(api_url(company_id) + authentication_url(company_id), skip_ssl_validation(@company_id)).post_json(auth_hash.to_json)
      raise ShipxException.new("Cargo Exchange : Unauthorized access - Check login credentials", self) if res_auth.inspect.include?("Unauthorized")
      _access_token = JSON.parse(res_auth.body)["access_token"]
      ActiveRecord::Base.cache_write(expires_in(company_id), 'ce_eway_access_token', company_id, _access_token)
      _access_token
    end
  end

  def validate(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    Validate.new(eway_api_rec).send_request
  end

  def extend_validity(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    ExtendValidity.new(eway_api_rec).send_request
  end

  def register_part_a(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    PartA.new(eway_api_rec).send_request
  end

  def register_part_b(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    PartB.new(eway_api_rec).send_request
  end

  def consolidate_eway_bills(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    Consolidation.new(eway_api_rec).send_request
  end
end

class CargoexchangeEwayBillIntegration::Validate

  attr_accessor :eway_api

  def initialize(eway_api)
    @eway_api = eway_api
    @company_id = eway_api.lr.try(:shipx_customer).try(:id)
  end

  def send_request
    uri = CargoexchangeEwayBillIntegration.validation_url(@company_id) + @eway_api.eway_bill_number

    http = http_session(uri)
    return error_response("Invalid EWB") if http.blank?

    retry_count = 0
    loop do
      headers = {"Authorization" => "Bearer #{CargoexchangeEwayBillIntegration.access_token(@company_id)}"}
      eway_response = http.get(headers)
      @response = JSON.parse(eway_response.body)
      retry_count += 1
      break unless invalid_credential_failure(@response, retry_count)
    end

    OpenStruct.new(eway_api_id: @eway_api.id,
                   expiry_date: (@response["success"] ? @response["data"]["validUpto"] : nil) ,
                   actual_distance: (@response["success"] ? @response["data"]["transDistance"] : nil),
                   invoice_date: (@response["success"] ? @response["data"]["docDate"] : nil),
                   invoice_value: (@response["success"] ? @response["data"]["totalValue"] : nil),
                   response:    @response,
                   invoice_number: get_inv_number(@response),
                   err_msg: (@response["success"] ? "" : @response["error"]["message"]),
                   is_success:  @response["success"])
  end

  def http_session(uri)
    begin
      HttpSender.new(uri)
    rescue => e
      Rails.logger.info("Invalid URL for EWB integration " + uri)
      nil
    end
  end

  def error_response(message=nil)
    OpenStruct.new(eway_api_id: @eway_api.id,
                   expiry_date: nil,
                   actual_distance: nil,
                   invoice_date: nil,
                   invoice_value: nil,
                   response:   nil,
                   invoice_number: nil,
                   err_msg: message.presence || 'EWB validation faled',
                   is_success:  false)
  end

  def invalid_credential_failure(response, retry_count)
    if !response["success"] && response["message"] == "Invalid credentials" 
      ActiveRecord::Base.cache_delete('ce_eway_access_token', @company_id)
      raise ShipxException.new("Cargo Exchange : #{response["message"]} Multiple attempt failure", self) if retry_count == 3
    end
  end

  def get_inv_number(res_obj)
    return nil unless res_obj["success"]
    inv_number = res_obj["data"]["docNo"]
    inv_number.present? ? inv_number.gsub(/^INV\//,"") : nil
  end
end

class CargoexchangeEwayBillIntegration::ExtendValidity

  attr_accessor :eway_api

  def initialize(eway_api)
    @eway_api   = eway_api
    @company_id = eway_api.lr.try(:shipx_customer).try(:id)
  end

  def send_request
    uri = CargoexchangeEwayBillIntegration::extension_url(@company_id, @eway_api.eway_bill_number)

    retry_count = 0
    mc = CargoExchangeMasterCode.new(@eway_api)
    loop do
      headers = {"Authorization" => "Bearer #{CargoexchangeEwayBillIntegration.access_token(@company_id)}"}
      json_body = {
        vehicleNo: mc.vehicle_number,
        fromPlace: mc.from_place,
        fromState: mc.from_state_code,
        fromPincode: mc.from_pin_code,
        remainingDistance: mc.remaining_distance,
        transDocNo: mc.trans_doc_no,
        transDocDate: mc.trans_doc_date,
        transMode: mc.transport_mode,
        extnRsnCode: mc.reason_for_extending_validity,
        extnRemarks: mc.extension_remarks,
        consignmentStatus: mc.consignment_status,
        transitType: mc.transit_type,
        addressLine1: mc.address_line_1,
        addressLine2: mc.address_line_2,
        addressLine3: mc.address_line_3
      }
      eway_response = HttpSender.new(uri).put_json(json_body.to_json, headers)
      @response = JSON.parse(eway_response.body)
      retry_count += 1
      if is_dist_error?(@response, retry_count)
        mc = CargoExchangeMasterCodeForExtensionRetry.new(@eway_api)
      else
        break unless invalid_credential_failure(@response, retry_count)
      end
    end
    OpenStruct.new(eway_api_id: @eway_api.id,
                   expiry_date: (@response["success"] ? @response["data"]["validUpto"] : nil) ,
                   response:    @response,
                   err_msg: (@response["success"] ? "" : @response["error"]["message"]),
                   is_success:  @response["success"])
  end

  def is_dist_error?(response, retry_count)
    return false unless retry_count < 3
    return false unless response.is_a?(Hash) && !response["success"] && response["message"] != "Invalid credentials" 
    response.try(:[], "error").try(:[], "message").to_s.match(/The distance between the pincodes given is too high/i).present?
  end

  def invalid_credential_failure(response, retry_count)
    if !response["success"] && response["message"] == "Invalid credentials" 
      ActiveRecord::Base.cache_delete('ce_eway_access_token', @company_id)
      raise ShipxException.new("Cargo Exchange : #{response["message"]} Multiple attempt failure", self) if retry_count == 3
    elsif !response["success"]
      raise ShipxException.new("Cargo Exchange : #{response["error"]["message"]}", self)
    end
  end
end

class CargoexchangeEwayBillIntegration::PartA

  attr_accessor :eway_api

  def initialize(eway_api)
    @eway_api = eway_api
  end

  def send_request
    #TODO generate XML and send req and receive response

    response_obj = OpenStruct.new(eway_api_id: eway_api.id,
                                  status:      EwayApi::EWAY_REQ_VERIFIED,
                                  expiry_date: Time.now+1.week,
                                  response:    "{data: {success: 'true'}}",
                                  is_success:  true)
    response_obj
  end

  def shipx_customer_id
    eway_api.lr.try(:shipx_customer).try(:id)
  end
end

class CargoexchangeEwayBillIntegration::PartB

  attr_accessor :eway_api

  def initialize(eway_api)
    @eway_api   = eway_api
    @company_id = eway_api.lr.try(:shipx_customer).try(:id)
  end

  def send_request
    uri = CargoexchangeEwayBillIntegration.part_b_url(@company_id, @eway_api.eway_bill_number)

    retry_count = 0
    loop do
      headers = {"Authorization" => "Bearer #{CargoexchangeEwayBillIntegration.access_token(@company_id)}"}
      mc=CargoExchangeMasterCode.new(@eway_api)
      json_body = {
        vehicleType: mc.vehicle_type,
        transMode: mc.transport_mode,
        vehicleNo: mc.vehicle_number,
        fromPlace: mc.from_place,
        fromState: mc.from_state_code,
        reasonRem: mc.reason_remarks,
        transDocNo: mc.trans_doc_no,
        transDocDate: mc.trans_doc_date,
        reasonCode: mc.reason_code
      }
      eway_response = HttpSender.new(uri).put_json(json_body.to_json, headers)
      @response = JSON.parse(eway_response.body)
      retry_count += 1
      break unless invalid_credential_failure(@response, retry_count)
    end
    OpenStruct.new(eway_api_id: @eway_api.id,
                   expiry_date: (@response["success"] ? @response["data"]["validUpto"] : nil) ,
                   actual_distance: (@response["success"] ? @response["data"]["transDistance"] : nil),
                   response:    @response,
                   err_msg: (@response["success"] ? "" : @response["error"]["message"]),
                   is_success:  @response["success"])
  end

  def invalid_credential_failure(response, retry_count)
    if !response["success"] && response["message"] == "Invalid credentials" 
      ActiveRecord::Base.cache_delete('ce_eway_access_token', @company_id)
      raise ShipxException.new("Cargo Exchange : #{response["message"]} Multiple attempt failure", self) if retry_count == 3
    elsif !response["success"]
      raise ShipxException.new("Cargo Exchange : #{response["error"]["message"]}", self)
    end
  end
end

class CargoexchangeEwayBillIntegration::Consolidation
  attr_accessor :eway_api

  def initialize(eway_api)
    @eway_api   = eway_api
    @company_id = eway_api.eway_req_company.try(:id)
  end

  def send_request
    uri = CargoexchangeEwayBillIntegration::consolidation_url(@company_id)

    retry_count = 0
    loop do
      headers = {"Authorization" => "Bearer #{CargoexchangeEwayBillIntegration.access_token(@company_id)}"}
      mc=CargoExchangeMasterCode.new(@eway_api)
      json_body = {
        transDocDate: mc.trans_doc_date,
        gstNumber: CargoexchangeEwayBillIntegration.gstn_for(@company_id),
        vehicleNo: mc.vehicle_number,
        fromState: mc.from_state_code,
        tripSheetEwbBills: mc.trip_sheet_eway_bills,
        fromPlace: mc.from_place,
        transMode: mc.transport_mode,
        transDocNo: mc.trans_doc_no
      }
      eway_response = HttpSender.new(uri).post_json(json_body.to_json, headers)
      @response = JSON.parse(eway_response.body)
      retry_count += 1
      break unless invalid_credential_failure(@response, retry_count)
    end
    expiry_date_hash = Hash.new
    ewayBillhash = @response["data"]["eWayBills"].map{|e| e.with_indifferent_access }
    ewayBillhash.map{|e| expiry_date_hash[e["ewayBillNo"]] = e["validUpto"] } if @response["success"]
    OpenStruct.new(eway_api_id: @eway_api.id,
                   expiry_date_hash: expiry_date_hash,
                   consolidated_eway_number: @response["success"] ? @response["data"]["tripSheetNo"] : nil,
                   response:    @response,
                   err_msg: (@response["success"] ? "" : @response["error"]["message"]),
                   is_success:  @response["success"])
  end

  def invalid_credential_failure(response, retry_count)
    if !response["success"] && response["message"] == "Invalid credentials"
      ActiveRecord::Base.cache_delete('ce_eway_access_token', @company_id)
      raise ShipxException.new("Cargo Exchange : #{response["message"]} Multiple attempt failure", self) if retry_count == 3
    elsif !response["success"]
      raise ShipxException.new("Cargo Exchange : #{response["error"]["message"]}", self)
    end
  end
end

class CargoExchangeMasterCode
  def initialize(eway)
    @eway       = eway
    @company_id = eway.lr.try(:shipx_customer).try(:id)
    @req        = eway.eway_requestable
  end

  def trip_sheet_eway_bills
    return nil unless @req.is_a?(SubManifest)
    valid_cis = @req.lrs.map(&:consignment_invoice).flatten.select{|_ci| _ci.send(:requires_eway_bill?) }
    arr = Array.new
    valid_cis.map{|ci| arr << {"ewbNo" => ci.eway_bill_number} }
    arr
  end

  def from_place_name
    last_known_location_for_extension&.city.presence || @req&.consignor_city
  end

  def from_state_code
    return nil unless @req.present?
    state = last_known_location_for_extension&.state.presence || (@req.is_a?(SubManifest) ? @req.entry_facility&.state : @req&.origin_state)
    get_state_code(state)
  end

  def get_state_code(_state)
    return nil unless _state.present?
    _code = case
            when ["JAMMU & KASHMIR", "JAMMU AND KASHMIR"].include?(_state.upcase) then 1
            when _state.upcase == "HIMACHAL PRADESH" then 2
            when _state.upcase == "PUNJAB" then 3
            when _state.upcase == "CHANDIGARH" then 4
            when _state.upcase == "UTTARAKHAND" then 5
            when _state.upcase == "HARYANA" then 6
            when _state.upcase == "DELHI" then 7
            when _state.upcase == "RAJASTHAN" then 8
            when _state.upcase == "UTTAR PRADESH" then 9
            when _state.upcase == "BIHAR" then 10
            when _state.upcase == "SIKKIM" then 11
            when _state.upcase == "ARUNACHAL PRADESH" then 12
            when _state.upcase == "NAGALAND" then 13
            when _state.upcase == "MANIPUR" then 14
            when _state.upcase == "MIZORAM" then 15
            when _state.upcase == "TRIPURA" then 16
            when _state.upcase == "MEGHALAYA" then 17
            when _state.upcase == "ASSAM" then 18
            when _state.upcase == "WEST BENGAL" then 19
            when _state.upcase == "JHARKHAND" then 20
            when ["ORISSA", "ODISHA"].include?(_state.upcase) then 21
            when _state.upcase == "CHHATTISGARH" then 22
            when _state.upcase == "MADHYA PRADESH" then 23
            when _state.upcase == "GUJARAT" then 24
            when _state.upcase == "DAMAN AND DIU" then 25
            when ["DADRA AND NAGAR HAVELI", "DADAR AND NAGAR HAVELI", "DADRA AND NAGAR HAVELI AND DAMAN AND DIU"].include?(_state.upcase) then 26
            when ["MAHARASHTRA", "MAHARASTRA"].include?(_state.upcase) then 27
            when _state.upcase == "ANDHRA PRADESH" then 37
            when _state.upcase == "KARNATAKA" then 29
            when _state.upcase == "GOA" then 30
            when _state.upcase == "LAKSHADWEEP" then 31
            when _state.upcase == "KERALA" then 32
            when _state.upcase == "TAMIL NADU" then 33
            when ["PUDUCHERRY", "PONDICHERRY"].include?(_state.upcase) then 34
            when ["ANDAMAN AND NICOBAR ISLANDS", "ANDAMAN AND NICOBAR"].include?(_state.upcase) then 35
            when _state.upcase == "TELANGANA" then 36
            when _state.upcase == "OTHER TERRITORY" then 97
            when _state.upcase == "OTHER COUNTRY" then 99
            end
    return _code
  end

  def transport_mode
    CargoexchangeEwayBillIntegration::TRANSPORTATION_MODE_ROAD
  end

  def vehicle_type
    CargoexchangeEwayBillIntegration::VEHICLE_TYPE_REGULAR
  end

  def vehicle_number
    _challan = @req.is_a?(SubManifest) ? @req.manifest.try(:challan) : ( @req.active_manifest.try(:challan).presence || @req&.challan)
    _number = _challan.try(:vehicle_number)
    _number = _number[0..1] + '0' + _number[2..-1] if _number.to_s.size > 4 && _number.match(/^..\d\d/).blank? #delhi numbers are like DL1. hack for it
    _number
  end

  def from_place
    last_known_location_for_extension&.city.presence ||
      (@req.is_a?(SubManifest) ? @req.entry_facility.try(:city) : @req.try(:consignor_city).presence)
  end

  def from_pin_code
    last_known_location_for_extension&.pin.presence || @req.try(:consignor_pin)
  end

  def trans_doc_no
    return @req.manifest.try(:number).to_s+"-"+@req.number.to_s if @req.is_a?(SubManifest)
    return nil unless @req.secondary_transport_order.present?
    return nil if @req.secondary_transport_order.is_a?(Challan) || @req.secondary_transport_order.is_full_load?
    @req.try(:number)
  end

  def trans_doc_date
    return format_datetime(Date.today) if @req.is_a?(SubManifest)
    return nil unless @req.secondary_transport_order.present?
    return nil if @req.secondary_transport_order.is_a?(Challan) || @req.secondary_transport_order.is_full_load?
    format_datetime(@req.try(:lr_date))
  end

  def reason_code
    case
    when @req.procurement_challans.size == 1 then CargoexchangeEwayBillIntegration::REASON_CODE_FIRST_TIME
    when @req.is_partial_load? then CargoexchangeEwayBillIntegration::REASON_CODE_TRANS_SHIPMENT
    when @req.is_full_load then CargoexchangeEwayBillIntegration::REASON_CODE_BREAKDOWN
    end
  end

  def reason_remarks
    @req.active_manifest.try(:lane).try(:name).presence || @req.service_lane.try(:name).presence || "Remarks"
  end

  def validation_record
    return @validation_record if @validation_record_fetched
    @validation_record_fetched = true
    @validation_record = EwayApi.where(lr_id: @eway.lr_id,
                                    invoice_number: @eway.invoice_number,
                                    eway_bill_number: @eway.eway_bill_number,
                                    api_state: EwayApi::STATE_PROCESSED,
                                    api_process_type: EwayApi::API_TYPE_VALIDATE).last

  end

  def remaining_distance
    actual_distance = validation_record&.actual_distance.to_f.round
    actual_distance = nil if actual_distance < 1

    org  = last_known_location_for_extension&.coordinate || (@req&.origin_coordinate if @req.respond_to?(:origin_coordinate))
    dest = @req&.destination_coordinate if @req.respond_to?(:destination_coordinate)
    return (actual_distance.presence || 5) if org.nil? || dest.nil?

    remaining = org.p2p_distance_to(dest).to_f.round
    remaining = [remaining, actual_distance].min if actual_distance.present? 
    [remaining, 5].max # return 5 if remaining is less than 5
  end

  def reason_for_extending_validity
    CargoexchangeEwayBillIntegration::VALIDITY_REASON_OTHERS
  end

  def extension_remarks
    "Others"
  end

  def consignment_status
    vehicle_number.blank? ? CargoexchangeEwayBillIntegration::CONS_STATUS_IN_TRANSIT
                               : CargoexchangeEwayBillIntegration::CONS_STATUS_IN_MOVEMENT
  end

  def transit_type
    return nil unless consignment_status == CargoexchangeEwayBillIntegration::CONS_STATUS_IN_TRANSIT
    return CargoexchangeEwayBillIntegration::TRANSIT_TYPE_WAREHOUSE
  end

  def address_line_1
    return nil unless consignment_status == CargoexchangeEwayBillIntegration::CONS_STATUS_IN_TRANSIT
    @req.last_known_transit_point.try(:address_line1).presence || "_"
  end

  def address_line_2
    return nil unless consignment_status == CargoexchangeEwayBillIntegration::CONS_STATUS_IN_TRANSIT
    @req.last_known_transit_point.try(:address_line2).presence || "_"
  end

  def address_line_3
    return nil unless consignment_status == CargoexchangeEwayBillIntegration::CONS_STATUS_IN_TRANSIT
    @req.last_known_transit_point.try(:address_line3).presence || "_"
  end

  def format_datetime(datetime)
    return nil unless datetime.present?
   datetime.try(:strftime, "%d/%m/%Y")
  end

  def last_known_location_for_extension
    return nil unless @req.is_a?(Lr) && @eway&.api_process_type == EwayApi::API_TYPE_EXTEND_VALIDITY
    return @last_known if @last_known_fetched
    @last_known_fetched = true
    @last_known = @req&.current_location_facility.presence || @req&.last_known_transit_point.presence || @req&.consignor_address
  end
end

class CargoExchangeMasterCodeForExtensionRetry < CargoExchangeMasterCode
  def validation_record_response_data
    return @validation_record_response_data if @response_hash_fetched
    @response_hash_fetched = true
    response_hash = YAML.load(validation_record.response) if validation_record&.response.present?
    @validation_record_response_data = response_hash["data"] if response_hash.is_a?(Hash)
  end

  def from_state_code
    validation_record_response_data.try(:[], "actFromStateCode").presence || super
  end

  def from_place
    validation_record_response_data.try(:[], "fromPlace").presence || super
  end

  def from_pin_code
    validation_record_response_data.try(:[], "fromPincode").presence || super
  end

  def remaining_distance
    validation_record_response_data.try(:[], "actualDist").presence || validation_record_response_data.try(:[], "transDistance").presence || super
  end
end
