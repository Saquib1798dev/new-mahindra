class FordShipxIntegrator
  DRIVER_CHECKIN       = "DRVRCHKIN_"
  DRIVER_CHECKOUT      = "DRVRCHKOUT_"
  UPDATE_STATUS_FLAG   = true
  FORD_MILKRUN_1WAY    = "FORD-MILKRUN-1WAY"
  FORD_MILKRUN_2WAY    = "FORD-MILKRUN-2WAY"
  FORD_LONGHAUL_1WAY   = "FORD-LONGHAUL-1WAY"
  FORD_LONGHAUL_2WAY   = "FORD-LONGHAUL-2WAY"

  AGA1_CODE = ["Invoice issue/ Security Issue/ Documentation issue", "Invoice issue", "Security Issue", "Documentation issue"]
  AGBG_CODE = ["Vehicle not available"]
  AGC1_CODE = ["Delay in connection from Origin Hub", "Delay in connection from In-transit Hub",
               "Delay in connection by destination hub", "Line Haul Delay"]
  AGAO_CODE = ["Flood / Rain", "Flood", "Rain"]
  AGC5_CODE = ["Local Issues (Union/Mathadi/Strike/Bandh)", "Bandh / Strike", "Natural calamity (Flood/Rains/Earthquakes etc)",
               "National holiday/Regional holiday/Strike"]
  AGAF_CODE = ["Vehicle Accident"]
  AGAI_CODE = ["Vehicle Break down"]
  AGCA_CODE = ["Detention - Govt Authorities", "Checkpost Hold"]
  AGBE_CODE = ["Route Deviation", "Miss routed", "No-entry Restrictions"]
  AGAH_CODE = ["Driver Sick"]
  

  class << self
    def soap_params
      return @soap_params if @soap_params
      begin
        _params = YAML.load_file('app/custom_extensions/ford_soap_params.yml')
      rescue 
        puts("########## Unable to load sap integration config")
        Rails.logger.info("########## Unable to load sap integration config")
        _params = Hash.new
      end
      @soap_params = _params
    end
  
    def wsdl
      wsdl = soap_params[:wsdl]
      Rails.logger.warn("No wsdl pecified for Ford") unless wsdl.present?
      wsdl
    end

    def basic_auth_user
      soap_params[:basic_auth_user]
    end

    def basic_auth_password
      soap_params[:basic_auth_password]
    end

    def skip_ssl_verify
      soap_params[:skip_ssl_verify].present?
    end

    def carrier_code
      soap_params[:carrier_code].presence
    end

    def user
      @user ||= User.find_by_id(soap_params[:user_id])
    end

    def ford_company
      @ford_company ||= user.company.customers.find_by_id(soap_params[:ford_company_id])
    end

    def find_trips_method
      soap_params[:find_trips].presence
    end

    def create_trip_method
      soap_params[:create_trip].presence
    end

    def intransit_notify
      soap_params[:intransit_notify].presence
    end

    def check_in_check_out_notify
      soap_params[:check_in_check_out_notify].presence
    end

    def gate_in_gate_out_notify
      soap_params[:gate_in_gate_out_notify].presence
    end

    def gate_in_code
      soap_params[:gate_in_code].presence
    end

    def gate_out_code
      soap_params[:gate_out_code].presence
    end

    def update_ref_num_notify
     soap_params[:update_ref_num_notify].presence
    end

    def facility_category_name
      soap_params[:facility_category_name].presence
    end

    def pdc_category_name
      soap_params[:pdc_category_name].presence
    end

    def client
      return @client if @client.present?
      encoded_key = Base64.strict_encode64("#{FordShipxIntegrator.basic_auth_user}:#{FordShipxIntegrator.basic_auth_password}")
      @client = Savon.client do |globals|
        globals.ssl_verify_mode :none if FordShipxIntegrator.skip_ssl_verify
        globals.wsdl FordShipxIntegrator.wsdl
        globals.headers Authorization: "Basic #{encoded_key}"
        globals.log false
        globals.unwrap true
        globals.namespace "http://www.i2.com/cis"
      end
    end

    def truck_categories
      Rails.logger.info("Ford SOAP API: Truck Category")
      return @truck_category if @truck_category.present?
      ford_mapping_tc = {"14SRO" => "14'FT Single Axle Rear Open", "17SRO" => "", "20FLT" => "", "20SRO" => "20'FT Single Axle Rear Open", "20SSO" => "20'FT Single Axle Side Open", "24MRO" => "", "24MSO" => "", "24SRO" => "", "24SSO" => "", "32MRO" => "32'FT Multi Axle Rear Open", "32MSO" => "32'FT Multi Axle Side Open", "32SRO" => "32'FT Single Axle Rear Open", "32SSO" => "32'FT Single Axle Side Open", "40FLT" => "", "40MRO" => "", "40MSO" => "", "9TSRO" => "32'FT Single Axle Rear Open 9MT"}
      shipx_tc = user.company.truck_category_list.to_h
      @truck_category = ford_mapping_tc.map{|k,v| [k, shipx_tc[v]] }.to_h
    end

    def operational_lanes(destination_coordinate)
      return [] if destination_coordinate.blank?
      user.company.operational_lanes.where(shipper_id: FordShipxIntegrator.ford_company.id, destination_coordinate_id: destination_coordinate.try(:id)).preload(:origin_coordinate)
    end

    def uoms
      {"UMW_KG" => Request::KGS, "UML_METER" => Request::CBM, "UMD_KMS" => KMS}
    end
  end

  def initialize
    # stub
  end

  def find_trips(time=Time.now, auto=false)
    response = ResponseHandler.new(FordShipxIntegrator.find_trips_method, message(time).to_s).try(:get_response).try(:[], :entity)
    response = (response.is_a?(Array) ? response : [response]).map{|_rec| _rec.try(:[], :alert)}
    ProcessTrips.new(response).process_trips(auto)
  end

  def notify_event(event)
    obj = event.try(:eventable)
    return nil unless obj.present? && (obj.is_a?(Manifest) || obj.is_a?(Lr))

    trip = obj.is_a?(Manifest) ? obj : Manifest.find_by_number(obj.delivery_trip_number)
    return nil unless trip.present? && trip.shipper_id == FordShipxIntegrator.ford_company.id && trip.reference_number.present? && trip.manifest_stops.present?
    return nil if ![Event::CLOSED, Event::DISPATCHED, Event::VEHICLE_LEFT, Event::VEHICLE_REACHED, Event::IN_TRANSIT, Event::REACHED_DESTINATION, Event::DELIVERED].include?(event.event_type)
    return nil if trip.closed? && [Event::VEHICLE_LEFT, Event::VEHICLE_REACHED].include?(event.event_type)
    return nil if trip.reference_number.include?("Cancelled")

    Rails.logger.info("Ford SOAP API: Notify Event Started: #{event.id} --> #{event.event_type}")

    fac = event.event_type == Event::CLOSED ? trip.lane.destination_facility : event.event_location_facility
    is_plant = fac.present? ? fac.facility_category.try(:name).to_s.downcase == FordShipxIntegrator::facility_category_name.downcase : false

    if [Event::VEHICLE_LEFT, Event::VEHICLE_REACHED].include?(event.event_type)
      GetEventMessage.new(event, is_plant).update_eta
    end

    _method = case
    when event.event_type == Event::IN_TRANSIT then FordShipxIntegrator.intransit_notify
    when event.event_type == Event::DISPATCHED then FordShipxIntegrator.update_ref_num_notify
    when is_plant && [Event::CLOSED, Event::VEHICLE_REACHED, Event::VEHICLE_LEFT].include?(event.event_type) then FordShipxIntegrator.gate_in_gate_out_notify
    when !is_plant && [Event::CLOSED, Event::VEHICLE_REACHED, Event::VEHICLE_LEFT].include?(event.event_type) then FordShipxIntegrator.check_in_check_out_notify
    when [Event::REACHED_DESTINATION, Event::DELIVERED].include?(event.event_type) then FordShipxIntegrator.check_in_check_out_notify
    end
    msg = GetEventMessage.new(event, is_plant).message
    ResponseHandler.new(_method, msg.to_s).try(:get_response) if msg.present?
    Rails.logger.info "Ford SOAP API: Skipped : #{event.id} --> #{event.event_type}" unless msg.present?
    #FordLogger.write_event_log(event&.id)
    Rails.logger.info "Ford SOAP API: Notify Event Succssfully Ended: #{event.id} --> #{event.event_type}"
  end

  private

  def message(time=Time.now)
    _message = Nokogiri::XML::Builder.new do |xml|
                xml.root do
                  xml.EntityType "AlertType"
                  xml.Select do
                    ["SystemLoadID", "AlertTypeCode", "CreatedDateTime", "UpdatedDateTime"].map do |field|
                      xml.send "Name", field
                    end
                  end
                  xml.Filter do
                    xml.send "Name", "CarrierCode"
                    xml.send "Op", "Eq"
                    xml.send "Value", FordShipxIntegrator.carrier_code
                  end
                  xml.Filter do
                    xml.send "Name", "CreatedDateTime"
                    xml.send "Op", "Ge"
                    xml.send "Value", time.try(:strftime, "%Y-%m-%dT%H:%M:%S")
                  end
                  xml.Page do
                    xml.send "MaxRows", 9999999
                  end
                end
              end.doc.root.children

    Rails.logger.info "Ford SOAP: Find Trips: send_request: #{Time.current} #{_message}"
    _message
  end
end

class FordShipxIntegrator::ProcessTrips
  CREATE_TRIP = "LOAD_TENDER_NEW"
  UPDATE_TRIP = "LOAD_TENDER_UPDATED"
  CLOSE_TRIP  = ["LOAD_TENDER_CANCELED", "LOAD_TENDER_REJECTED"]

  attr_accessor :response, :user, :cancel_trip_references

  def initialize(response)
    if response.blank?
      Rails.logger.info "Ford SOAP: Find Trips Error: Blank Reponse"
    else
      @cancel_trip_references = response.select{|r| CLOSE_TRIP.include?(r[:alert_type_code])}.map{|r| r[:system_load_id]}.uniq.compact
      response = response.group_by{|_rec| _rec[:system_load_id] }.map{|k,v| v.sort_by{|_rec| _rec[:updated_date_time] }.last}
      blank_value = response.select{|r| r[:system_load_id].blank? || r[:alert_type_code].blank?}
      raise ShipxException.new("Ford SOAP: Find Trips Error: Blank Reponse #{blank_value}", self) if blank_value.present?
      Rails.logger.info "Ford SOAP: Find Trips: receive: #{Time.current} #{response}"
      @response, @user = response, FordShipxIntegrator.user
    end
  end

  def process_trips(auto=false)
    return if response.blank?
    create_trip_references = response.select{|r| r[:alert_type_code] == CREATE_TRIP}.map{|r| r[:system_load_id]}
    if create_trip_references.present?
      create_trip_references.uniq.compact.each_slice(100).each do |references|
        Rails.logger.info "Ford SOAP: Create Trip jobs pushed: #{Time.current} #{references}"
        self.send_later_with_options({queue: 'ford'}, :create_trips, references)
      end
    end
    update_trip_references = response.select{|r| r[:alert_type_code] == UPDATE_TRIP}.map{|r| r[:system_load_id]}
    if update_trip_references.present?
      update_trip_references.uniq.compact.each_slice(100).each do |references|
        Rails.logger.info "Ford SOAP: Update Trip jobs pushed: #{Time.current} #{references}"
        self.send_later_with_options({queue: 'ford'}, :update_trips, references)
      end
    end
    if cancel_trip_references.present?
      cancel_trip_references.uniq.compact.each_slice(100).each do |references|
        Rails.logger.info "Ford SOAP: Cancel Trip jobs pushed: #{Time.current} #{references}"
        self.send_later_with_options({queue: 'ford'}, :cancel_trips, references)
      end
    end
    update_last_fetch_happen_time(response.map{|res| res[:created_date_time]}.compact.max) if auto
  end

  def create_trips(references)
    references = (references - find_trips_for(references).pluck(:reference_number))
    dj_refs = Delayed::Job.where('failed_at is null').where("last_error like '%Ford%'").map{|dj| YAML.load(dj.handler).object}.select{|rec| rec.is_a?(FordShipxIntegrator::ProcessTrips::CreateTrip) }.map(&:ref)
    references = (references - dj_refs) if dj_refs.present?
    Rails.logger.info "Ford SOAP: Create Trip jobs single pushed: #{Time.current} #{references}"
    references.each do |ref|
      CreateTrip.new(ref, user).send_later_with_options({queue: 'ford'}, :create_trip)
    end
  end

  def update_trips(references)
    Rails.logger.info("Ford SOAP: Update Trips References:- #{references}")
    closeable_references = (references & find_trips_for(references).where(status: Manifest::ACTIVE).pluck(:reference_number))
    Rails.logger.info("Ford SOAP: Update Trips Already exists References:- #{closeable_references}")
    self.cancel_trips(closeable_references)
    self.send_later_with_options({queue: 'ford'}, :create_trips, references)
  end

  def cancel_trips(references)
    cancelable_references = (references & find_trips_for(references).where(status: Manifest::ACTIVE).pluck(:reference_number))
    cancelable_references.each do |ref|
      CancelTrip.new(ref, user).send_later_with_options({queue: 'ford'}, :cancel_trip)
    end
    missed_references = (references - find_trips_for(references).pluck(:reference_number))
    missed_references = missed_references.select{|ref| user.company.manifests.where(status: Manifest::CLOSED, shipper_id: FordShipxIntegrator.ford_company.id).where("reference_number like ?", "#{ref}%").blank? }
    dj_refs = Delayed::Job.where('failed_at is null').where("last_error like '%Ford%'").map{|dj| YAML.load(dj.handler).object}.select{|rec| rec.is_a?(FordShipxIntegrator::ProcessTrips::CancelTrip) }.map(&:ref)
    missed_references = (missed_references - dj_refs) if dj_refs.present?
    raise ShipxException.new("Ford SOAP: Close Trips Reference not Present: #{missed_references}", self) if missed_references.present?
  end

  private

  def find_trips_for(references)
    user.company.manifests.where(shipper_id: FordShipxIntegrator.ford_company.id, reference_number: references)
  end

  def update_last_fetch_happen_time(time)
    begin
      _rec = YAML.load_file('/shared/shipx2/app/current/app/custom_extensions/ford_file_record.yml')
      _rec[:last_date] = Time.parse(time.try(:to_s).gsub("+00:00", "+05:30")).to_s
      File.open('/shared/shipx2/app/current/app/custom_extensions/ford_file_record.yml', 'w') {|f| f.write _rec.to_yaml }
    rescue
      puts("########## Unable to update last_fetch_time")
      Rails.logger.info("########## Unable to update last_fetch_time")
    end
  end
end

class FordShipxIntegrator::ProcessTrips::CreateTrip
  attr_accessor :ref, :user

  def initialize(ref, user)
    @ref, @user = ref, user
  end

  def create_trip
    create_trip_validate
    response = FordShipxIntegrator::ResponseHandler.new(FordShipxIntegrator.create_trip_method, message.to_s).try(:get_response).try(:[], :load)
    find_lane(response)
    Rails.logger.info "Ford SOAP: - Trip and Lr creation started : PID : #{$$} : Trip Ref# - #{ref} ----> #{DateTime.now}"
    manifest = nil
    Lr.stamper_class.stamper = user
    Thread.current[:audited_user] = user
    Manifest.transaction do
      manifest = user.company.manifests.create!(build_trip_attributes(response))
      Rails.logger.info "Ford SOAP: - Trip Creation Done : PID : #{$$} : Trip #{manifest.number} Ref# - #{ref} ----> #{DateTime.now}"
      build_lrs_attributes(response, manifest).each do |lr_attr|
        lr = user.company.lrs.new(lr_attr)
        lr.serving_facility_at_origin_id = manifest.origin_facility_id
        lr.serving_facility_at_destination_id = manifest.final_destination_facility_id
        flag = lr.save!
        if flag
          Rails.logger.info "Ford SOAP: - Lr Creation Done : PID : #{$$} : Lr #{lr.number} Invoice# - #{lr.invoice_number} ----> #{DateTime.now}"
          manifest.add_lrs([lr.id], lr.consignor_address_id)
        end
      end
      manifest.reload
      manifest.manifest_stops.create!(build_manfiest_stop_attributes(response, manifest.lrs))
      Rails.logger.info "Ford SOAP: - Manifest Stop Creation Done : PID : #{$$} : Trip #{manifest.number} Ref# - #{ref} ----> #{DateTime.now}"
    end
    Lr.stamper_class.stamper = nil
    Thread.current[:audited_user] = nil

    if manifest.present? && manifest.lrs.present?
      manifest.lrs.map{|lr| notify_lr_creation(lr) }
      Rails.logger.info "Ford SOAP: - Manifest Notification Done : PID : #{$$} : Trip #{manifest.number} Ref# - #{ref} ----> #{DateTime.now}"
    end
  end

  def build_trip_attributes(response)
    trip_attr = {}
    trip_attr[:reference_number] = TranstechHelper.sanitize_xlsx_str(response[:system_load_id])
    trip_attr[:lane_id] = @lane.try(:id)
    trip_attr[:provided_service_option_id] = @lane.try(:default_manifest_service_option_id)
    trip_attr[:truck_category_id] = FordShipxIntegrator.truck_categories.try(:[], TranstechHelper.sanitize_xlsx_str(response[:equipment_type_code]))
    trip_attr[:manifest_date] = get_datetime(response[:created_date_time])
    trip_attr[:shipper_id] = FordShipxIntegrator.ford_company.id
    trip_attr[:notes] = TranstechHelper.sanitize_xlsx_str(response[:load_description])
    trip_attr[:procurement_type] = get_procurement_type(TranstechHelper.sanitize_xlsx_str(response[:load_description]))
    trip_attr[:creator_id] = user.id
    trip_attr[:updater_id] = user.id
    Rails.logger.info "Ford SOAP: - Trip attributes #{trip_attr} : PID : #{$$} : Trip Ref# - #{ref} ----> #{DateTime.now}"
    return trip_attr
  end

  def build_lrs_attributes(response, manifest)
    lrs_attr = []
    legs = response[:shipment_leg].is_a?(Array) ? response[:shipment_leg] : [response[:shipment_leg]]
    legs.group_by{|k,v| [k[:ship_from_location_code], k[:ship_to_location_code]]}.each do |fac_attr, ford_lr_attr|
      lr_attr = {}
      lr_attr[:weight] = TranstechHelper.sanitize_xlsx_str(ford_lr_attr.sum{|k| k[:scaled_weight].to_f})
      lr_attr[:weight_measure] = Request::KGS
      lr_attr[:volume] = TranstechHelper.sanitize_xlsx_str(ford_lr_attr.sum{|k| k[:volume].to_f})
      lr_attr[:volume_measure] = Request::CBM
      lr_attr[:ready_for_pickup_at] = [response[:load_scheduled_date_time], Time.now].max
      lr_attr[:provided_service_option_id] = manifest.try(:provided_service_option_id)
      lr_attr[:truck_category_id] = manifest.try(:truck_category_id)
      lr_attr[:shipper_id] = FordShipxIntegrator.ford_company.id
      lr_attr[:lr_contents_attributes] = ManifestImportHelper.get_product_attributes_for({product_id: "General", units: ford_lr_attr.sum{|k| k[:skids].to_f}}, FordShipxIntegrator.ford_company, nil, user)
      lr_attr[:created_through_message] = "Through Ford API"
      lr_attr[:should_generate_lr_number] = true
      lr_attr[:creator_id] = user.id
      lr_attr[:updater_id] = user.id

      _orig = get_facility(fac_attr.first)
      if _orig.present?
        lr_attr[:consignor_address_id] = _orig.id
        lr_attr[:consignor_company_id] = _orig.company_id
        lr_attr[:consignor_company_name] = _orig.company_name        
      end

      _dest = get_facility(fac_attr.last)
      if _dest.present?
        lr_attr[:consignee_address_id] = _dest.id
        lr_attr[:consignee_company_id] = _dest.company_id
        lr_attr[:consignee_company_name] = _dest.company_name
      end

      lr_attr[:ref2] = TranstechHelper.sanitize_xlsx_str(fac_attr.last) if _dest.code !=  TranstechHelper.sanitize_xlsx_str(fac_attr.last)
      lrs_attr << lr_attr
    end
    Rails.logger.info "Ford SOAP: - Lrs attributes #{lrs_attr} : PID : #{$$} : Trip Ref# - #{ref} ----> #{DateTime.now}"
    return lrs_attr
  end

  def build_manfiest_stop_attributes(response, lrs)
    manfiest_stop_attrs = []
    response[:stop].to_a.each do |ford_stop_attr|
      ms_attr = {}
      if ford_stop_attr[:drop_shipment_leg_id].present?
        des_lrs = lrs.select{|lr| lr.ref2 == ford_stop_attr[:shipping_location_code] }
        des_lrs = lrs.select{|lr| lr.consignee_address.try(:code) == ford_stop_attr[:shipping_location_code] } if des_lrs.blank?
        lr = des_lrs.first
        if lr.present?
          ms_attr[:facility_id] = lr.consignee_address_id
          ms_attr[:stop_area] = lr.area_and_city(:consignee)
          ms_attr[:stop_company] = lr.consignee_company_name
          ms_attr[:number_of_consignments] = des_lrs.size
          ms_attr[:transport_order_id] = lr.id if des_lrs.size == 1
          ms_attr[:stop_sequence] = [0, ford_stop_attr[:stop_sequence_number].to_i - 1].max
          ms_attr[:stop_type] = ManifestStop::DROP
          ms_attr[:lat] = ford_stop_attr[:address].try(:[], :latitude)
          ms_attr[:lng] = ford_stop_attr[:address].try(:[], :longitude)
          ms_attr[:vehicle_reached_eta] = get_datetime(ford_stop_attr[:last_computed_arrival_date_time])
          ms_attr[:vehicle_left_eta] = get_datetime(ford_stop_attr[:last_computed_departure_date_time])
          ms_attr[:is_predefined_stop] = false
        end
      elsif ford_stop_attr[:pick_shipment_leg_id].present?
        org_lrs = lrs.select{|lr| lr.consignor_address.try(:code) == ford_stop_attr[:shipping_location_code] }
        lr = org_lrs.first
        if lr.present?
          ms_attr[:facility_id] = lr.consignor_address_id
          ms_attr[:stop_area] = lr.area_and_city(:consignor)
          ms_attr[:stop_company] = lr.consignor_company_name
          ms_attr[:number_of_consignments] = org_lrs.size
          ms_attr[:transport_order_id] = lr.id if org_lrs.size == 1
          ms_attr[:stop_sequence] = [0, ford_stop_attr[:stop_sequence_number].to_i - 1].max
          ms_attr[:stop_type] = ManifestStop::PICKUP
          ms_attr[:lat] = ford_stop_attr[:address].try(:[], :latitude)
          ms_attr[:lng] = ford_stop_attr[:address].try(:[], :longitude)
          ms_attr[:vehicle_reached_eta] = get_datetime(ford_stop_attr[:last_computed_arrival_date_time])
          ms_attr[:vehicle_left_eta] = get_datetime(ford_stop_attr[:last_computed_departure_date_time])
          ms_attr[:is_predefined_stop] = false
        end
      end
      manfiest_stop_attrs << ms_attr if ms_attr.present?
    end
    return manfiest_stop_attrs
  end

  private
  def message
    _message = Nokogiri::XML::Builder.new do |xml|
                xml.send "cis:SystemLoadID", ref
              end.doc.root

    Rails.logger.info "Ford SOAP: Create Trip: send_request: #{Time.current} #{_message}"
    _message
  end

  def find_lane(response)
    origin_facility, destination_facility = find_lane_org_and_dest_facility(response)
    lanes = FordShipxIntegrator.operational_lanes(destination_facility.try(:coordinate))
    
    if is_longhaul?(origin_facility, destination_facility) # Long Haul or Plant Milk Run or Plant to PDS
      @lane = lanes.detect{|l| !l.origin_radius? && l.origin_facility.present? && l.origin_facility.try(:id) == origin_facility.try(:id)}
    else
      @lane = lanes.detect{|l| l.origin_radius? && l.is_facility_inside_origin_region?(origin_facility)}
    end
    raise ShipxException.new("Ford SOAP: Unable to find lane name #{origin_facility.try(:name)} to #{destination_facility.try(:name)}", self) if @lane.blank?
    Rails.logger.info "Ford SOAP: - Lane# #{@lane.id} - Lane #{@lane.name} : PID : #{$$} : Trip Ref# - #{ref} ----> #{DateTime.now}"
    @lane
  end

  def find_lane_org_and_dest_facility(response)
    codes = get_stop_codes(response)
    _org = get_facility(codes.first)
    raise ShipxException.new("Ford SOAP: Unable to determine Lane Origin by #{codes.first}", self) if _org.blank?
    _dest = get_facility(codes.last)
    raise ShipxException.new("Ford SOAP: Unable to determine Lane Destination by #{codes.last}", self) if _dest.blank?
    return [_org, _dest] # Origin may be first supplier or plant
  end

  def get_stop_codes(response)
    codes = response[:stop].to_a.sort_by{|attr| attr[:stop_sequence_number].to_i}
    codes.map{|attr| TranstechHelper.sanitize_xlsx_str(attr[:shipping_location_code].try(:split, '-').first)}.to_a.compact.uniq
  end

  def is_plant?(facility)
    facility.try(:facility_category).try(:name).to_s.downcase == FordShipxIntegrator::facility_category_name.downcase
  end

  def is_pdc?(facility)
    facility.try(:facility_category).try(:name).to_s.downcase == FordShipxIntegrator::pdc_category_name.downcase
  end

  def is_plant_or_pdc?(facility)
    is_plant?(facility) || is_pdc?(facility)
  end

  def is_longhaul?(orig_facility, dest_facility)
    orig_facility.present? && dest_facility.present? && (is_plant_or_pdc?(dest_facility) || is_plant_or_pdc?(orig_facility))
  end

  def get_procurement_type(notes)
    type = notes.to_s.split('-')[3]
    if is_longhaul?(@lane.origin_facility, @lane.destination_facility)
      type == "ROUND" ? FordShipxIntegrator::FORD_LONGHAUL_2WAY : FordShipxIntegrator::FORD_LONGHAUL_1WAY
    else
      type == "ROUND" ? FordShipxIntegrator::FORD_MILKRUN_2WAY : FordShipxIntegrator::FORD_MILKRUN_1WAY
    end
  end

  def get_datetime(datetime)
    return nil if datetime.blank?
    Time.parse(TranstechHelper.sanitize_xlsx_str(datetime.to_s))
  end 

  def get_facility(code, name=nil)
    return nil if code.blank? && name.blank?
    fs = facilities.select{|f| f.code.present? && f.code.try(:strip).try(:downcase) == TranstechHelper.sanitize_xlsx_str(code.downcase)}
    fs = facilities.select{|f| f.code.present? && f.code.try(:strip).try(:downcase) == TranstechHelper.sanitize_xlsx_str(code.downcase.split('-').first.to_s)} if fs.blank?
    fs = facilities.select{|f| f.name.try(:strip).try(:downcase) == TranstechHelper.sanitize_xlsx_str(name.try(:downcase))} if fs.blank?
    if fs.size == 1
      fs.last
    else
      raise ShipxException.new("Ford SOAP: Unable to find facility by Code: #{code}, Name: #{name}, Count: #{fs.size}", self)
    end
  end

  def facilities
    return @facilities if @facilities.present?
    company_ids = [FordShipxIntegrator.ford_company.id, FordShipxIntegrator.ford_company.customers.pluck(:id)].flatten.uniq.compact
    @facilities = Facility.where(company_id: company_ids).preload(:company)
  end

  def notify_lr_creation(lr)
    event = (lr.events.size == 1 ? lr.events.first : lr.events.detect{|e| e.event_type == Event::CREATED })
    raise ShipxException.new("Ford SOAP: Unable to find create event for Lr# #{lr.number}", self) if event.blank?
    fcs = [lr.serving_facility_at_origin, lr.serving_facility_at_destination].compact.uniq.select{|f| !f.is_primary? }
    grouped_emails = fcs.map(&:users).flatten.uniq.select{|u| u.notify_by_email? && ![321628].include?(u.id) }.map(&:email)
    return if grouped_emails.blank?
    grouped_emails << "25005744@mahindra.com"
    if SidekiqWorker.is_worker_active?(EmailNotifierWorker)
      Rails.logger.info("FordShipxIntegratorNew::ProcessTrips::CreateTrip-notify_lr_creation---EmailNotifierWorker---")
      EmailNotifierWorker.perform_async(event, EventNotificationSubscription::SERVICE_USER, grouped_emails)
    else
      Rails.logger.info("FordShipxIntegratorNew::ProcessTrips::CreateTrip-notify_lr_creation---delayed-job---")
      EmailNotifier.delay.send(:deliver_email, event, EventNotificationSubscription::SERVICE_USER, grouped_emails)
    end
    EventBaseNotifier.create_notification_audit(event, grouped_emails, EMAIL)
  end
 
  def create_trip_validate
    manifests = user.company.manifests.where(status: Manifest::ACTIVE, shipper_id: FordShipxIntegrator.ford_company.id, reference_number: ref)
    raise ShipxException.new("Ford SOAP: Create Trips Error Already created Trips: #{manifests.map{|m| {number: m.number, ref: m.reference_number}}}", self) if manifests.present?
  end
end

class FordShipxIntegrator::ProcessTrips::CancelTrip
  attr_accessor :ref, :user

  def initialize(ref, user)
    @ref, @user = ref, user
  end

  def cancel_trip
    @manifest = user.company.manifests.where(status: Manifest::ACTIVE, shipper_id: FordShipxIntegrator.ford_company.id, reference_number: ref).last
    return true if @manifest.blank? && user.company.manifests.where(status: Manifest::CLOSED, shipper_id: FordShipxIntegrator.ford_company.id).where("reference_number like ?", "#{ref}%").present?
    cancel_trip_validate
    Manifest.transaction do 
      @manifest.lrs.uncanceled.each{ |lr| lr.cancel!({reason_for_canceling: Lr.cancel_reason_other(user.company.shipx_customer.try(:id)), reason_for_canceling_additional_text: "Ford API send request to Cancel"})}
      @manifest.update_attributes(reference_number: "#{ref} - Cancelled (#{Time.now.strftime("%Y-%m-%d %H:%M:%S")})")
      @manifest.cancel!
    end
  end

  private

  def cancel_trip_validate
    raise ShipxException.new("Ford SOAP: Cancel Trips unable to find trip by reference: #{ref}", self) if @manifest.blank?
    raise ShipxException.new("Ford SOAP: Cancel Trips already Procured: #{@manifest.number}, #{ref}", self) if @manifest.challan.present?
    raise ShipxException.new("Ford SOAP: Cancel Trips is not valid to cancel: #{@manifest.number}, #{ref}", self) unless @manifest.cancelable?
    invalid_lrs = @manifest.lrs.uncanceled.select{|lr| !((lr.created? || lr.pickup_recorded?) && lr.requestable.blank?) }
    raise ShipxException.new("Ford SOAP: Cancel Trips, Unable to Cancel Lrs: #{invalid_lrs.map{|lr| {number: lr.number, ref1: lr.ref1, invoice_number: lr.invoice_number}}}", self) if invalid_lrs.present?
  end
end

class FordShipxIntegrator::GetEventMessage
  attr_reader :event, :is_plant

  def initialize(event, is_plant)
    @is_plant = is_plant
    @event = event
  end

  def message
    return nil unless event.present?
    return nil if can_event_skipped_for_milkrun?
    return nil if [Event::VEHICLE_LEFT, Event::VEHICLE_REACHED].include?(event.event_type) && first_stop_of_milkrun?
    return nil if event.event_type == Event::IN_TRANSIT && (next_stop.nil? || gate_in_recorded? )
    return nil if event.event_type == Event::VEHICLE_REACHED && event.event_location_facility_id.nil?

    if event.event_type == Event::DISPATCHED
      _message = Nokogiri::XML::Builder.new do |xml|
        xml.send "cis:ReferenceNumberUpdateData" do
          xml.send "cis:ReferenceNumberActionEnumVal", "AT_ADD"
          xml.send "cis:ReferenceNumberCategoryEnumVal", "RNC_LD_LEG"
          xml.send "cis:ReferenceNumberEntityKey", trip_ref_number
          xml.send "cis:ReferenceNumberTypeCode", "MANIFEST_NUM"
          xml.send "cis:ReferenceNumber", trip.number
        end
      end.doc.root
    elsif ( [Event::VEHICLE_LEFT, Event::CLOSED].include?(event.event_type) && !is_plant) || (event.event_type == Event::DELIVERED)
      _message = Nokogiri::XML::Builder.new do |xml|
        xml.send "cis:LoadStatusUpdateData" do
          xml.send "cis:SystemLoadID", trip_ref_number
          xml.send "cis:TrailerNumber", trailer_number
          xml.send "cis:StopArrivalDepartureData" do
            xml.send "cis:ShippingLocationCode", event_location_code
            xml.send "cis:DepartureDateTime", event_recorded_time
            xml.send "cis:DepartureEventCode", FordShipxIntegrator::DRIVER_CHECKOUT
            xml.send "cis:UpdateStatusFlag", FordShipxIntegrator::UPDATE_STATUS_FLAG
          end
        end
      end.doc.root
    elsif event.event_type == Event::IN_TRANSIT
      _message = Nokogiri::XML::Builder.new do |xml|
        xml.send "cis:StopUpdateProgressData" do
          xml.send "cis:CarrierCode", FordShipxIntegrator.carrier_code
          xml.send "cis:SystemLoadID", trip_ref_number
          xml.send "cis:ShippingLocationCode", event_location_code
          xml.send "cis:StopEvent" do
            xml.send "cis:EventCode", in_transit_event_code
            xml.send "cis:MovementDateTime", event_recorded_time
            xml.send "cis:EstimatedDateTimeAtStop", format_datetime(trip_eta)
            xml.send "cis:City", event_city
            xml.send "cis:Latitude", event.lat.to_d.truncate(4).to_f
            xml.send "cis:Longitude", event.lng.to_d.truncate(4).to_f
            xml.send "cis:EventText", distance_to_reach_next_stop
          end
        end
      end.doc.root
    elsif (event.event_type == Event::VEHICLE_REACHED && !is_plant) || (event.event_type == Event::REACHED_DESTINATION)
      _message = Nokogiri::XML::Builder.new do |xml|
        xml.send "cis:LoadStatusUpdateData" do
          xml.send "cis:SystemLoadID", trip_ref_number
          xml.send "cis:TrailerNumber", trailer_number
          xml.send "cis:StopArrivalDepartureData" do
            xml.send "cis:ShippingLocationCode", event_location_code
            xml.send "cis:ArrivalDateTime", event_recorded_time
            xml.send "cis:ArrivalEventCode", FordShipxIntegrator::DRIVER_CHECKIN
            xml.send "cis:UpdateStatusFlag", FordShipxIntegrator::UPDATE_STATUS_FLAG
          end
        end
      end.doc.root
    elsif [Event::CLOSED, Event::VEHICLE_REACHED, Event::VEHICLE_LEFT].include?(event.event_type) && is_plant
      _message = Nokogiri::XML::Builder.new do |xml|
        xml.send "cis:LoadUpdateProgressData" do
          xml.send "cis:CarrierCode", FordShipxIntegrator::carrier_code
          xml.send "cis:SystemLoadID", trip_ref_number
          xml.send "cis:SECInformation" do
            xml.send "cis:SECCode", gate_in_gate_out_event_code
            xml.send "cis:MovementDateTime", event_recorded_time
            xml.send "cis:ShippingLocationCode", event_location_code
          end
        end
      end.doc.root
    end
    Rails.logger.info "FORD SOAP API: Event Message #{event.event_type} send: #{Time.current} #{event.id} #{event.eventable.try(:number)} #{_message}"
    _message
  end

  def can_event_skipped_for_milkrun?
    is_milk_run? && ( [Event::DELIVERED, Event::IN_TRANSIT, Event::REACHED_DESTINATION].include?(event.event_type) )
  end

  def distance_to_reach_next_stop
    #TODO - either from GPS Vendor or through google API
    distance = fetch_time_and_distance.first.to_i/1000
    distance.to_s+"KMS"
  end

  def fetch_time_and_distance
    return [0,0] if (event.lat.nil? && event.lng.nil?) || next_stop.nil?
    _origin = [event.lat.to_f, event.lng.to_f]
    _destination = [next_stop.lat.to_f, next_stop.lng.to_f]
    gd = GoogleDirection.new(_origin, _destination, [], 6600)
    gdirections = gd.directions
    if gdirections.nil? || ["ZERO_RESULTS", "REQUEST_DENIED"].include?(gdirections[:status])
      Rails.logger.info("Ford SOAP: Google error - #{gdirections}")
      return [0, 0]
    end
    way_detail = gdirections[:trip_details].last
    [way_detail[:distance], way_detail[:duration]]
  end

  def gate_in_recorded?
    trip.lrs.map(&:events).flatten.select{|e| e.event_type == Event::REACHED_DESTINATION }.present?
  end

  def is_milk_run?
    return false unless trip.procurement_type.present?
    [FordShipxIntegrator::FORD_MILKRUN_1WAY, FordShipxIntegrator::FORD_MILKRUN_2WAY].include?(trip.procurement_type)
  end
    
  def is_long_haul?
    return false unless trip.procurement_type.present?
    [FordShipxIntegrator::FORD_LONGHAUL_1WAY, FordShipxIntegrator::FORD_LONGHAUL_2WAY].include?(trip.procurement_type)
  end
   
  def first_stop_of_milkrun?
    return false unless is_milk_run?
    event_location_f_ids = trip.events.where(event_type: [Event::VEHICLE_LEFT, Event::VEHICLE_REACHED]).map(&:event_location_facility_id)
    supplier_stop_f_ids= trip.manifest_stops.map(&:facility_id).select{|f_id| ![trip.lane.origin_facility_id, trip.lane.destination_facility_id].compact.uniq.include?(f_id)}
    (supplier_stop_f_ids & event_location_f_ids).blank?
  end

  def gate_in_gate_out_event_code
    event.event_type == Event::VEHICLE_REACHED ? FordShipxIntegrator::gate_in_code : FordShipxIntegrator::gate_out_code
  end

  def trip
    return @trip if @trip.present?
    @trip = event.eventable.is_a?(Lr) ? Manifest.find_by_number(event.eventable.delivery_trip_number) : event.eventable
  end

  def trip_ref_number
    trip.try(:reference_number).presence
  end

  def trailer_number
    trip.try(:vehicle_number)
  end

  def next_stop
    return @next_stop if @next_stop.present?
    vehicle_left_facility_codes = trip.events.where(event_type: Event::VEHICLE_LEFT).map(&:event_location_facility).map(&:code).flatten.uniq
    if is_long_haul?
      @next_stop = trip.manifest_stops.select{|ms| ms.drop? && ms.vehicle_reached_actual_time.blank? }.sort_by(&:stop_sequence).detect{|ms| ms.transport_order.present? ? !ms.transport_order.delivered? : !vehicle_left_facility_codes.include?(ms.facility.code) }
    elsif is_milk_run?
      @next_stop = trip.manifest_stops.sort_by(&:stop_sequence).detect{|ms| !vehicle_left_facility_codes.include?(ms.facility.code) }
    end
  end

  def update_eta
    Rails.logger.info("Ford SOAP: ETA updated for #{event.id} #{event.event_type}")
    trip.manifest_stops.select{|ms| ms.facility_id == event.event_location_facility_id }.each do |ms|
      ms.update_attributes!(vehicle_reached_actual_time: event.created_at) if event.event_type == Event::VEHICLE_REACHED
      ms.update_attributes!(vehicle_left_actual_time: event.created_at) if event.event_type == Event::VEHICLE_LEFT
    end
  end

  def event_location_code
    if event.event_type == Event::IN_TRANSIT
      if next_stop.present?
        if is_long_haul?
          next_stop.transport_order.try(:ref2).to_s.presence || next_stop.facility.try(:code)
        else
          next_stop.facility.try(:code)
        end
      else
        nil
      end
    else
      if is_long_haul? && [Event::DELIVERED, Event::REACHED_DESTINATION].include?(event.event_type)
        event.eventable.try(:ref2).presence || event.event_location_facility.try(:code) || event.eventable.try(:consignee_address).try(:code)
      else
        event.event_type == Event::CLOSED ? trip.lane.destination_facility.try(:code) : get_ford_facility_code
      end
    end
  end

  def get_ford_facility_code
    return event.event_location_facility.try(:code) if event.event_location_facility.try(:company_id) != 2
    matching_ford_fac_codes = FordShipxIntegrator.ford_company.facilities.where(inventory_facility_id: event.event_location_facility_id).map(&:code)
    return matching_ford_fac_codes.last if matching_ford_fac_codes.size == 1
    return event.event_location_facility.try(:code) if matching_ford_fac_codes.size == 0
    _codes = trip.planned_stops.where(service_provider_facility_id: event.event_location_facility_id).map{|ps| ps.facility.try(:code)}
    _codes = trip.visible_planned_stops.where(service_provider_facility_id: event.event_location_facility_id).map{|ps| ps.facility.try(:code) } if _codes.size > 1
    _codes.last
  end

  def event_recorded_time
    format_datetime(event.occurred_at)
  end

  def trip_eta
    return @trip_eta if @trip_eta.present?
    _time = fetch_time_and_distance.last.presence || 0
    _eta = format_datetime(event.created_at + _time.seconds)
    return _eta if next_stop.try(:vehicle_reached_eta).nil?
    @trip_eta = [_eta, next_stop.try(:vehicle_reached_eta)].max
  end

  def get_event_code_from_op_event
   last_event = trip.events.where(event_type: Event::OPERATIONAL).last
   last_event.present? ? last_event.description.split(" - ").first : nil
   #TODO - Change logic - if need to send only once not for all upcoming in-Trans event
  end

  def in_transit_event_code
    _cd = get_event_code_from_op_event.try(:downcase)
    event_code = case 
    when FordShipxIntegrator::AGA1_CODE.map(&:downcase).include?(_cd) then "AGA1"
    when FordShipxIntegrator::AGBG_CODE.map(&:downcase).include?(_cd) then "AGBG"
    when FordShipxIntegrator::AGC1_CODE.map(&:downcase).include?(_cd) then "AGC1"
    when FordShipxIntegrator::AGAO_CODE.map(&:downcase).include?(_cd) then "AGAO"
    when FordShipxIntegrator::AGC5_CODE.map(&:downcase).include?(_cd) then "AGC5"
    when FordShipxIntegrator::AGAF_CODE.map(&:downcase).include?(_cd) then "AGAF"
    when FordShipxIntegrator::AGAI_CODE.map(&:downcase).include?(_cd) then "AGAI"
    when FordShipxIntegrator::AGCA_CODE.map(&:downcase).include?(_cd) then "AGCA"
    when FordShipxIntegrator::AGBE_CODE.map(&:downcase).include?(_cd) then "AGBE"
    when FordShipxIntegrator::AGAH_CODE.map(&:downcase).include?(_cd) then "AGBH"
    end
    _code = event_code.presence || "RETA"
    #_code = event_code.presence || (Time.zone.parse(trip_eta.to_s) > Time.zone.parse(next_stop.try(:vehicle_reached_eta).to_s) ? "RETA" : nil)
    #generate_general_event if _code == "RETA"
    return _code
  end

  def generate_general_event
    emr_id = EventMasterRecord.where(name: Event::GENERAL, entity_type: "Manifest").last.try(:id)
    return if emr_id.nil?                                                                                                                             
    trip.events.new(event_type: Event::GENERAL,
               description: "ETA changed from #{ format_datetime( next_stop.try(:vehicle_reached_eta).to_s ) } to #{format_datetime(trip_eta.to_s) }",
               event_master_record_id: emr_id)
  end

  def event_city
    city_state = event.event_location.to_s.gsub(/[0-9]{6,6}/, "").split(",").map(&:strip).compact.reject{|s| ["in", "india"].include?(s.downcase) || s.match(/^\s*$/)}[-2..-1].try(:join, ", ")
    city_state.presence || event.event_location.to_s
  end

  def format_datetime(datetime)
    return "" unless datetime.present? && datetime.respond_to?(:strftime)
    datetime.strftime("%Y-%m-%dT%H:%M:%S")
  end
end

class FordShipxIntegrator::ResponseHandler
  attr_accessor :action, :message

  def initialize(action, message)
    @action, @message = action, message
  end

  def get_response
    begin
      @response = FordShipxIntegrator.client.call(action, message: message.to_s)
    rescue => e
      raise ShipxException.new("Ford SOAP: #{action} Error #{ErrorHandler.new(e).log}", self)
    end

    if @response.blank? || !is_valid?
      Rails.logger.error "Ford SOAP: Response for #{action} : PID : #{$$} : Response Body - #{response_body} ----> #{DateTime.now}"
      raise ShipxException.new("Ford SOAP: #{action} Error: #{error_message}", self)
    else
      Rails.logger.info "Ford SOAP: Response for #{action} : PID : #{$$} : Response Body - #{response_body} ----> #{DateTime.now}"
    end
    return response_body
  end

  private

  def response_body
    return {} if @response.blank? || action.blank? || @response.body.blank?
    @response.body["#{action}_response".to_sym]
  end

  def response_header
    response_body.try(:[], :response_header)
  end

  def is_valid?
    response_header.try(:[], :completed_successfully).present?
  end

  def error_message
    response_header.try(:[], :error).try(:[], :user_message).presence || "Blank Response"
  end
end

class FordShipxIntegrator::ResponseHandler::ErrorHandler
  attr_reader :fault

  def initialize(fault)
    @fault = fault
    log
  end

  def log
    Rails.logger.error(fault.backtrace)
    Rails.logger.error "Ford SOAP: error: #{Time.current} #{code} #{fault}"
  end

  def soap_fault?
    fault.is_a?(Savon::SOAPFault)
  end

  def code
    soap_fault? ? fault.http.code : "non-SOAP"
  end
end

class FordShipxIntegrator::FordLogger
  def write_event_log(event_id)
    event    = Event.find_by_id(event_id)
    return if event.blank?

    trip   = event.eventable.is_a?(Manifest) ? event.eventable : event.eventable.manifests.last
    _file_path  = "/tmp/ford_integrator_success_log#{Date.today.strftime('%d_%b_%Y')}.csv"

    unless File.exist?(_file_path)
      _file = File.open(_file_path, "w")
      _file.puts ["Trip#", "Trip Reference Number", "Event Type", "Event Location", "Event Latitude", "Event Longitude", "Reported By", "Event Description", "Event ID", "Event Occurred at"].join("|")
    end

    _file = File.open(_file_path, "w")
    _file.puts [trip&.number, trip&.reference_number, event.event_type, event.event_location, event.lat.to_f, event.lng.to_f, event.reported_by, event.description, event.id, event.occurred_at].join("|")
    File.close(_file_path)
  end
end

