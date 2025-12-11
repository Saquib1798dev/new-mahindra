class Integration::TripsController < Integration::IntegrationsController
  before_action :authenticate_api_user
  before_action :get_driver, only: [:for_driver, :end_tracking, :dispatch_trip]
  #ssl_required :find, :confirm, :detail, :close
  before_action :only => [:find, :find_all_active_trips_for_driver, :detail, :detail2, :for_driver, :metadata, :secondary_customer_facilities_for_shippers ,:consignment_details] {|c| c.api_authorize_filter(:execute_trip_view_apis) }
  before_action :only => [:confirm, :close, :end_tracking, :dispatch_trip ] {|c| c.api_authorize_filter(:execute_trip_manage_apis) }
  before_action :only => [:create_lr ] {|c| c.api_authorize_filter(:execute_consignment_manage_apis) }
  #older version code
  #before_filter :only => [:find, :find_all_active_trips_for_driver, :detail, :detail2, :for_driver, :metadata, :secondary_customer_facilities_for_shippers ,:consignment_details] {|c| c.api_authorize_filter(:execute_trip_view_apis) }
  #before_filter :only => [:confirm, :close, :end_tracking, :dispatch_trip ] {|c| c.api_authorize_filter(:execute_trip_manage_apis) }
  #before_filter :only => [:create_lr ] {|c| c.api_authorize_filter(:execute_consignment_manage_apis) }
  before_action :get_service_provider, only: [:create_trips]
  before_action :set_default_format, only: [:create_trips]
  EVENT_STATUSES = ["create_trip","get_trip_details","assign_vehicle_driver","assign_consignment_invoice", "collective_create_trips", "assign_invoice_without_product_validation"]
  MATERIAL_INDENT= "Material Indent"

  def find
    if params[:version].present? && params[:version] == "2"
      findv2
      return
    end
    identifier = params[:trip][:identifier]
    manifest =  @current_user.find_manifest_by_identifier(identifier) if identifier.present?
    validate_manifest(manifest, false)

    manifest_methods = [:number, :vehicle_no, :description, :number_of_packages_to_deliver, :number_of_consignments_to_deliver]
    respond_to do |format|
      format.xml  { render :xml => manifest.to_xml(only: [:id], methods: manifest_methods, root: :trip) }
      format.json { render :json => manifest.as_json(only: [:id], methods: manifest_methods, root: :trip) }
    end
  end

  def create_trips
    ## ManifestsController/create method
    indifferent_params = params.with_indifferent_access
    
    event_action = indifferent_params[:event_action]&.downcase

    Rails.logger.info("Kuber event_action  #{event_action.inspect}")
    Rails.logger.info("Kuber indifferent_params  #{indifferent_params.inspect}")

    unless EVENT_STATUSES.include?(event_action)
      return render_error(message: "Please select a correct event_action")
    end

    if event_action == "create_trip"
      @trip = map_trip_data(indifferent_params)

      Rails.logger.info("Kuber Trip:  #{@trip.inspect}")

      @challan = map_challan_data(@trip) if @trip.present?

      Rails.logger.info("Kuber Challan:  #{@challan.inspect}")

      @lr = map_lr_data(@trip, indifferent_params) if @trip.present?
      Rails.logger.info("Kuber LR:  #{@lr.inspect}")
      ### Assign BA in Create Trip API
      if indifferent_params[:challan].present?
        ba_result = assign_ba(indifferent_params)
        Rails.logger.info("Assign ba: #{ba_result.inspect}")
        if (ba_result.eql?(false)) && indifferent_params[:challan].present?
          render_error(message: "Could not add BA details. Invalid/Blank challan.") and return
        elsif ba_result.is_a?(String)
          render_error(message: "Error on BA selection: #{ba_result}") 
        end
        ### Assign Vehicle/Driver in Create Trip API
       @vehicle_driver_result =  create_trip_assign_vehicle_driver(indifferent_params) if ba_result.eql?(true)
       @parsed_response = JSON.parse(@vehicle_driver_result.first) unless [true, false].include?(@vehicle_driver_result)
      end
      render_trip_challan_lr_response(@trip) if (@trip.present? and @lr.present?) and (ba_result.eql?(true) or ba_result.nil? or ba_result.class != String) and (@vehicle_driver_result.eql?(true) or @vehicle_driver_result.class != String and (@parsed_response.nil? ))
    elsif
      event_action == "get_trip_details"
      @trip = Manifest.where(number: indifferent_params[:trip_number]).last
      if @trip.present?
        render_trip_challan_lr_response(@trip)
      else
        render_error(message: "Please provide valid trip number!") and return
      end
    elsif
      event_action == "assign_vehicle_driver"
        assign_vehicle_driver
    elsif 
      event_action == "assign_consignment_invoice"
        assign_consignment_invoice
    elsif event_action == "collective_create_trips"
      process_trip_creation_with_transaction(indifferent_params)
    elsif event_action == "assign_invoice_without_product_validation"
      assign_invoice_without_product_validation
    end
  end

  def listing_lane
    @service_provider = current_user.try(:employed_by)
    Rails.logger.info("Kuber2 listing_lane service_provider: #{@service_provider&.inspect}")
    @lanes = @service_provider.lanes_for(@filter_type)
    Rails.logger.info("Kuber2 listing_lane lanes: #{@lanes&.inspect}")
    if @lanes.present?
      render json: { status: "success", data: @lanes }, status: :ok
    else
      render json: { status: "error", message: "Lanes not found" }, status: :not_found
    end
    rescue ActiveRecord::RecordNotFound => e
      render json: { status: "error", message: message }, status: status
    rescue StandardError => e
      render json: { status: "An error occurred", message: message }, status: internal_server_error
  end

  def findv2
    identifier = params[:trip][:identifier]
    is_branch_user = !current_user.is_driver && current_user.has_privilege?(:can_manage_trip_list)
    manifests = identifier.present? || current_user.is_driver || is_branch_user ? current_user.find_manifests_by_identifier_v2(identifier, is_branch_user) : []
 
    manifests_methods = [:number, :vehicle_no, :description, :number_of_packages_to_deliver, :number_of_consignments_to_deliver, :number_of_consignments_to_pickup, :manifest_date, :pickup?, :delivery?, :outsourced_delivery?]
    
    lr_methods = [:consignor_company_name, :consignor_name, :consignor_address_line1, :consignor_address_line2, :consignor_city, :consignor_state, :consignor_pin, :consignor_phone, :consignor_facility_code]
    lr_methods += [:last_active_manifest_lr_purpose, :last_active_manifest_lr_status]
    
    respond_to do |format|
     format.xml { render xml: manifests.to_xml(only: [:id], methods: manifests_methods, root: :trips, include: { added_lrs: { only:[:id, :number, :state], methods:  lr_methods } }) }
     format.json { render json: {trips: manifests.as_json(only: [:id], methods: manifests_methods, root: :trip, include: { added_lrs: { only: [:id, :number, :state], methods:  lr_methods } }) } }
    end
    
  end

  def find_all_active_trips_for_driver
    
    unless @current_user.subscribed_drivers.blank?
      manifests = @current_user.all_active_dispatched_manifests 

      manifest_methods = [:number, :vehicle_no, :description, :number_of_packages_to_deliver, :number_of_consignments_to_deliver]
      if manifests.present? && manifests.size == 1
          manifest = manifests.first
          validate_manifest(manifest,false)
          respond_to do |format|
              format.xml  { render :xml => manifest.to_xml(only: [:id], methods: manifest_methods, root: :trip) }
              format.json { render :json => manifest.as_json(only: [:id], methods: manifest_methods, root: :trip) }
          end
      else
        if manifests.blank?
          respond_to do |format|
            format.json { render json: {message: "No active dispatched trips for user. "} }
          end
      
        else 
          respond_to do |format|
            format.json { render json: {message: "More than one active trip found. "} }
          end
        end
      end
    else
     
     respond_to do |format|
        format.json { render json: {message: "#{@current_user.try(:name).to_s} is not a driver user. "}}
      end
    end

  end

  def confirm
    manifest = get_manifest(params[:id], false, false, params[:version])
    raise APIError.new(message: "Could not confirm trip", status: APIError::RecordInvalid, code: "API00006") unless manifest&.delivery_assign!(@current_user.id)
    manifest.save_device_token!(params[:device_token]) if params[:device_token].present?
    respond_to do |format|
      format.xml  { render xml: details_xml(manifest, params[:version]) }
      format.json { render json: details_json(manifest, params[:version]) }
    end
  end

  def detail
    only_confirmed = !["y", "true"].include?(params[:unconfirmed].to_s.downcase)
    manifest = get_manifest(params[:id], only_confirmed, false, params[:version])
    raise APIError.new(message: "Manifest not available", status: APIError::RecordInvalid, code: "API00006") if !manifest.present? and params[:version] == "2"
    respond_to do |format|
      format.xml  { render xml: details_xml(manifest, params[:version]) }
      format.json { render json: details_json(manifest, params[:version]) }
    end
  end

  def consignment_details 
    manifest =  get_manifest(params[:id], true, false, params[:version])
    consignment = manifest.added_lrs.where(id: params[:lr_id]) if manifest.present?
    raise APIError.new(message: "Lr not available", status: APIError::RecordInvalid, code: "API00006") if consignment.blank?
    respond_to do |format|
      format.xml {render xml: consignment_xml(consignment, params[:version])}
      format.json {render json: consignment_json(consignment, params[:version])}
    end
  end

  def detail2
    manifest = current_company.manifests.find_by_id(params[:id])
    raise APIError.new(message: "Invalid trip", status: APIError::RecordInvalid, code: "API00050") if manifest.blank?
    respond_to do |format|
      format.xml  { render xml: details2_xml(manifest) }
      format.json  { render json: TranstechHelper.convert_xml_to_json(details2_xml(manifest)) }
    end
  end

  def get_ils_json
    Rails.logger.info("ILS params: #{params[:id]}")
    Rails.logger.info("ILS params company: #{current_company.inspect}")
    manifest = current_company.manifests.where(id: params[:id]).first
    Rails.logger.info("ILS manifest in get_ils_json1 :  #{manifest.inspect}")
    manifest = Lr.find_by_id(params[:id]) unless manifest.present?
    Rails.logger.info("ILS manifest in get_ils_json :  #{manifest.inspect}")
    raise APIError.new(message: "Invalid trip", status: APIError::RecordInvalid, code: "API00050") if manifest.blank?
    ils_xml = Manifest.new.ils_details2_xml(manifest)
    respond_to do |format|
      format.xml  { render xml: ils_xml }
      format.json  { render json: TranstechHelper.convert_xml_to_json(ils_xml) }
    end
  end

  def close
    only_confirmed = !["y", "true"].include?(params[:unconfirmed].to_s.downcase)
    manifest = get_manifest(params[:id], only_confirmed, include_closed=true, params[:version])
    manifest.complete_trip!(manifest.final_destination_facility, @current_user) unless manifest.closed?
    manifest.delete_device_token!(params[:device_token]) if params[:device_token].present?
    respond_to do |format|
      format.xml  { render :xml => manifest.to_xml(only: [:id, :number], root: :trip) }
      format.json { render :json => manifest.as_json(only: [:id, :number], root: :trip) }
    end
  end

  def for_driver
    respond_to do |format|
      format.json { render json: get_trips(@driver).as_json }
      format.xml  { render xml: get_trips(@driver).to_xml }
    end
  end

  def end_tracking
    challan = Challan.where(id: params[:id]).where('driver1_id = ? or driver2_id = ?', @driver.id, @driver.id).first if params[:id].present?
    raise APIError.new(message: "No trip found", status: APIError::RecordInvalid, code: "API00040") if challan.blank?

    challan.close_driver_tracking_status_records!

    respond_to do |format|
      format.xml  { render :xml => challan.to_xml(only: [:id, :number]) }
      format.json { render :json => challan.as_json(only: [:id, :number]) }
    end
  end

  def dispatch_trip
    challan = Challan.where(id: params[:id]).where('driver1_id = ? or driver2_id = ?', @driver.id, @driver.id).first if params[:id].present?
    raise APIError.new(message: "No trip found", status: APIError::RecordInvalid, code: "API00040") if challan.blank?
     requestable = challan.requestable_for_billing
     if requestable.is_a?(Manifest)
      dispatch_manifest(requestable, challan)
    elsif requestable.is_a?(Lr)
      dispatch_lr(requestable, challan)
    else
      raise APIError.new(message: "Can't dispatch", status: APIError::RecordInvalid, code: "API00002")
    end
  end

  def metadata
    manifest = current_company.manifests.find_by_id(params[:id])
    raise APIError.new(message: "No trip found", status: APIError::RecordInvalid, code: "API00040") if manifest.blank?
    retrn = {id: manifest.id, number: manifest.number, shippers: []}
    if manifest.pickup?
      if manifest.can_add_new_pickup_consignments
        shipper_ids = manifest.lane.shipper_ids_for_lane(current_user)
      else
        shipper_ids = manifest.lr_shipper_ids if manifest.lrs.present?
      end
      service_provider_products = (manifest.service_provider_products.presence || []).select{|p| p.active?}.map{|p| {id: p.id, name: p.display_name, unit_type: p.unit_type}}
      retrn[:shippers] = Shipper.preload(facilities: :company).preload(:products).where(id: shipper_ids).limit(150).map{|s| { id: s.id,
                                                                                                                              name: s.name_with_code,
                                                                                                                              driver_app_label_print_template: s.driver_app_label_print_template,
                                                                                                                              facilities: s.facilities.select{|b| b.is_ship_from_address? || b.is_ship_to_address?}.map{|b| {id: b.id, name: b.full_name, ship_from_address: b.is_ship_from_address, ship_to_address: b.is_ship_to_address, city: b.city, state: b.state, code: b.code, pincode: b.pin} }, eway_process_required: s.eway_process_required?, products: s.products.select{|p| p.active?}.map{|p| {id: p.id, name: p.display_name, unit_type: p.unit_type}} } } if shipper_ids.present?
      retrn[:service_provider_products] = service_provider_products
    end
    retrn[:provided_service_options] = manifest.lane.provided_service_options.preload({service_option: {service: :special_services}}).reject{|pso| pso.is_full_load_service? || pso.is_disabled? }.map{|pso| {provided_service_option_id: pso.id, name: pso.name, special_services: pso.special_service_names}}
    retrn[:weight_measures] = Quote::ROAD_WEIGHT_MEASURES
    retrn[:default_weight_measure] = current_company.default_weight_measure
    retrn[:product_dimension_unit] = manifest.product_dimension_unit
    retrn[:product_dimension_mandatory] =  manifest.product_dimension_mandatory
    retrn[:can_change_payment_mode_for_draft_and_copied_consignments] = manifest.can_change_payment_mode_for_draft_and_copied_consignments
    retrn[:can_enter_payment_mode_for_new_consignments] = manifest.can_enter_payment_mode_for_new_consignments
    retrn[:payment_mode] = Lr::PAYMENT_MODE - [Lr::FOC]
    retrn[:uoms] = ConsignmentContent::ROAD_DIMENSIONAL_UOM_TYPES
    default_pickup_branch = current_user&.default_pickup_branch(manifest&.lane)
    retrn[:default_pickup_branch_code] = default_pickup_branch&.code
    retrn[:default_pickup_branch_name] = default_pickup_branch&.name
    retrn[:default_pickup_branch_id] = default_pickup_branch&.id
    retrn[:default_pickup_branch_city] = default_pickup_branch&.city
    respond_to do |format|
      format.xml { render xml: retrn.to_xml(root: :trip) }
      format.json { render json: {trip: retrn.as_json } }
    end
  end

  def secondary_customer_facilities_for_shippers

    manifest = current_company.manifests.find_by_id(params[:id])
    raise APIError.new(message: "No trip found", status: APIError::RecordInvalid, code: "API00040") if manifest.blank?
    retrn = {id: manifest.id, number: manifest.number, shipper_with_secondary_customer_facilities: []}
    if manifest.pickup? 
      shipper_ids = manifest.draft_consignments_shipper_ids
      retrn[:shipper_with_secondary_customer_facilities] = Shipper.includes(customer_facilities: :company).where(id: shipper_ids).limit(150).map{|s| {shipper_id: s.id, shipper_name: s.name_with_code, secondary_customer_facilities: s.customer_facilities.preload(:company).where(:is_ship_to_address => true).limit(100).map{|f| { id: f.id, ship_to_address: f.is_ship_to_address, ship_from_address: f.is_ship_from_address,  name: f.full_name, code: f.code, city: f.city, state: f.state, pincode: f.pin }}} if s.customer_facilities.present? }.compact.uniq if shipper_ids.present?
    end
    respond_to do |format|
      format.xml { render xml: retrn.to_xml(root: :trip) }
      format.json { render json: {trip: retrn.as_json } }
    end
  end

  def create_lr
    manifest = current_company.manifests.find_by_id(params[:id])
    raise APIError.new(message: "No trip found or consignment cannot be added to trip",  status: APIError::RecordInvalid, code: "API00040") if manifest.blank? || !manifest&.allow_lr_creation?
    from_lr = Lr.where(id: params[:from_lr_id] ).where("shipper_id = ? OR service_provider_id = ? OR consignor_company_id = ? OR consignee_company_id = ?", current_company_id, current_company_id, current_company_id, current_company_id).last if params[:from_lr_id].present?
    raise APIError.new(message: "Could not find Lr to copy information from", status: APIError::RecordInvalid, code: "API00040") if params[:from_lr_id].present? && ( !from_lr.present? || !from_lr.manifest_ids.include?(manifest.id) )
    raise APIError.new(message: "Invalid API Input", status: APIError::RecordInvalid, code: "API00040") unless params[:lr].present?
    params_lr = params[:lr]
    consignment_contents =  params_lr.delete(:consignment_contents)
    consignment_invoices = params_lr.delete(:consignment_invoices)
    consignment_type = params_lr.delete(:consignment_type) if params_lr[:consignment_type].present?
    consignment_risk = params_lr.delete(:risk) if params_lr[:risk].present?
    special_services = params_lr.delete(:special_services)
    lr = from_lr.present? ? from_lr.dup : current_company.lrs.build(params_lr)
    if from_lr.present?
      [:number, :consignee_address_id, :consignee_company_id, :consignee_name, :consignee_company_name, :consignee_pin, :ref_1, :weight, :unit, :provided_service_option_id, :consignee_address_line1].each do |k| 
        lr.send("#{k}=", params_lr[k]) if params_lr[k].present?
      end
      unless consignment_contents.present?
        from_lr.display_lr_contents.each{ |lc| lr.lr_contents.new( {product_id: lc.product_id, product_name: lc.product_name, unit_type: lc.unit_type, length: lc.length, width: lc.width, height: lc.height, weight_input: lc.weight_input, weight_measure: lc.weight_measure, uom: lc.uom, units: lc.units }) }
      end
      lr.consignment_invoice=[]
    end

    if consignment_contents.present?
      consignment_contents.each{|lc| lr.lr_contents.new({product_id: lc[:product_id], product_name: lc[:product_name], unit_type: lc[:unit_type], length: lc[:length], width: lc[:width], height: lc[:height], weight_input: lc[:weight_input], weight_measure: lc[:weight_measure], uom: lc[:uom], units: lc[:units] }) }
    end

    if special_services.present?
      special_services = [special_services].flatten.uniq
      eligible_ss = lr.provided_service_option&.special_services.presence || []
      raise APIError.new(message: "Invalid special service(s)", status: APIError::RecordInvalid, code:"API0080") if (special_services - eligible_ss.map(&:name)).present?
      special_services.each do |ss_name|
        ss = eligible_ss.detect { |ess| ess.name == ss_name }
        lr.special_service_lines.build(special_service_id: ss.id) if ss.present?
      end
      is_cod = special_services.include?(SpecialService::COD_SPECIAL_SERVICE)
    end

    if consignment_invoices.present?
      consignment_invoices.each do |ci|
        ci[:cod_amount] = ci[:invoice_value] if ci[:cod_amount].to_f == 0 && is_cod
        lr.consignment_invoice.new(invoice_number: ci[:invoice_number],
                                   invoice_value: ci[:invoice_value],
                                   invoice_date: ci[:invoice_date],
                                   cod_amount: ci[:cod_amount],
                                   eway_bill_number: ci[:eway_bill_number],
                                   eway_bill_expiry_date: ci[:eway_bill_expiry_date])
      end
    end
    if lr.consignor_address_id.blank? && lr.consignor_pin.present? && lr.consignor_city.blank? && lr.consignor_state.blank?
       lr.consignor_city, lr.consignor_state = PinCode.get_city_state_for(lr.consignor_pin)
       raise APIError.new(message: "Unable to find consignor city and state with pincode", status: APIError::RecordInvalid, code: "API00040") if lr.consignor_city.blank? || lr.consignor_state.blank?
    end
    if lr.consignee_address_id.blank? && lr.consignee_pin.present? && lr.consignee_city.blank? && lr.consignee_state.blank?
       lr.consignee_city, lr.consignee_state = PinCode.get_city_state_for(lr.consignee_pin)
       raise APIError.new(message: "Unable to find consignee city and state with pincode", status: APIError::RecordInvalid, code: "API00040") if lr.consignee_city.blank? || lr.consignee_state.blank?
    end
    if lr.consignor_address_id.present? && lr.consignor_company_id.blank?
      consignor_facility_company_id = Facility.find_by_id(lr.consignor_address_id)&.company_id
      lr.consignor_company_id =  consignor_facility_company_id if [current_company_id, current_company.primary_customer_ids, current_company.secondary_customer_ids].flatten.include?(consignor_facility_company_id)
      raise APIError.new(message: "Unable to create consignor address", status: APIError::RecordInvalid, code:"API0040") unless lr.consignor_company_id.present?
    end
    if lr.consignee_address_id.present? && lr.consignee_company_id.blank?
      consignee_facility_company_id = Facility.find_by_id(lr.consignee_address_id)&.company_id
      lr.consignee_company_id = consignee_facility_company_id if [current_company_id, current_company.primary_customer_ids, current_company.secondary_customer_ids, lr&.shipper&.secondary_customer_ids].flatten.include?(consignee_facility_company_id)
      raise APIError.new(message: "Unable to create consignee address", status: APIError::RecordInvalid, code:"API0040") unless lr.consignee_company_id.present?
    end
    should_gen_lr_number = ((manifest&.lr_number_generation_type&.downcase == Lr::LR_NUMBER_GENERATION_TYPE_SYSTEM.downcase || manifest&.lr_number_generation_type&.downcase == Lr::LR_NUMBER_GENERATION_TYPE_BOTH.downcase) && params_lr[:number].blank?) ? true : false
    lr.assign_attributes(:should_generate_lr_number => should_gen_lr_number)
    lr.is_drop_to_door = true unless params_lr[:is_drop_to_door].to_s.present?
    lr.is_pickup_from_door = true unless params_lr[:is_pickup_from_door].to_s.present?
    lr.number_generated_from_lr_range_id = params_lr[:number_generated_from_lr_range_id] if params_lr[:number_generated_from_lr_range_id].present?


    begin
      Lr.transaction do
        lr.create_or_update_transport_order_extension!({consignment_type: consignment_type, risk_at: consignment_risk.to_s.downcase}) if consignment_type.present? || consignment_risk.present?
        lr.save!
        manifest.add_lrs([lr.id], manifest.origin_facility)
      end
      lr.reload
      respond_to do |format|
        format.xml { render xml: create_lr_response_xml(lr) }
        format.json { render json: create_lr_response_json(lr) }
      end
    rescue Exception => e
      raise APIError.new(message: "#{e.to_s}", status: APIError::RecordInvalid, code: "API00040")
    end
  end

  private

  def map_trip_data(params)
    ### Manifestscontroller Create method for Refrence this code
    params = params.with_indifferent_access

    validation_errors = validate_trip_required_fields(params)
    # validation_errors.map! do |error|
    #   error == "Couldn't find Manifest without an ID" ? "Reference has already been present" : error
    # end
    Rails.logger.info("Kuber Trip validation_errors:  #{validation_errors.inspect}")
    if validation_errors.any?
      render_error(message: "Trip validation failed: #{validation_errors.join(', ')}") and return
    end
    @lane = create_lane_if_not_provide(params) if params[:trip][:lane_id].to_i.zero?
    params[:trip][:lane_id] = @lane.id  if @lane.present?
    params[:number_of_trip] = params[:trip][:number_of_trip].to_i.presence || 1
    params[:procurement_type] = params[:trip][:procurement_type]
    params[:trip].delete(:number_of_trip)
    trip_ids = []
    Rails.logger.info("Kuber Trip params:  #{params.inspect}")
    begin
      params[:number_of_trip].times do |i|
        @trips = @service_provider.manifests.create(params[:trip])
        trip_ids << @trips.id
      end
    rescue ActiveRecord::RecordInvalid => e
      Rails.logger.info "Kuber failed Issue params #{e.record.errors.full_messages.inspect}"
      invalid_record = e.record
      errors = invalid_record.errors.full_messages
      return { success: false, errors: e.record.errors.full_messages }
      # render_error(message: "Trip validation failed: #{errors.join(', ')}") and return
    end
    @trips.reload
    return @trips
  end

  def create_lane_if_not_provide(params)  ## 95105 QA -1657
    if params[:trip][:lane_id].to_i.zero?
      @lane = @service_provider.lanes.build(:enroute_location_type => Lane::NO_ENROUTE_LOCATION)
      @lane.build_lane_services(@service_provider)
      origin_facility_id = params[:trip][:origin_facility_id].try(:to_i)
      final_destination_facility_id = params[:trip][:final_destination_facility_id].try(:to_i)
      origin_coordinate = Coordinate.where("coordinatable_id = ? AND coordinatable_type = ?", origin_facility_id, "Facility").try(:last)
      dest_coordinate = Coordinate.where("coordinatable_id = ? AND coordinatable_type = ?", final_destination_facility_id, "Facility").try(:last)
      service_option = @lane.all_service_option_list.find { |option| option[0] == "FTL-Normal" }
      ftl_normal_id = service_option ? service_option[1] : nil
      shipper_id = params[:lrs]&.first&.dig(:shipper_id) #I1397
      @lane.origin_coordinate_id = origin_coordinate.try(:id)
      @lane.destination_coordinate_id = dest_coordinate.try(:id)
      @lane.origin_region_radius = nil
      @lane.is_service_lane = true
      @lane.is_operation_lane = true #I1397
      @lane.is_contract_lane = true
      @lane.shipper_id = shipper_id #I1397
      @lane.consider_permit_hold = ""
      @lane.consider_draft_lr = "N"
      @lane.default_trip_service_id = ftl_normal_id ### FTL normal
      @lane.enroute_location_type = Lane::NO_ENROUTE_LOCATION
      @lane.company_group_id = nil
      @lane.is_pickup_lane = false
      @lane.is_feeder_lane = false
      @lane.is_delivery_lane = true
      @lane.is_line_haul_lane = false
      @lane.creator_company_id = current_company.id
      # NoMethodError Exception: undefined method +' for nil:NilClass commented the below code and add new code @lane.name
      # @lane.name = "#{origin_coordinate.try(:facility).try(:name)+ "-" +dest_coordinate.try(:facility).try(:name)}"
      @lane.name = "#{origin_coordinate&.facility&.name.to_s} - #{dest_coordinate&.facility&.name.to_s}"
      @lane.save
    end
    return @lane
  end

  def map_challan_data(trip)
    ### ChallansController new_challan_now method for Refrence this code
    @requestable = trip
    @trip = trip
    Rails.logger.info("Kuber Trip for challan:  #{@requestable.inspect}")
    if @requestable.is_a?(Manifest) || @requestable.is_a?(Lr)
      @procurement_request = @requestable.procurement_request
    elsif @requestable.is_a?(Quote)
      @procurement_request = @requestable.procurement_requests.compact.uniq
      @manifest = Manifest.find_by_id(params[:trip_id].to_i) if params[:trip_id].present?
      @procurement_request = @manifest.present? ? @procurement_request.last : @procurement_request.first
    elsif @requestable.is_a?(VehicleOrder)
      @procurement_request = @requestable.procurement_request
    end
    if @procurement_request.try(:requires_reprocurement?) && !@manifest.present?
      @procurement_request.destroy
      @procurement_request = nil
      @requestable.reload
    end
    @procurement_request = @requestable.build_new_procurement_request if @procurement_request.blank?
    @procurement_request.can_request_create_responses = false
    @procurement_request.current_user = current_user
    @procurement_request.status = Quote::PROCESSED
    @procurement_request.is_full_load = true

    Rails.logger.info("Kuber procurement_request for challan:  #{@procurement_request.inspect}")
 
    @procurement_request.save  ### Save Quote


    if @procurement_request.is_a?(Quote) &&  @procurement_request.permissions.blank?
      @procurement_request.initialize_permissions
      @procurement_request.permissions.map(&:save)          
    end

    @document = @procurement_request.is_full_load? ? current_company.challans.new : current_company.outgoing_lrs.new
    @document.service_provider_id = @service_provider.id
    # @document.save ### Save Challan
      if @procurement_request.try(:requestable).is_a?(Quote)
        @document.request_id = @procurement_request.id
        @document.all_documents_for_quote_created = @procurement_request.requestable.last_document_for_request?
      end
    @document.build_transport_order_extension.save  ###
    @trip.update_attributes!(from_challan_id: @document.id)
    # @procurement_request.save
    @document.request_id = @procurement_request.id
    Rails.logger.info("Kuber document for challan:  #{@document.inspect}")
    @document.save
    ## Save TransportOrderExtension
    return @document
  end

  def map_lr_data(trip, params)
    @manifest = trip
    params[:lrs] = params[:lrs].sort_by { |lr| lr["sequence"].to_i }
    @trip.update_attributes(expected_count: params[:lrs].count)
    params[:lrs].each do |lr|
      lr.except!("sequence") if lr.include?("sequence")
      lr_params = lr
      validation_errors = validate_lr_required_fields(lr_params)
      if validation_errors.any? && params[:trip][:procurement_type] != MATERIAL_INDENT
        render_error(message: "Lr Validation failed: #{validation_errors.join(', ')}") and return
      end
      validate_and_save_lr(lr_params,@manifest)
      render_error(message: "Validation failed: #{@lr_cons_inv.errors.full_messages.join(', ')}") and return if @lr_cons_inv.present? && @lr_cons_inv.errors.present?
      append_error(trip, "errors_#{rand(100..999)}", validation_errors) if params[:trip][:procurement_type] == MATERIAL_INDENT and validation_errors.present?
    end
  end

  def map_lr_data_collective(trip, params)
    @manifest = trip
    params[:lrs] = params[:lrs].sort_by { |lr| lr["sequence"].to_i }
    @trip.update_attributes(expected_count: params[:lrs].count)

    sequences_lrs_payload = {}   # For failed LRs
    successful_lrs = []          # For successfully created LRs
    validation_failed = false

    # STEP 1: Validation only
    validation_results = {}

    params[:lrs].each do |lr|
      sequence = lr["sequence"].to_s
      lr.except!("sequence")
      lr_params = lr

      validation_errors = validate_lr_required_fields(lr_params)
      if validation_errors.any?
        sequences_lrs_payload[sequence] = { errors: validation_errors }
        validation_failed = true
      else
        validation_results[sequence] = lr_params
      end
    end

    # Return early if validation failed
    return {
      success_lrs: [],
      failed_lrs: sequences_lrs_payload
    } if validation_failed

    # STEP 2: Save each LR
    validation_results.values.each_with_index do |lr_params, index|
      Rails.logger.info "Starting validation for row #{index + 1}"

      result = validate_and_save_lr_collective_trips(lr_params, @manifest)

      Rails.logger.info "Result for row #{index + 1}: result: #{result.inspect}"

      unless result[:error]
       successful_lrs << result[:consignment]
      else
       Rails.logger.error "Validation failed for row #{index + 1}"
       sequences_lrs_payload[(index + 1).to_s] = { errors: result[:error] }
         return {
           success_lrs: successful_lrs,
           failed_lrs: sequences_lrs_payload
         }
      end
    end

    if validation_failed
      return {
        success_lrs: successful_lrs,
        failed_lrs: sequences_lrs_payload
      }
    end

    # Everything succeeded
    {
      success_lrs: successful_lrs,
      failed_lrs: {}
    }
  end

  def append_error(trip, error_category, new_messages)
    unless new_messages.blank?
      existing_errors = JSON.parse(trip.lr_errors || "{}") rescue {} # Convert JSON to Hash
      new_messages_array = new_messages.split(",") # Convert new messages to an array
      # Merge new messages with existing ones (avoid duplicates)
      existing_errors[error_category] = (existing_errors[error_category].to_s.split(",") + new_messages_array).uniq.join(",")
      trip.update_attributes(lr_errors: existing_errors.to_json) # Save updated hash as JSON
      ### Show in page = errors_hash = JSON.parse(@trip.lr_errors)
    end
  end

  def validate_and_save_lr(params,manifest)

    @manifest = manifest
    unless @manifest.allow_lr_creation?
      return { success: false, error: "Manifest does not allow LR creation" }
    end
    params[:lr] = params.dup
    @consignments_data = params[:lr].delete(:consignment_invoices)
    if @manifest.present?# && @manifest.allow_lr_creation?
      @consignment = @manifest.build_consignment_for_static_route
      params[:lr][:belongs_to_generic_trip] = @manifest.is_generic_trip?
      params[:lr][:consignment_type] = params[:lr][:toe][:consignment_type]
      params[:lr][:risk_at] = params[:lr][:toe][:consignment_type] if params[:lr][:toe].present?


      @consignment.consignee_company_id = params[:lr][:consignee_company_id].to_i
      @consignment.consignor_company_id = params[:lr][:consignor_company_id].to_i
      @consignment.consignor_address_id = params[:lr][:consignor_address_id].to_i if params[:lr][:consignor_address_id].present?

      @consignment.consignee_address_id = params[:lr][:consignee_address_id].to_i  if params[:lr][:consignee_address_id].present?

      @consignment.ref1 = params[:lr][:reference_number_1]
      @consignment.ref2 = params[:lr][:reference_number_2]
      lr_con_count = params[:lr][:lr_contents_attributes].count

      # Set additional consignment parameters
      params[:lr][:lr_contents_attributes] = params[:lr][:lr_contents_attributes]
      params[:lr][:consignment_invoice] = params[:lr][:consignment_invoice] if params[:lr][:consignment_invoice].present?
      
      if @consignment.try(:consignor_address).present?
        consignor_add = @consignment.consignor_address
        params[:lr][:consignor_city] = consignor_add.try(:city)
        params[:lr][:consignor_state] = consignor_add.try(:state)
        params[:lr][:consignor_pin] = consignor_add.try(:pin)
        params[:lr][:consignor_name] = consignor_add.try(:contact_user_name)
        params[:lr][:consignor_phone] = consignor_add.try(:contact_user_phone)
        params[:lr][:consignor_company_id] = consignor_add.try(:company_id)
        params[:lr][:consignor_company_name]  = consignor_add.company.try(:name)
      end
      if @consignment.try(:consignee_address).present?
        consignee_add = @consignment.consignee_address
        params[:lr][:consignee_city] = consignee_add.try(:city)
        params[:lr][:consignee_state] = consignee_add.try(:state)
        params[:lr][:consignee_pin] = consignee_add.try(:pin)
        params[:lr][:consignee_name] = consignee_add.try(:contact_user_name)
        params[:lr][:consignee_phone] = consignee_add.try(:contact_user_phone)
        params[:lr][:consignee_company_id] = consignee_add.try(:company_id)
        params[:lr][:consignee_company_name]  = consignee_add.try(:company).try(:name)
      end
      params[:lr][:should_generate_lr_number] = true
      params[:lr][:payment_mode] = "to_bill"
      params[:lr][:is_pickup_from_door] = true
      params[:lr][:is_drop_to_door] = true
      params[:lr][:is_full_load] = true
      params[:lr][:volumetric_weight_input_measure] = current_company.default_weight_measure
      params[:lr][:volumetric_weight_input] = params[:lr][:volumetric_weight_input].try(:to_f)
      params[:lr][:manifest_dispatched_at] = @manifest.try(:dispatch_time)
      ### End constant values
      lr_con_count.times { @consignment.lr_contents.build(params[:lr][:lr_contents_attributes]) }
      # Clean up params
      [:consignor_facility_name, :consignor_contact_name, :consignee_facility_name, :consignee_contact_name, :reference_number_1, :consignment_type, :toe, :risk_at, :manifest_dispatched_at, :consignor_code].each do |k|
        params[:lr].delete(k)
      end
      Manifest.transaction do
        @consignment = current_company.lrs.build(params[:lr])
        @consignment.skip_invoice_validation = true
        @consignment.skip_duplicate_invoice_check = true
        repeated_inv = @consignment.consignment_invoice.map(&:invoice_number).count_by { |e| e }.select { |k, v| v > 1 }.keys
        slot, date = params[:delivery_appointment].present? && params[:delivery_appointment][:slot].split(',')
        @consignment_error = @consignment.for_api_create_and_add_to_manifest!(@manifest, params[:lr_dispatch_date])
        # unless @manifest.try(:lane).try(:consider_drop_points_only_consignee?) 
        ### For create lrs => (m.try(:lane).try(:consider_drop_points_only_consignee?))
        @consignment.invoice_number = ""
        @consignment.update_delivery_slot!({ appointment_slot_date: date.to_date, appointment_slot_id: slot.to_i }) if params[:delivery_appointment].present? && date.present? && slot.present?

        _number = @consignment.read_attribute(:number).gsub(/[[:space:]]+$/, '').gsub(/^[[:space:]]+/, '') if @consignment.read_attribute(:number).present?
        @consignment.update_invoice_number! unless _number.present?
        # @consignment.reload
        @consignment.create_or_update_transport_order_extension!(params[:toe])
        check_box_based_lr_unload
        consignor_result = if_consignor_address_not_provided(params)  if params[:lr][:consignor_address_id].blank?
        consignee_result = if_consignee_address_not_provided(params)  if params[:lr][:consignee_address_id].blank?

        if consignor_result.present?
          @consignor_facility = consignor_result[:facility]
          consignor_error_message = consignor_result[:error_message]
          @cons_message = consignor_error_message.gsub(/[\[\]\"]/, '').split(',') if consignor_error_message.present?
        end

        if consignee_result.present?
          @consignee_facility = consignee_result[:facility]
          consignee_error_message = consignee_result[:error_message]
          @cons_message = consignee_error_message.gsub(/[\[\]\"]/, '').split(',') if consignee_error_message.present?
        end

        @consignment.consignor_address_id = params[:lr][:consignor_address_id]  if params[:lr][:consignor_address_id].present?
        @consignment.consignor_address_id = @consignor_facility.id  if @consignor_facility.present?

        @consignment.consignee_address_id = params[:lr][:consignee_address_id]  if params[:lr][:consignee_address_id].present?
        @consignment.consignee_address_id = params[:lr][:consignee_address_id]  if @consignee_facility.present?
        ### Start Assign invoice in trip API
        invoice_errors = nil
        if @consignments_data.present?
          @consignments_data&.each do |consignment_data|
            result = create_consignment_invoice(consignment_data)
            invoice_errors = result[:error] unless result[:success]
          end
        end

        if invoice_errors
          return { success: false, error: invoice_errors }
        end
        ### END Assign invoice in trip API
        ### Save consignment

        if @consignment.save
          Rails.logger.info "Kuber lr save: #{@consignment.inspect}"
          @trip.update_attributes(actual_count: @trip.actual_count + 1 )
          @consignment.reload
          @consignment.assign_service_lane
          return @consignment
        else
          append_error(@trip, "errors_#{rand(100..999)}", @consignment_error[:message]) if !@consignment_error.present? && @trip.procurement_type == MATERIAL_INDENT && validation_errors.present?
          if @trip.procurement_type != MATERIAL_INDENT && @consignment_error.is_a?(Hash) && @consignment_error[:message].present?
            # render_error(message: "Lr validation failed", data: @consignment_error[:message]) and return
            return { success: false, error: @consignment_error[:message] }
          end
        end
      end
      Rails.logger.info("Kuber lr save:  #{@consignment.inspect}")
    else
      error_message = @manifest.manifest_lrs.map { |i| i.errors.full_messages }.try(:flatten)
      combine_error_msg = error_message << @consignment.errors.full_messages   if @consignment.present?
      #combine_error_msg = combine_error_msg << @cons_inv.errors.full_messages if @cons_inv.errors.present?
      combine_error_msg = combine_error_msg.is_a?(Array) ? combine_error_msg.flatten : combine_error_msg      
      return { message: "Lr validation failed", data: combine_error_msg }
    end
  end

  def validate_and_save_lr_collective_trips(params, manifest)
    @manifest = manifest
    unless @manifest.present?
      return { success: false, error: "Manifest not found" }
    end
    unless @manifest.allow_lr_creation?
      return { success: false, error: "Manifest does not allow LR creation" }
    end

    # --- Step 1: Prepare LR Params ---
    params[:lr] = params.dup
    lr_params = params[:lr]
    @consignments_data = lr_params.delete(:consignment_invoices)

    lr_params[:belongs_to_generic_trip] = @manifest.is_generic_trip?
    lr_params[:consignment_type] = lr_params[:toe][:consignment_type] if lr_params[:toe].present?
    lr_params[:risk_at] = lr_params[:toe][:consignment_type] if lr_params[:toe].present?
    lr_params[:should_generate_lr_number] = true
    lr_params[:payment_mode] = "to_bill"
    lr_params[:is_pickup_from_door] = true
    lr_params[:is_drop_to_door] = true
    lr_params[:is_full_load] = true
    lr_params[:volumetric_weight_input_measure] = current_company.default_weight_measure
    lr_params[:volumetric_weight_input] = lr_params[:volumetric_weight_input].to_f if lr_params[:volumetric_weight_input].present?
    lr_params[:manifest_dispatched_at] = @manifest.dispatch_time if @manifest.respond_to?(:dispatch_time)

    # --- Step 2: Build Consignment ---
    @consignment = current_company.lrs.build(lr_params)
    @consignment.skip_invoice_validation = true
    @consignment.skip_duplicate_invoice_check = true

    # --- Step 3: Consignor Address Info ---
    if @consignment && @consignment.consignor_address.present?
      addr = @consignment.consignor_address
      lr_params[:consignor_city] = addr.city
      lr_params[:consignor_state] = addr.state
      lr_params[:consignor_pin] = addr.pin
      lr_params[:consignor_name] = addr.contact_user_name
      lr_params[:consignor_phone] = addr.contact_user_phone
      lr_params[:consignor_company_id] = addr.company_id
      lr_params[:consignor_company_name] = addr.company.try(:name)
    end

    # --- Step 4: Consignee Address Info ---
    if @consignment && @consignment.consignee_address.present?
      addr = @consignment.consignee_address
      lr_params[:consignee_city] = addr.city
      lr_params[:consignee_state] = addr.state
      lr_params[:consignee_pin] = addr.pin
      lr_params[:consignee_name] = addr.contact_user_name
      lr_params[:consignee_phone] = addr.contact_user_phone
      lr_params[:consignee_company_id] = addr.company_id
      lr_params[:consignee_company_name] = addr.company.try(:name)
    end

    # --- Step 5: Handle Missing Addresses ---
    if lr_params[:consignor_address_id].blank?
      consignor_result = if_consignor_address_not_provided(lr_params)
      if consignor_result.present?
        @consignment.consignor_address_id = consignor_result[:facility].id if consignor_result[:facility]
        if consignor_result[:error_message].present?
          @cons_message = consignor_result[:error_message].to_s.gsub(/[\[\]\"]/, '').split(',')
        end
      end
    end

    if lr_params[:consignee_address_id].blank?
      consignee_result = if_consignee_address_not_provided(lr_params)
      if consignee_result.present?
        @consignment.consignee_address_id = consignee_result[:facility].id if consignee_result[:facility]
        if consignee_result[:error_message].present?
          @cons_message = consignee_result[:error_message].to_s.gsub(/[\[\]\"]/, '').split(',')
        end
      end
    end

    # --- Step 6: Attach Consignment Invoices ---
    if @consignments_data.present?
      invoice_errors = []
      @consignments_data.each do |consignment_data|
        result = create_consignment_invoice(consignment_data)
        invoice_errors << result[:error] unless result[:success]
      end
      if invoice_errors.any?
        return { success: false, error: invoice_errors.flatten }
      end
    end

    # --- Step 7: Save Inside Transaction ---
    begin
      Manifest.transaction do
        @consignment_error = @consignment.for_api_create_and_add_to_manifest!(@manifest, lr_params[:lr_dispatch_date])
        @consignment.update_invoice_number!
        @consignment.create_or_update_transport_order_extension!(lr_params[:toe])
        check_box_based_lr_unload

        if @consignment.save
          Rails.logger.info "Kuber LR saved: #{@consignment.inspect}"
          @consignment.reload
          @consignment.assign_service_lane
          return { success: true, lr: @consignment }
        else
          error_msgs = []
          if @consignment_error.is_a?(Hash) && @consignment_error[:message].present?
            error_msgs << @consignment_error[:message]
          end
          if @consignment.errors.any?
            error_msgs.concat(@consignment.errors.full_messages)
          end
          return { success: false, error: error_msgs.flatten.uniq }
        end
      end
    rescue => e
      Rails.logger.error "LR creation failed: #{e.message}\n#{e.backtrace.first(5).join("\n")}"
      return { success: false, error: "LR creation failed: #{e.message}" }
    end
  end

  def create_consignment_invoice(consignment_data)
    return { success: false, error: ["Consignment not persisted"] } unless @consignment&.persisted?

    # Detect dummy invoice if needed
    # dummy_invoice = @consignment.consignment_invoices.find_by("invoice_number ILIKE ?", '%mlogdum%')
    dummy_invoice = @consignment.consignment_invoices.where("invoice_number LIKE ?", "%mlogdum%").first


    # Wrap only invoice creation in transaction
    ConsignmentInvoice.transaction do
      @lr_cons_inv = @consignment.consignment_invoices.new(
        eway_bill_status: "not_required",
        added_by: "api",
        creator_id: current_user.id.presence,
        delivery_order_number: consignment_data[:delivery_order_number].presence || nil,
        invoice_number: consignment_data[:invoice_number].to_s,
        invoice_date: consignment_data[:invoice_date],
        invoice_value: consignment_data[:invoice_value],
        cod_amount: consignment_data[:cod_amount],
        pickable_units: consignment_data[:pickable_units],
        weight: consignment_data[:weight],
        weight_measure: consignment_data[:weight_measure],
        volumetric_weight: consignment_data[:volumetric_weight],
        eway_bill_number: consignment_data[:eway_bill_number],
        eway_bill_expiry_date: consignment_data[:eway_bill_expiry_date]
      )

      unless @lr_cons_inv.save
        Rails.logger.error "[INVOICE CREATE] Failed for LR #{@consignment.number}: #{@lr_cons_inv.errors.full_messages.inspect}"
        return { success: false, error: @lr_cons_inv.errors.full_messages }
      end

      # Delete dummy invoice only after successful creation
      dummy_invoice&.destroy

      # Safely update LR invoice_number
      @consignment.reload if @consignment.persisted?
      invoice_numbers = @consignment.consignment_invoices.pluck(:invoice_number).join(',')
      @consignment.update_columns(invoice_number: invoice_numbers)

      { success: true }
    end
  end


  def if_consignor_address_not_provided(params)
    ### Set Static value
    params[:lr][:field] = "consignor"
    params[:lr][:form_class] = "lr"
    params[:lr][:partner] = "customer"
    params[:lr][:type] = "secondary"
    params[:lr][:is_pickup_request] = true
    ### END Static value
    @partner_type = params[:lr][:partner]
    ## Set params for Shipper
    consi_company = Shipper.where(id: params[:lr][:shipper_id]).last
    params[:lr][:shipper] ||= {}
    params[:lr][:shipper][:frequency_of_shipping] = "Every week"
    # params[:lr][:shipper][:system_generated_code] = true
    params[:lr][:shipper][:name] = consi_company&.name
    params[:lr][:shipper][:parent_company] = current_user.employed_by.try(:id).to_s
    params[:lr][:shipper][:code] = consi_company&.code
    params[:lr][:shipper][:id] = consi_company&.id.to_s

    params[:lr][:shipper][:facilities_attributes] = consi_company.facilities.each_with_index.map { |facility, index| { index.to_s => { "created_through" => "THROUGH_API", "is_primary" => facility.is_primary.to_s, "address_line1" => facility.address_line1, "pin" => facility.pin, "address_line2" => facility.address_line2, "city" => facility.city, "is_ship_to_address" => facility.is_ship_to_address.to_s, "is_ship_from_address" => facility.is_ship_from_address.to_s, "address_line3" => facility.address_line3, "state" => facility.state, "ph_country_code" => facility.country_code, "phone_number" => facility.phone_number, "facility_users_attributes" => facility.facility_users.each_with_index.map { |facility_user, user_index| { user_index.to_s => { "user_attributes" => { "name" => facility_user.user.name, "country_code" => facility_user.user.country_code || 'IN', "mobile_number" => facility_user.user.mobile_number, "email" => facility_user.user.email } } } }, "tin" => facility.tin, "gst_no" => facility.gst_no } } }.reduce(&:merge)
    @partner = params[:lr][:partner] == "vendor" ? ServiceProvider.new : Shipper.new
    @facility = @partner.build_primary_facility
    @facility_user = @facility.facility_users.build
    @include_self = current_user.has_privilege?(:create_primary_customer)
    @facility_primary_user = @facility_user.build_user

    allowed_types = case params[:lr][:partner]
                    when VENDOR then ["ServiceProvider"]
                    when HUB_COMPANY then ["HubCompany"]
                    else ["Shipper", "ServiceProvider"]
                    end

    ### Set input params
    input_params = case params[:lr][:partner]
                   when VENDOR then params[:lr][:service_provider]
                   when HUB_COMPANY then params[:lr][:hub_company]
                   else params[:lr][:shipper]
                   end               
    input_params[:is_secondary] = !params[:service_provider].present? && 
      (input_params[:vendor_relationships_attributes]&.values&.first&.[](:is_primary_customer) == "false")

    if input_params.present?
      if params[:lr][:is_pickup_request].present? && input_params[:vendor_relationships_attributes].present?
        input_params[:vendor_relationships_attributes].each do |key, values|
          if values[:primary_company_id_for_secondary_customer].blank?
            values[:primary_company_id_for_secondary_customer] = @current_company.id
            values[:is_primary_customer] = true
            values[:vendor_id] = key&.vendor_id
          end
        end
      end
      input_params[:facilities_attributes].each do |key, values|
        values[:created_for] = params[:lr][:partner] == VENDOR ? "vendor" : (input_params[:vendor_relationships_attributes].present? && input_params[:vendor_relationships_attributes].values.first[:is_primary_customer] == "false" ? "secondary_customer" : "primary_customer")
      end

      _code = input_params[:code].presence || [nil, ""]
      company = Company.where(name: input_params[:name], code: _code).first

      if company.present? && !allowed_types.include?(company.type)
        render_success(message: "Company already exists")
      elsif company.present?
        @partner  = company
        comp_input_params = input_params["facilities_attributes"]["0"]
        flag, error_message, @facility, @facility_primary_user = current_company.add_facility_user_and_relationship(comp_input_params, @partner, @partner_type , true)
      else
        begin
          Company.transaction do
            input_params["facilities_attributes"] = input_params["facilities_attributes"].map do |_, facility|
                facility
            end
           if params[:lr][:partner] == VENDOR
              @partner = ServiceProvider.new(input_params)
            elsif params[:lr][:partner] == HUB_COMPANY
              @partner = HubCompany.new(input_params)
            else
              @partner = Shipper.new(input_params)
            end
            Rails.logger.info("Kuber consignor_address_not partner:  #{@partner.inspect}")
            @facility = @partner.facilities[0]
            @facility_user = @facility.facility_users[0]
            @facility_primary_user = @facility_user.user

            # Process company groups
            parent_company_id = params.dig('service_provider', 'parent_company')
            service_provider_company_group_ids = params.dig('service_provider', 'company_group_ids')&.reject(&:blank?)
            existing_groups = CompanyGroupCompany.where(parent_id: parent_company_id.to_i, company_id: params[:id].to_i).pluck(:company_group_id)
            unique_group_ids = service_provider_company_group_ids&.uniq
            groups_to_delete = existing_groups - (unique_group_ids&.map(&:to_i) || [])
            CompanyGroupCompany.where(parent_id: parent_company_id.to_i, company_id: params[:id].to_i, company_group_id: groups_to_delete).destroy_all

            unique_group_ids&.each do |group_id|
              company_group_company = CompanyGroupCompany.where(company_group_id: group_id.to_i, parent_id: parent_company_id.to_i, company_id: params[:id].to_i).first_or_initialize
              company_group_company.save
            end

            flag = @partner.save
            Rails.logger.info("Kuber consignor_address_not partner flag:  #{flag.inspect}")
            @current_company.create_hub_company_relationships_for(@partner) if flag && hub_company?
            flag = @partner.create_partner_service_option(params[:service_id], @current_company) if @partner.present? && params[:lr][:partner] == VENDOR && params[:service_id].present?
          end
        rescue StandardError => e
          @error_message = e.message
          flag = false
        end
      end
      if flag
        return @partner.approve! if params[:lr][:partner] == VENDOR && @partner.created?
      else
        @partner = @partner || (params[:lr][:partner] == VENDOR  ? ServiceProvider.new : hub_company? ? HubCompany.new : Shipper.new)
        @facility = @facility || @partner.build_primary_facility
        @facility_user = @facility_user || @facility.facility_users.build
        @facility_primary_user = @facility_primary_user|| @facility_user.build_user
        @partner.code = nil
        @partner.system_generated_code =nil
        @error_message = @error_message.present? ? @error_message : "Company could not be created, please enter all the mandatory fields"
      end
    end
    return { facility: @facility, error_message: @error_message }
  end

  def if_consignee_address_not_provided(params)
    ### Set Static value
    params[:lr][:field] = "consignee"
    params[:lr][:form_class] = "lr"
    params[:lr][:partner] = "customer"
    params[:lr][:type] = "secondary"
    params[:lr][:is_pickup_request] = true
    ### END Static value
    @partner_type = params[:lr][:partner]
    ## Set params for Shipper
    consi_company = Shipper.where(id: params[:lr][:shipper_id]).last
    params[:lr][:shipper] ||= {}
    params[:lr][:shipper][:frequency_of_shipping] = "Every week"
    # params[:lr][:shipper][:system_generated_code] = true
    params[:lr][:shipper][:name] = consi_company&.name
    params[:lr][:shipper][:parent_company] = current_user.employed_by.try(:id).to_s
    params[:lr][:shipper][:code] = consi_company&.code
    params[:lr][:shipper][:id] = consi_company&.id.to_s

    params[:lr][:shipper][:facilities_attributes] = consi_company.facilities.each_with_index.map { |facility, index| { index.to_s => { "created_through" => "THROUGH_API", "is_primary" => facility.is_primary.to_s, "address_line1" => facility.address_line1, "pin" => facility.pin, "address_line2" => facility.address_line2, "city" => facility.city, "is_ship_to_address" => facility.is_ship_to_address.to_s, "is_ship_from_address" => facility.is_ship_from_address.to_s, "address_line3" => facility.address_line3, "state" => facility.state, "ph_country_code" => facility.country_code, "phone_number" => facility.phone_number, "facility_users_attributes" => facility.facility_users.each_with_index.map { |facility_user, user_index| { user_index.to_s => { "user_attributes" => { "name" => facility_user.user.name, "country_code" => facility_user.user.country_code || 'IN', "mobile_number" => facility_user.user.mobile_number, "email" => facility_user.user.email } } } }, "tin" => facility.tin, "gst_no" => facility.gst_no } } }.reduce(&:merge)
    @partner = params[:lr][:partner] == "vendor" ? ServiceProvider.new : Shipper.new
    @facility = @partner.build_primary_facility
    @facility_user = @facility.facility_users.build
    @include_self = current_user.has_privilege?(:create_primary_customer)
    @facility_primary_user = @facility_user.build_user

    allowed_types = case params[:lr][:partner]
                    when VENDOR then ["ServiceProvider"]
                    when HUB_COMPANY then ["HubCompany"]
                    else ["Shipper", "ServiceProvider"]
                    end

    ### Set input params
    input_params = case params[:lr][:partner]
                   when VENDOR then params[:lr][:service_provider]
                   when HUB_COMPANY then params[:lr][:hub_company]
                   else params[:lr][:shipper]
                   end               
    input_params[:is_secondary] = !params[:service_provider].present? && 
      (input_params[:vendor_relationships_attributes]&.values&.first&.[](:is_primary_customer) == "false")

    if input_params.present?
      if params[:lr][:is_pickup_request].present? && input_params[:vendor_relationships_attributes].present?
        input_params[:vendor_relationships_attributes].each do |key, values|
          if values[:primary_company_id_for_secondary_customer].blank?
            values[:primary_company_id_for_secondary_customer] = @current_company.id
            values[:is_primary_customer] = true
            values[:vendor_id] = key&.vendor_id
          end
        end
      end
      input_params[:facilities_attributes].each do |key, values|
        values[:created_for] = params[:lr][:partner] == VENDOR ? "vendor" : (input_params[:vendor_relationships_attributes].present? && input_params[:vendor_relationships_attributes].values.first[:is_primary_customer] == "false" ? "secondary_customer" : "primary_customer")
      end

      _code = input_params[:code].presence || [nil, ""]
      company = Company.where(name: input_params[:name], code: _code).first

      if company.present? && !allowed_types.include?(company.type)
        render_success(message: "Company already exists")
      elsif company.present?
        @partner  = company
        comp_input_params = input_params["facilities_attributes"]["0"]
        flag, error_message, @facility, @facility_primary_user = current_company.add_facility_user_and_relationship(comp_input_params, @partner, @partner_type , true)
      else
        begin
          Company.transaction do
            input_params["facilities_attributes"] = input_params["facilities_attributes"].map do |_, facility|
                facility
            end
           if params[:lr][:partner] == VENDOR
              @partner = ServiceProvider.new(input_params)
            elsif params[:lr][:partner] == HUB_COMPANY
              @partner = HubCompany.new(input_params)
            else
              @partner = Shipper.new(input_params)
            end
            Rails.logger.info("Kuber consignee_address_not partner:  #{@partner.inspect}")
            @facility = @partner.facilities[0]
            @facility_user = @facility.facility_users[0]
            @facility_primary_user = @facility_user.user

            # Process company groups
            parent_company_id = params.dig('service_provider', 'parent_company')
            service_provider_company_group_ids = params.dig('service_provider', 'company_group_ids')&.reject(&:blank?)
            existing_groups = CompanyGroupCompany.where(parent_id: parent_company_id.to_i, company_id: params[:id].to_i).pluck(:company_group_id)
            unique_group_ids = service_provider_company_group_ids&.uniq
            groups_to_delete = existing_groups - (unique_group_ids&.map(&:to_i) || [])
            CompanyGroupCompany.where(parent_id: parent_company_id.to_i, company_id: params[:id].to_i, company_group_id: groups_to_delete).destroy_all

            unique_group_ids&.each do |group_id|
              company_group_company = CompanyGroupCompany.where(company_group_id: group_id.to_i, parent_id: parent_company_id.to_i, company_id: params[:id].to_i).first_or_initialize
              company_group_company.save
            end

            flag = @partner.save
            Rails.logger.info("Kuber consignee_address_not :  #{flag.inspect}")
            @current_company.create_hub_company_relationships_for(@partner) if flag && hub_company?
            flag = @partner.create_partner_service_option(params[:service_id], @current_company) if @partner.present? && params[:lr][:partner] == VENDOR && params[:service_id].present?
          end
        rescue StandardError => e
          @error_message = e.message
          flag = false
        end
      end
      if flag
        return @partner.approve! if params[:lr][:partner] == VENDOR && @partner.created?
      else
        @partner = @partner || (params[:lr][:partner] == VENDOR  ? ServiceProvider.new : hub_company? ? HubCompany.new : Shipper.new)
        @facility = @facility || @partner.build_primary_facility
        @facility_user = @facility_user || @facility.facility_users.build
        @facility_primary_user = @facility_primary_user|| @facility_user.build_user
        @partner.code = nil
        @partner.system_generated_code =nil
        @error_message = @error_message.present? ? @error_message : "Company could not be created, please enter all the mandatory fields"
      end
    end
    return { facility: @facility, error_message: @error_message }
  end

  def assign_consignment_invoice
    indifferent_params = params.with_indifferent_access
    return false unless indifferent_params[:event_action] == "assign_consignment_invoice"
    lr = Lr.where(number: indifferent_params[:lr][:number]).last
    ActiveRecord::Base.transaction do
      # product_result  = add_update_delete_product_in_lr(lr)
      # if product_result.eql?(true)
        @manifest = Manifest.where(number: indifferent_params[:manifest][:number]).last  if indifferent_params[:manifest].present?
        if @manifest.present? && lr.present? && @manifest.lrs.pluck(:number).include?(lr.try(:number))
          indifferent_params[:consignment_invoices].each do |consignment_invoice|
          ConsignmentInvoice.transaction do
              # 1. Detect dummy invoice in LR
              dummy_invoice = lr.consignment_invoices.find_by("invoice_number LIKE ?", "%mlogdum%")
              cons_inv = lr.consignment_invoices.new(consignment_invoice)
              cons_inv.eway_bill_status = "not_required"
              cons_inv.added_by = "api"
              cons_inv.creator_id = current_user.id if current_user.id.present?

              new_invoice_number = params[:consignment_invoices].first[:invoice_number]
              cons_inv.invoice_number = new_invoice_number
              # lr.invoice_number = params[:consignment_invoices].first[:invoice_number]
              # lr.invoice_number = "#{lr.consignment_invoices.pluck(:invoice_number).join(',')},#{params[:consignment_invoices].first[:invoice_number]}"
              if cons_inv.save
                dummy_invoice.destroy if dummy_invoice.present?
                existing_numbers = lr.consignment_invoices.pluck(:invoice_number)
                lr.invoice_number = existing_numbers.join(",")
                lr.save(validate:false)
                params[:lr][:lr_contents_attributes].each do |lc|
                  product_result  = add_update_delete_product_in_lr(lr,lc)
                end
                #render_trip_challan_lr_response(@manifest) and return
              else
                render_error(message: "Assign invoice validation failed: #{cons_inv.errors.full_messages.join(', ')}")  and return
              end
            end
          end
            render_trip_challan_lr_response(@manifest) and return
        else
          render_error(message: "Requested Lr number Manifest number are not associated : #{lr.try(:number)}, #{indifferent_params[:lr][:number]}, #{indifferent_params[:manifest][:number]}") and return
        end
      # end
    end
  end

  def assign_invoice_without_product_validation
    indifferent_params = params.with_indifferent_access
    Rails.logger.info "assign_invoice_without_product_validation >> #{indifferent_params.inspect}"
    return false unless indifferent_params[:event_action] == "assign_invoice_without_product_validation"

    lr = Lr.where(number: indifferent_params[:lr][:number]).last
    ActiveRecord::Base.transaction do

      if indifferent_params[:manifest].present? && indifferent_params[:manifest][:number].present?
        @manifest = Manifest.where(number: indifferent_params[:manifest][:number]).last
      else
        @manifest = lr&.manifests.last
      end

      unless @manifest.present? && lr.present? && @manifest.lrs.pluck(:number).include?(lr.number)
        return render_error(message: "Requested Lr number Manifest number are not associated : #{lr.try(:number)}, #{indifferent_params[:lr][:number]}, #{indifferent_params[:manifest][:number]}")
      end

      indifferent_params[:consignment_invoices].each do |consignment_invoice|
        ConsignmentInvoice.transaction do
          # 1. Detect dummy invoice (mlogdum)
          dummy_invoice = lr.consignment_invoices.find_by("invoice_number LIKE ?", '%mlogdum%')
          # cons_inv = lr.consignment_invoices.new(consignment_invoice)
          cons_inv = lr.consignment_invoices.new(consignment_invoice.transform_values { |v| v.presence })
          Rails.logger.info "assign_invoice_without_product_validation >> #{cons_inv.inspect}"
          cons_inv.eway_bill_status = "not_required"
          cons_inv.added_by = "api"
          cons_inv.creator_id = current_user.id if current_user.id.present?

          # lr.invoice_number = "#{lr.consignment_invoices.pluck(:invoice_number).join(',')},#{params[:consignment_invoices].first[:invoice_number]}"
          # lr.save(validate: false)

          unless cons_inv.save
            return render_error(message: "Assign invoice validation failed: #{cons_inv.errors.full_messages.join(', ')}")
          end

          # 4. ONLY NOW delete dummy (because save succeeded)
          dummy_invoice&.destroy
          service_provider_id = lr.service_provider&.id
          lr.reload
          invoice_numbers = lr.consignment_invoices.pluck(:invoice_number).join(',')
          lr.update_columns(invoice_number: invoice_numbers) # update without validations

          params[:lr][:lr_contents_attributes].each do |lc|
            result = add_update_delete_product_without_validation_in_lr(lr, lc, service_provider_id)
            if result[:error]
              raise ActiveRecord::Rollback
              return render_error(message: result[:error])
            end
          end
        end
      end

      render_trip_challan_lr_response(@manifest)
    end
  end

  def add_update_delete_product_in_lr(lr,lc)
    # lr_con_attrs = params[:lr][:lr_contents_attributes]
    lr_con = lc
    # lr_con_attrs.each do |lr_con|
      products_validation_errors = validate_lr_content(lr_con)
      if products_validation_errors.any?
        render_error(message: "Lr Content Validation failed: #{products_validation_errors.join(', ')}") and return
      elsif lr.lr_contents.where(id: lr_con[:id]).last.nil?  and (lr_con[:lr_content_event] == "update" or lr_con[:lr_content_event] == "delete")
        render_error(message: "Given Lr Content Id not found: #{lr_con[:id]}") and return
      else
        lr_content_event = lr_con.delete(:lr_content_event)
        case lr_content_event
        when "create"
          return true if lr_content_create(lr,lr_con)
        when "update"
          existing_content = lr.lr_contents.where(id: lr_con[:id]).last
          if existing_content
            return true if  lr_content_update(existing_content,lr_con) ### Update existing lr content
          end
        when "delete"
          delete_existing_content = lr.lr_contents.where(id: lr_con[:id]).last
            return true if delete_existing_content&.destroy   #### destroy existing lr content
        end
      # end
    end
  end

  def add_update_delete_product_without_validation_in_lr(lr, lr_con, service_provider_id)
    errors = validate_lr_content(lr_con)
    return { error: "LR Content Validation failed: #{errors.join(', ')}" } if errors.any?

    event = lr_con.delete(:lr_content_event)

    if ["update", "delete"].include?(event) && lr.lr_contents.where(id: lr_con[:id]).last.nil?
      return { error: "Given LR Content Id not found: #{lr_con[:id]}" }
    end

    case event
    when "create"
      lr_content_create(lr, lr_con, service_provider_id: service_provider_id, skip_validation: true)
    when "update"
      if (existing = lr.lr_contents.where(id: lr_con[:id]).last)
        lr_content_update(existing, lr_con)
      end
    when "delete"
      if (existing = lr.lr_contents.where(id: lr_con[:id]).last)
        existing.destroy
      end
    else
      return { error: "Invalid LR content event: #{event}" }
    end

    { success: true }
  end

  def lr_content_create(lr, lr_con_attr, service_provider_id: nil, skip_validation: false)
    # If skipping validation, load default product_id
    if skip_validation && service_provider_id.present?
      lr_con_attr[:product_id] = load_default_product_id(service_provider_id)
    end

    lr.lr_contents.create(
      product_id: lr_con_attr[:product_id],
      product_name: lr_con_attr[:product_name],
      units: lr_con_attr[:units],
      uom: lr_con_attr[:uom],
      unit_type: lr_con_attr[:unit_type],
      inventory_reference: lr_con_attr[:inventory_reference]
    )

    lr.update_invoice_number!
  end

  def lr_content_update(existing_content,lr_con_attr)
    existing_content.product_name = lr_con_attr[:product_name]
    existing_content.units = lr_con_attr[:units]
    existing_content.uom = lr_con_attr[:uom]
    existing_content.inventory_reference = lr_con_attr[:inventory_reference]
    existing_content.save
  end

  def validate_lr_content(params)
    # Products required fields
    products_required_fields = {
      product_name: "Product name is required.",
      product_id: "Product id is required.",
      units: "Product units are required.",
      uom: "UOM is required."
    }
    @product_errors ||= []

    if ["create"].include?(params[:lr_content_event])
      products_required_fields.delete(:product_id)  ### Skip product_id for create/edit event
    end

    # Check product attributes
    @blank_keys = params.select { |key, value| value.blank? }.keys
    @product_errors = @blank_keys.map { |key| products_required_fields[key.to_sym] }.compact

    return @product_errors
  end

  def check_box_based_lr_unload
    @pickup_manifest = @consignment.confirmed? ? @consignment.active_pickup_manifest : nil
    if @pickup_manifest.present?
      @pickup_manifest.unload_lrs([@consignment], @pickup_manifest.final_destination_facility, current_user) if params[:can_unload] == "true"
      if @pickup_manifest.try(:is_out_for_pickup?) && params[:can_unload] == "true" || params[:lr].try(:[], :loading_finished_at).present?
        pickup_time = params[:lr][:loading_finished_at].presence && Time.zone.parse(params[:lr][:loading_finished_at]) || (Time.current - 1.minute)
        @consignment.record_pickup_and_save(current_user, {loading_finished_at: pickup_time})
      end
    end
  end

  def render_success(message: "Success", data: nil)
    render json: {
      status: "success",
      message: message,
      data: data
    }, status: :ok
  end

  # Method to render an error response
  def render_error(message: "Error", data: nil)
    render json: {
      status: "error",
      message: message,
      errors: data
    }, status: :unprocessable_entity
  end

  def render_trip_challan_lr_response(trip)
    trip_json_response = TranstechHelper.convert_xml_to_json(Manifest.new.trip_details2_xml(trip))
    response_hash = JSON.parse(trip_json_response)
    render_success(message: "Success", data:response_hash)
  end

  def validate_trip_required_fields(params)
    errors = []
    # Define required fields
    required_fields = {
      lane_id: "Lane ID is required.",
      manifest_date: "Manifest date is required.",
      provided_service_option_id: "Provided service option is required.",
      truck_category_id: "Truck category  is required.",
      reference_number: "Reference number is required.",
      origin_facility_id: "Origin facility  is required.",
      final_destination_facility_id: "Final destination facility  is required",
      number_of_trip: "Number of Trip is mandatory"
    }
    required_fields.each do |field, message|
      errors << message if params[:trip][field].blank?
    end
    Rails.logger.info("Kuber Trip Validate:  #{errors.inspect}")
    return errors
  end

  def validate_lr_required_fields(params)
    required_fields = {
      shipper_id: "Shipper is required.",
      weight_measure: "Weight measure is required.",
      truck_category_id: "Truck category is required"
    }
    # Consignor address validation
    if params[:consignor_address_id].blank?
      consignor_address_fields = {
        consignor_company_name: "Consignor company name is required.",
        consignor_facility_name: "Consignor facility name is required.",
        consignor_address_line1: "Consignor address line1 is required.",
        consignor_address_line2: "Consignor address line2 is required.",
        consignor_city: "Consignor city is required.",
        consignor_state: "Consignor state is required.",
        consignor_pin: "Consignor pin is required.",
        consignor_contact_name: "Consignor contact name is required.",
        consignor_phone: "Consignor phone is required."
      }
    end

    # Consignee address validation
    if params[:consignee_address_id].blank?
      consignee_address_fields = {
        consignee_company_name: "Consignee company name is required.",
        consignee_facility_name: "Consignee facility name is required.",
        consignee_address_line1: "Consignee address line1 is required.",
        consignee_address_line2: "Consignee address line2 is required.",
        consignee_city: "Consignee city is required.",
        consignee_state: "Consignee state is required.",
        consignee_pin: "Consignee pin is required.",
        consignee_contact_name: "Consignee contact name is required.",
        consignee_phone: "Consignee phone is required."
      }
    end

    # Products required fields
    products_required_fields = {
      product_name: "Product name is required.",
      product_id: "Product id is required.",
      units: "Product units are required.",
      uom: "UOM is required."
    }

    @errors ||= []
    @product_errors ||= []

    # Check product attributes
    lr_con_params = params[:lr_contents_attributes] || []
    lr_con_params.each_with_index do |lr_content, index|
      @blank_keys = lr_content.select { |key, value| value.blank? }.keys
      @product_errors += @blank_keys.map { |key| products_required_fields[key.to_sym] if products_required_fields[key.to_sym] }.compact
    end

    # Add missing consignor address fields if consignor_address_id is blank
    if params[:consignor_address_id].blank?
      consignor_address_fields.each do |field, message|
        @errors << message if params[field].blank?
      end
    end

    # Add missing consignee address fields if consignee_address_id is blank
    if params[:consignee_address_id].blank?
      consignee_address_fields.each do |field, message|
        @errors << message if params[field].blank?
      end
    end

    # Check for other required fields
    required_fields.each do |field, message|
      @errors << message if params[field].blank?
    end

    all_errors = @errors + @product_errors
    Rails.logger.info("Kuber Lr Validate:  #{all_errors.inspect}")
    return all_errors
  end


  def get_driver
    raise APIError.new(message: "Mobile number blank!", status: APIError::RecordInvalid, code: "API00039") if params[:mobile_number].blank?
    mobile_number = TranstechHelper.normalize_phone(params[:mobile_number])
    @driver = Driver.get_driver(mobile_number)
    raise APIError.new(message: "Driver not found", status: APIError::RecordInvalid, code: "API00040") if @driver.blank?
  end

  def get_trips(driver)
    Hash.new.tap do |oh|
      oh['trips'] = {}
      oh['trips']['completed_trips'] = non_active_trip_hash(driver.completed_trip)
      oh['trips']['active_trips'] = active_trip_hash(driver.active_trip)
      oh['trips']['planned_trips'] = non_active_trip_hash(driver.planned_trip)
      oh['tracking_interval'] = get_tracking_interval(driver.active_trip)
      oh['emergency_contact'] = Rails.application.config.shipx_emergency_contact
    end
  end

  def get_tracking_interval(challan)
    challan&.tracking_interval_in_mins.presence || "30"
  end

  def non_active_trip_hash(challan)
    return [] if challan.blank?

    [{'id' => challan.id, 'number' => challan.requestable.number,
      "service_provider_name" => challan.service_provider_name,
      "origin" => challan.get_origin_city_state, "destination" => challan.get_destination_city_state,
      "complete_origin_address" => challan.consignor_address.try(:address), "complete_destination_address" => challan.consignee_address.try(:address),
      "vehicle_number" => challan.vehicle_number}]
  end

  def active_trip_hash(challan)
    return [] if challan.blank? 
    lr_dtl_reqd = lr_dtl_required?(challan)
    manifest = challan.requestable_for_billing
    manifest_events = []
    type = nil
    if manifest.present?
      type = manifest.class.try(:name)
      manifest_events = get_events_for_challan(manifest.events.where(event_type: Event::DISPATCHED))
    end
       
    can_be_dispatched = find_if_trip_can_be_dispatched?(challan)
    origin_location = challan.consignor_address.try(:latlng)
    destination_location = challan.consignee_address.try(:latlng)
    trip_details = {'id' => challan.id, 'number' => challan.requestable.number, "service_provider_name" => challan.service_provider_name,
                    "origin" => challan.get_origin_city_state, "destination" => challan.get_destination_city_state,
                    "complete_origin_address" => challan.consignor_address.try(:address), "complete_destination_address" => challan.consignee_address.try(:address),
                    "origin_location" => origin_location,
                    "destination_location" => destination_location,
                    "gps_unit_id" => 'Default', "lr_level_info_required" => lr_dtl_reqd,
                    "vehicle_number" => challan.vehicle_number, 
                    "vehicle_type" =>challan.vehicle_type, 
                    "events" => manifest_events,
                    "can_be_dispatched" => can_be_dispatched,
                    "type" => type,
                    "can_add_lrs" => lr_dtl_reqd && !challan.dispatched?, 
                    "is_dispatched" => challan.dispatched?,
                    "is_trip_tracked" => challan.can_track_driver_location,
                    "pod_verification_tries" => manifest&.pod_verification_tries
                  }

    trip_details['lrs'] = lr_details(challan) if lr_dtl_reqd
    trip_details['stops'] = stop_details(challan)
    [trip_details]
  end

  def display_stop_type(stop_type)
    case stop_type
    when 'O' then 'Origin'
    when 'D' then 'Destination'
    when 'W' then 'Waypoint'
    else 'In-Transit'
    end
  end

  def lr_dtl_required?(challan)
    requestable = challan.try(:requestable)
    return false unless requestable.present?
    requestable.is_a?(Lr) || requestable.is_a?(Quote) || (requestable.is_a?(Manifest) && requestable.delivery?)
  end

  def lr_details(challan)
    return [] if challan.blank?
    lr_details = []
    fetch_lrs(challan).compact.each do |lr|
      lr_details << { "id" => lr.id, "number" => lr.number, "summary" => lr.summary,
           "consignor_company_name" => lr.consignor_company_name, "consignor_address_line1" => lr.consignor_address_line1,
           "consignor_address_line2" => lr.consignor_address_line2,
           "consignor_city" => lr.consignor_city, "consignor_state" => lr.consignor_state, "consignor_pin" => lr.consignor_pin,
           "consignee_company_name" => lr.consignee_company_name, "consignee_address_line1" => lr.consignee_address_line1,
           "consignee_address_line2" => lr.consignee_address_line2,
           "consignee_city" => lr.consignee_city, "consignee_state" => lr.consignee_state, "consignee_pin" => lr.consignee_pin,
           "number_of_packages" => lr.number_of_packages, "is_delivered" => lr.delivered?,
           "contents" => get_product_details_for_lr(lr.contents),
           "events" => get_events_for_challan(lr.events.where(event_type: Event::REACHED_DESTINATION))}
    end
    lr_details
  end

  def get_events_for_challan(lr_events)
    return [] if lr_events.blank?
    events = []
    lr_events.each do |event|
      events << {"event_type" => event.try(:event_type),
                 "occurred_at" => event.try(:occurred_at)}
    end
    events
  end

  def get_product_details_for_lr(lr_contents)
    return [] if lr_contents.blank?
    product_details = []
    lr_contents.each do |content|
      product_details << { "product_desc" => content.product_name,
        "inventory_reference" =>content.inventory_reference,
        "content_id" => content.id ,
        "product_owner" => content.product.try(:shipper_name),
        "qty" => content.try(:units)}
    end
    product_details
  end

  def find_if_trip_can_be_dispatched?(challan)

    requestable = challan.requestable_for_billing
    return false if requestable.blank?
    if requestable.is_a?(Manifest)
      return requestable.can_be_dispatched?([challan.requestable_for_billing.origin_facility_id]) && !requestable.invalid_lr_present?
    elsif requestable.is_a?(Lr)
      return requestable.first_step_lr_errors.blank?
    else
      return false
    end
  end

  def fetch_lrs(challan)
    return [] unless challan.present?
    requestable = challan.requestable

    case requestable
    when Manifest
      requestable.lrs
    when Lr
      [requestable]
    when Quote
      m = Manifest.where(from_challan_id: challan.id).first
      (m.present? && m.lrs).presence ||
         Lr.where(from_challan_id: challan.id).presence ||
         []
    else
      []
    end
  end

  def stop_details(challan)
    sequence, stop_details = 0, []
    challan.tracking_stops.each do |ts|
      sequence += 1
      stop_details << {"location" => ts[:location_id],
                     "stop_type" => display_stop_type(ts[:stop_type]), "sequence" => sequence,
                     "latitude" => ts[:coordinate].try(:lat), "longitude" => ts[:coordinate].try(:lng),
                     "geo_fence_radius" => ts[:geo_fence_radius].presence || '500'}
    end
    stop_details
  end

  def get_manifest(id, only_confirmed=true, include_closed=false, version=nil)
    if id.present?
      query = @current_user.employed_by.manifests
      query = query.where(status: Manifest::ACTIVE) unless include_closed.present?
      manifest = query.preload(:lane, added_lrs: [:shipper, :outsourced_from_lr, :provided_service, { consignee_address: :coordinate }]).
                    find_by_id(id)
    end
    validate_manifest(manifest, only_confirmed, version) if manifest.present?
    manifest
  end

  def validate_manifest(manifest, only_confirmed=true, version=nil)
    if version != "2" &&  (manifest.blank? || !manifest.delivery?)
      raise APIError.new(message: "Invalid delivery trip", status: APIError::RecordInvalid, code: "API00003")
    elsif !manifest.dispatched?
      raise APIError.new(message: "Trip is not dispatched", status: APIError::RecordInvalid, code: "API00007")
    elsif !manifest.can_be_delivered_by?(@current_user.id)
      raise APIError.new(message: "Trip being delivered by another user", status: APIError::RecordInvalid, code: "API00004")
    elsif only_confirmed && !manifest.delivery_assigned?
      raise APIError.new(message: "Trip not confirmed", status: APIError::RecordInvalid, code: "API00005")
    end
  end

  def create_lr_response_xml(lr)
    return  unless lr.present?
    lr_methods = [:number, :consignor_company_name, :shipper_name, :consignee_company_name, :consignee_name,
                   :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state,
                   :consignee_pin, :consignee_phone, :original_eta, :number_of_packages, :cod_amount,
                   :balance_to_pay_amount, :balance_prepaid_amount,  :consignee_lat, :consignee_lng,
                   :temperature_required, :invoice_number, :ref1, :shipper_name_with_code, :otp_mandatory,
                   :signature_mandatory, :consignment_type, :consignor_name, :consignor_address_line1,
                   :consignor_address_line2, :consignor_city, :consignor_state, :consignor_pin, :consignor_phone,
                   :consignor_facility_code, :consignee_facility_code, :consignor_address_id, :consignee_address_id,
                   :consignor_lat, :consignor_lng, :weight, :weight_measure, :provided_service_option_id,
                   :provided_service_name, :state, :pickup_branch_code, :pickup_branch_facility_name,
                   :serving_facility_code, :serving_facility_name, :payment_mode,:confirmation_status,
                   :balance_customer_amount_in_process, :consignment_value_in_float, :chargable_weight, :total_charges,
                   :risk_at, :shipper_driver_app_print_template]

    lr_proc = Proc.new do |op, rec|
      rec.special_service_names.to_xml(builder: op[:builder], skip_instruct: true, methods: [:to_s], root: 'special_services')
      ([ManifestLr::PURPOSE_FLAG_DELIVERY, ManifestLr::PURPOSE_FLAG_PICKUP_AND_DELIVERY, nil].include?(rec.last_active_manifest_lr&.purpose) ? rec.delivery_mandatory_documents :  rec.pickup_mandatory_documents).to_xml(builder: op[:builder],  skip_instruct: true, indent: 0, root: :mandatory_documents )
      ([ManifestLr::PURPOSE_FLAG_DELIVERY, ManifestLr::PURPOSE_FLAG_PICKUP_AND_DELIVERY, nil].include?(rec.last_active_manifest_lr&.purpose) ? rec.delivery_optional_documents : rec.pickup_optional_documents).to_xml(builder: op[:builder], skip_instruct: true, indent: 0, root: :optional_documents)
    end

    consignment_invoices_fields = [:id, :invoice_date, :invoice_number, :invoice_value, :cod_amount]
    consignment_invoices_fields += [:eway_bill_number, :eway_bill_expiry_date, :eway_bill_status]

    lr.to_xml(only: [:id], methods: lr_methods, procs: lr_proc, root: :lr, include: {consignment_invoice: { only: consignment_invoices_fields } })
  end

  def create_lr_response_json(lr)
    return unless lr.present?
    _str_json = Hash.from_xml(create_lr_response_xml(lr)).to_json
    JSON.parse(_str_json,:symbolize_names => true)
  end

  def details_xml(manifest, version)
    return unless manifest.present?
    manifest.to_xml(manifest_details_params(version))
  end

  def consignment_xml(consignment, version)
    return unless consignment.present?
    consignment.to_xml(consignment_details_params(version))
  end

  def details_json(manifest, version)
    return unless manifest.present?
    _str_json = Hash.from_xml(details_xml(manifest, version)).to_json
    alter_json(JSON.parse(_str_json,:symbolize_names => true))
  end

  def consignment_json(consignment, version)
    return unless consignment.present?
    _str_json = Hash.from_xml(consignment_xml(consignment, version)).to_json
    alter_json(JSON.parse(_str_json,:symbolize_names => true))
  end

  def consignment_details_params(version=nil)
    lr_content_proc = Proc.new do |op, rec|
      to_uom = rec&.lr&.lr_content_first_line_uom 
      op[:builder].tag!(:length, rec.convert_length_to_new_uom(to_uom))
      op[:builder].tag!(:width, rec.convert_width_to_new_uom(to_uom))
      op[:builder].tag!(:height, rec.convert_height_to_new_uom(to_uom))
      op[:builder].tag!(:uom, to_uom) 
      op[:builder].tag!(:id, rec.id)
      op[:builder].tag!(:product_id, rec.product_id)
      op[:builder].tag!(:units, rec.units)
      op[:builder].tag!(:unit_type, rec.unit_type)
      op[:builder].tag!(:product_name, rec.product_name)
    end
    package_item_fields = [:id, :label, :lr_content_id, :product_id]
    lr_contents_fields = [:id, :product_id, :units, :unit_type, :uom, :length, :width, :height, :product_name]
    lr_methods = [:number, :consignor_company_name, :shipper_name, :consignee_company_name, :consignee_name, 
                   :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state, :consignee_pin, :consignee_phone, :original_eta,
                   :number_of_packages, :cod_amount, :balance_to_pay_amount, :balance_prepaid_amount,  :consignee_lat,
                   :consignee_lng, :temperature_required, :invoice_number, :ref1]
    if version == "2"
      lr_methods += [:shipper_name_with_code]
      lr_methods += [:otp_mandatory, :signature_mandatory, :consignment_type]
      lr_methods += [:consignor_name, :consignor_address_line1, :consignor_address_line2,
                     :consignor_city, :consignor_state, :consignor_pin, :consignor_phone,
                     :consignor_facility_code, :consignor_address_id, :consignor_lat, :consignor_lng]
      lr_methods += [:consignee_facility_code, :consignee_address_id]
      lr_methods += [:provided_service_option_id, :provided_service_name, :state, :weight, :weight_measure, :credit_ledger_name, :billed_weight_in_kgs]
      lr_methods += [:pickup_branch_code, :pickup_branch_facility_name, :serving_facility_code, :serving_facility_name]
      lr_methods += [:balance_customer_amount_in_process, :consignment_value_in_float, :chargable_weight, :total_charges]
      lr_methods += [:confirmation_status, :created_at_in_24hr_format]
      lr_methods += [:risk_at, :shipper_driver_app_print_template]
    end

    lr_proc = Proc.new do |op, rec|
      op[:builder].tag!(:primary_lr_id, rec.primary_lr_value_of(:id))
      op[:builder].tag!(:delivery_by_package_scan, rec.delivery_by_package_scan? ? "Y" : "N")
      if version == "2"
        rec.special_service_names.to_xml(builder: op[:builder], skip_instruct: true, methods: [:to_s], root: 'special_services')
        op[:builder].tag!(:otp, rec.last_active_manifest_lr&.hashed_otp)
        op[:builder].tag!(:manifest_lr_status, rec.last_active_manifest_lr&.status)
        op[:builder].tag!(:eway_process_required, rec.eway_process_required?)
        op[:builder].tag!(:draft_lr_uom, rec.lr_content_first_line_uom ) if rec.is_draft?
        op[:builder].tag!(:pickup_branch_city, rec.pickup_branch&.city)
        op[:builder].tag!(:serving_facility_city, rec.serving_facility_at_destination&.city)
        op[:builder].tag!(:payment_mode, rec&.payment_mode)
        op[:builder].tag!(:created_at, TranstechHelper.notify_date_24hr_Clock(rec&.created_at))
        op[:builder].tag!(:purpose, rec.last_active_manifest.present? ? rec.last_active_manifest_lr&.purpose.presence || ManifestLr::PURPOSE_FLAG_DELIVERY : nil ) # We are considering blank as delivery for now. Bad.
        op[:builder].tag!(:consignee_pin_region_name, rec.consignee_pin_region_name(current_company_id))
        op[:builder].tag!(:can_deliver_to_pay_without_payment, @current_user.can_deliver_to_pay_without_payment?(rec) )
        op[:builder].tag!(:pod_verification_tries, rec&.pod_verification_attempts )
        rec&.reference_type1_list(false).to_xml(builder: op[:builder], root: :reference_type1_list, skip_instruct: true, indent: 0)
        rec&.reference_type2_list(false).to_xml(builder: op[:builder], root: :reference_type2_list, skip_instruct: true, indent: 0)
        rec.active_slots.to_xml(builder: op[:builder], root: :delivery_slots, skip_instruct: true, indent: 0) if [ManifestLr::PURPOSE_FLAG_DELIVERY, ManifestLr::PURPOSE_FLAG_PICKUP_AND_DELIVERY, nil].include?(rec.last_active_manifest_lr&.purpose)
        
        ([ManifestLr::PURPOSE_FLAG_DELIVERY, ManifestLr::PURPOSE_FLAG_PICKUP_AND_DELIVERY, nil].include?(rec.last_active_manifest_lr&.purpose) ? rec.delivery_mandatory_documents :  rec.pickup_mandatory_documents).to_xml(builder: op[:builder],  skip_instruct: true, indent: 0, root: :mandatory_documents )
        ([ManifestLr::PURPOSE_FLAG_DELIVERY, ManifestLr::PURPOSE_FLAG_PICKUP_AND_DELIVERY, nil].include?(rec.last_active_manifest_lr&.purpose) ? rec.delivery_optional_documents : rec.pickup_optional_documents).to_xml(builder: op[:builder], skip_instruct: true, indent: 0, root: :optional_documents)
        if rec.is_draft? && rec.display_lr_contents&.size > 1
          rec&.display_lr_contents&.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs: [lr_content_proc],root: 'lr_contents')
        else
          rec&.display_lr_contents&.to_xml(builder: op[:builder], skip_instruct: true, only: lr_contents_fields, root: 'lr_contents')
        end
      end
      rec.display_package_items.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: [:label, :product_name, :lr_content_id, :is_delivered, :is_damaged], root: 'labels')
      rec&.display_package_items&.to_xml(builder: op[:builder], skip_instruct: true, only: package_item_fields, root: 'package_items')
    end
    consignment_invoices_fields = [:id, :invoice_date, :invoice_number, :invoice_value, :cod_amount]
    consignment_invoices_fields += [:eway_bill_number, :eway_bill_expiry_date, :eway_bill_status] if version == "2"

    retVal =  { only: [:id], methods: lr_methods, procs: lr_proc }
    retVal[:include] = { consignment_invoice: { only: consignment_invoices_fields } } if version == "2"
    retVal
  end

  def manifest_details_params(version=nil)
 
    manifest_methods = [:number, :driver_name, :driver_mobile_number, :vehicle_no, :description, :number_of_packages_to_deliver, :number_of_consignments_to_deliver]
    if version == "2"
      manifest_methods += [:package_scan_mandatory, :manifest_date]
      manifest_methods += [:product_dimension_unit, :product_dimension_mandatory]
      manifest_methods += [:can_change_payment_mode_for_draft_and_copied_consignments, :can_enter_payment_mode_for_new_consignments]
    end

    manifest_proc = Proc.new do |op, rec|
      op[:builder].tag!(:outsourced_delivery, rec.requires_outsourced_delivery_lr? ? "Y" : "N")
      op[:builder].tag!(:secondary_service_provider_id, rec.challan_service_provider_id, {type: 'integer'})
      op[:builder].tag!(:secondary_service_provider_name, rec.challan_service_provider_name)
      op[:builder].tag!(:secondary_service_provider_code, rec.challan_service_provider_code)
      op[:builder].tag!(:can_add_new_pickup_consignments, (rec.can_add_lrs?(current_user) || (rec.pickup? && rec.is_out_for_pickup?)) && rec.can_add_new_pickup_consignments) if version == "2"
      op[:builder].tag!(:can_add_new_pickup_consignments_from_draft, (rec.can_add_lrs?(current_user) || (rec.pickup? && rec.is_out_for_pickup?)) && rec.can_add_new_pickup_consignments_from_draft) if version == "2"
      op[:builder].tag!(:lr_number_generation_type, (rec&.lr_number_generation_type)) if version == "2"
      op[:builder].tag!(:leading_zeros, rec&.leading_zeros_for_lr_package_labels)
      op[:builder].tag!(:pod_verification_tries, rec&.pod_verification_tries)
      rec.trip_mandatory_documents.to_xml(builder: op[:builder],  skip_instruct: true, indent: 0, root: :trip_mandatory_documents ) if version == "2"
      rec.trip_optional_documents.to_xml(builder: op[:builder],  skip_instruct: true, indent: 0, root: :trip_optional_documents ) if version == "2"
    end

    return { only: [:id], methods: manifest_methods, procs: manifest_proc, root: :trip, include: { added_lrs: consignment_details_params(version) } }
  end

  def alter_json(hash)
    return hash unless hash.present? && hash[:trip].present? && hash[:trip][:added_lrs].present?
    hash[:trip][:lrs] = hash[:trip].delete(:added_lrs)
    hash
  end

  def details2_xml(manifest)
    manifest_methods = [:id, :number, :manifest_date, :lane_id, :lane_name, :total_chargable_weight_in_kgs, :status, :dispatch_time]
    #lr_methods = [:id, :number, :invoice_number, :chargable_weight_in_kgs]
    lr_methods = [:id, :number, :invoice_number, :chargable_weight_in_kgs, :consignor_company_name, :shipper_name,
                  :consignee_company_name, :consignee_name, :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state, :consignee_pin, :consignee_phone,
                  :number_of_packages, :cod_amount, :consignee_lat, :consignee_lng, :temperature_required]
    challan_methods = [:id, :number, :service_provider_name, :vehicle_number, 
                       :driver1_name, :driver1_mobile_number, :driver2_name, :driver2_mobile_number, 
                       :odometer_start, :odometer_end, :total_charge, :total_advance_paid]
    _challan_proc = Proc.new do |op, rec|
                      op[:builder].tag!(:vehicle_type, rec.truck_category.try(:name))
                      charges = rec.charge_line_items.where('total_charge <> 0')
                      charges.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: [:description, :total_charge, :is_tax_line], root: :charges)
                    end

    manifest.to_xml(only: [], methods: manifest_methods, root: :trip, include: { challan: { only: [], methods: challan_methods, procs: _challan_proc}, lrs: { only: [], methods: lr_methods } })
  end

  def ils_details2_xml(manifest)
    Rails.logger.info("ILS manifest in ils_details2_xml method:  #{manifest.inspect}")
    manifest_methods = [:id, :number, :manifest_date, :lane_id, :lane_name, :total_chargable_weight_in_kgs, :status, :dispatch_time, :vehicle_number, :origin_facility_id, :service_provider_id, :status, :creator_id, :is_delivery_to_customer, :truck_category_id, :trip_order_id, :last_event_type, :is_confirmed, :shipper_id, :trip_origin_city, :trip_destination_city, :billing_for, :parent_trip_id, :direct_pickup_from_customer]
    lr_methods = [:id, :number, :readable_status, :is_full_load, :request_id, :provided_service_name, :service_provider_id, :ref1, :ref2, :service_code, :delivery_vehicle_number, :tracking_hash, :original_shipper_name, :original_shipper_code, :shipper_name, :shipper_code,
      :consignor_company_id, :consignor_company_name, :consignor_address_id, :consignor_facility_name, :consignor_facility_code, :consignor_address_line1, :consignor_address_line2, :consignor_city, :consignor_state, :consignor_pin, :consignor_phone, :serving_facility_at_origin_id,
      :consignee_company_id, :consignee_company_name, :consignee_name, :consignee_address_id, :consignee_facility_name, :consignee_facility_code, :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state, :consignee_pin, :consignee_phone, :serving_facility_at_destination_id, :consignment_value_in_float, :total_charge_in_float,  :weight, :weight_measure, :volume, :volume_measure, :chargable_weight, :number_of_items, :delivered_at, :delivered_at_location, :delivered_to_contact_name, :last_event_at, :ready_for_pickup_at, :created_at, :ils_lr_create_date, :low_date, :high_date,
      :dispatch_date, :dispatch_hold_status, :dispatch_hold_release_date, :original_eta, :current_eta, :pickup_branch_code, :delivery_branch_code, :pickup_branch_facility_name, 
      :delivery_branch_facility_name, :notes, :pickup_notes, :delivery_notes, :reason_for_delay_text, :number_of_items_short, :number_of_items_damaged, :number_of_items_delivered, :tracking_status, 
      :invoice_number, :tracking_hash_url, :balance_to_pay_amount, :cod_amount, :cod_payment_details, :delivery_ref1, :delivery_ref2, :delivery_ref1_type, :delivery_ref2_type, :delivery_verification_code, :risk_at, 
                  :number_of_packages, :consignee_lat, :consignee_lng, :temperature_required]
    challan_methods = [:id, :number, :service_provider_id, :service_provider_name, :service_provider_code, :vehicle_number, :readable_state, :request_id, :ils_provided_service_name, :shipper_code, :shipper_name,
                       :driver1_name, :driver1_mobile_number, :driver2_name, :driver2_mobile_number, 
                       :odometer_start, :odometer_end, :total_charge, :total_advance_paid, :is_full_load, :vehicle_arrived_at, :delivered_at_location, :truck_category_id, :service_provider_id, :distance, :consignor_company_name, :consignor_city, :consignor_state, :consignor_pin, :consignor_phone, :consignee_company_name, :consignee_city, :consignee_state, :consignee_pin, :consignee_phone, :payment_mode, :weight, :weight_measure, :delivered_at, :last_event_at, :shipper_id, :invoice_number, :fleet_owner, :dispatch_date, :original_eta, :requestable_pickup_at, :current_eta, :created_at, :requestable_number,  :number_of_pieces, :lr_contents_count, :is_secondary, :parent_lr_id, :from_challan_id, :service_lane_id, :attached_vehicle_id, :is_closed, :creator_id, :state, :attr_vehicle_number, :distance_ran, :is_creation_form, :tracking_hash_url, :truck_category_name, :ready_for_pickup_at, :chargable_weight, :volume_measure, :volume,  ]
    consignment_invoice_methods = [:id, :invoice_number, :delivery_order_number, :invoice_date, :weight, :weight_measure, :eway_bill_number, :consolidate_eway_bill_number, :eway_bill_expiry_date, :eway_bill_status, :exempt_eway_bill_process]
    _challan_proc = Proc.new do |op, rec|
                      op[:builder].tag!(:vehicle_type, rec.truck_category.try(:id))
                      charges = rec.charge_line_items.where('total_charge <> 0')
                      charges.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: [:description, :total_charge, :is_tax_line], root: :charges)
                    end
    lr_contents_methods = [:id, :lr_id, :product_name, :units, :uom, :length, :width, :height, :created_at, :unit_type, :is_delivered, :request_id, :product_id, :inventory_reference, :weight_input, :weight_measure, :volumetric_weight_input, :volumetric_weight_input_measure ]  
    products_methods = [:id, :shipper_id, :name, :uom, :length, :width, :height, :unit_type, :unit_weight, :unit_weight_measure, :notes, :product_category_id, :display_name , :active, :uom_can_be_overridden ]
    Rails.logger.info("ILS show manifest values  #{manifest.inspect}")
    Rails.logger.info("ILS check condition: #{manifest.is_a?(Lr)}") 
    unless manifest.is_a?(Lr)
      manifest.to_xml(
        only: [],
        methods: manifest_methods,
        root: :trip,
        include: {
          challan: {
            only: [],
            methods: challan_methods,
            procs: _challan_proc
          },
          lrs: {
            only: [],
            methods: lr_methods,
            include: {
              consignment_invoice: {
                only: [],
                methods: consignment_invoice_methods
              },
              lr_contents: {
                only: [],
                methods: lr_contents_methods,
                include: {
                  product: {
                    only: [],
                    methods: products_methods
                  }
                }
              }
            }
          }
        }
      )
    else
      manifest.to_xml(
        only: [],
        methods: lr_methods,
        root: :lr,
        include: {
          challan: {
            only: [],
            methods: challan_methods,
            procs: _challan_proc
          },
          consignment_invoice: {
            only: [],
            methods: consignment_invoice_methods
          },
          lr_contents: {
            only: [],
            methods: lr_contents_methods,
              include: {
                product: {
                  only: [],
                  methods: products_methods,
                }
              }
          }
      }
    )
    end
  end

  def dispatch_manifest(manifest, challan)
    if manifest.present?
          location_type = manifest.default_event_location(@current_user) if manifest.is_a?(Manifest)
          if params[:event][:event_location].present?
            event_location = params[:event][:event_location]
          else
            event_location = challan.consignor_address_text
          end
          event_location_facility_id =  challan.consignor_address_id
          
          event_hash = {event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(manifest.class.name, Event::DISPATCHED).try(:id),
                        event_location_facility_id: event_location_facility_id, event_location: event_location,
                        occurred_at: params[:occurred_at].try(:to_datetime) || Time.now, reported_by: @current_user.try(:name), location_type: location_type, description: 'Mobile dispatch'}
          begin
            event_hash[:seal_number] = params[:event][:seal_number] if manifest.seal_number_required? 
            manifest.dispatch(event_hash)
            respond_to do |format|
              format.xml  { render :xml => manifest.to_xml(only: [:id]) }
              format.json { render :json => manifest.as_json(only: [:id]) }
            end
          rescue Exception => e
            raise APIError.new(message: "#{e.to_s}", status: APIError::RecordInvalid, code: "API00040") 
          end
          
     else
       raise APIError.new(message: "Manifest not found for this trip to dispatch", status: APIError::RecordInvalid, code: "API00040") 
    end
  end
  
  def dispatch_lr(lr,challan)
    
    if lr.present?
      if params[:event][:event_location].present?
          event_location = params[:event][:event_location]
      else
          event_location = challan.consignor_address_text
      end

      event_hash = {event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::DISPATCHED).try(:id),
                    event_location_facility_id:challan.consignor_address_id,
                    event_location: event_location,
                    occurred_at: params[:occurred_at].try(:to_datetime) || Time.now,
                    reported_by: @current_user.try(:name), 
                    location_type: lr.default_event_city(Event::DISPATCHED),
                    description: 'Mobile dispatch'

      }
      
        begin 
          lr.dispatch!(event_hash)
          respond_to do |format|
            format.xml  { render :xml => lr.to_xml(only: [:id]) }
            format.json { render :json => lr.as_json(only: [:id]) }
          end
        rescue Exception => e
          raise APIError.new(message: "#{e.to_s}", status: APIError::RecordInvalid, code: "API00040") 
        end
    else
      raise APIError.new(message: "Lr not found to dispatch", status: APIError::RecordInvalid, code: "API00040")
    end
  end

  def get_service_provider
    @service_provider = @current_user.try(:employed_by)
  end

  def set_default_format
    request.format = :json
  end

  def assign_vehicle_driver
    begin
      user = current_user
      service_provider = current_user&.company
      
      return render_error(message: "Invalid Transporter") unless service_provider

      @trip = Manifest.where(number: params["trip"]["number"]).last
      return render_error(message: "Trip Not Found!") if @trip.nil?
      @challan = Challan.where(id: params["challan"]["number"]).last || @trip&.challan
      Rails.logger.info("assign_vehicle_driver: trip: #{@trip.inspect} challan: #{@challan.inspect} user: #{current_user.inspect} service_provider: #{service_provider.inspect}")

      # If neither challan nor trip challan is found, render an error
      return render_error(message: "Challan Not Found!") if @challan.nil?

      # Get the requestable object from @challan
      requestable = @trip
      response = requestable&.procurement_request&.booked_response
      Challan.transaction do
        response.present? && service_provider.update_document_from_procurement_response(response)
        Rails.logger.info("assign_vehicle_driver: challan transaction start")
        driver1_params = [
          params["challan"]["driver1_name"],
          params["challan"]["driver1_license"],
          params["challan"]["driver1_mobile_number"],
          params["challan"]["driver1_country_code"],
          params["challan"]["driver1_dob"]
        ]
        return render_error(message: "All driver1 fields must be provided if one of them is present") if driver1_params.any?(&:present?) && !driver1_params.all?(&:present?)


        driver2_params = [
          params["challan"]["driver2_name"],
          params["challan"]["driver2_license"],
          params["challan"]["driver2_mobile_number"],
          params["challan"]["driver2_country_code"],
          params["challan"]["driver2_dob"]
        ]
        # return render_error(message: "All driver2 fields must be provided if one of them is present")  if driver2_params.any?(&:present?) && !driver2_params.all?(&:present?)

        if driver2_params.any? { |param| param.present? } # Check if at least one field is present (not nil/empty)
          unless driver2_params.all? { |param| param.present? }
            return render_error(message: "All driver2 fields must be provided if one of them is present")
          end
        end

        Rails.logger.info("assign_vehicle_driver: assign driver1 and driver2 params and ulip Integration start")
        data = @challan.new_trigger_ulip_validation(params)
        Rails.logger.info("assign_vehicle_driver: ulip Integration end data: #{data.inspect} ")
        unless data.nil?
          data = (data == "No such data exist") ? "Sarathi Validation failed Driver data not existing" : data
          return render_error(message: "error", data: data)
        end

        Rails.logger.info("assign_vehicle_driver: vehicle validation and creation start")
        @vehicle = process_vehicle(params["challan"]["vehicle_number"], @trip&.truck_category_id)
        return render_error(message: "Vehicle Not Found!")  if @vehicle.nil? 
        Rails.logger.info("assign_vehicle_driver: vehicle validation and creation end #{@vehicle.inspect}")

        Rails.logger.info("assign_vehicle_driver: driver1 validation and creation start")
        @driver1 = process_driver(params, "driver1")
        if @driver1.nil? || !@driver1.valid?
          # Log the validation errors
          Rails.logger.error("assign_vehicle_driver: driver1 not found or failed validation - #{@driver1.errors.full_messages.join(", ")}")

          # Send error response with validation error messages
          return render_error(message: "Driver1 Not Found! driver validation failed: #{@driver1.errors.full_messages.join(', ')}")
        end
        Rails.logger.info("assign_vehicle_driver: driver1 validation and creation end")

        Rails.logger.info("assign_vehicle_driver: driver2 validation and creation start")
        @driver2 = process_driver(params, "driver2")
        return render_error(message: "Driver2 Not Found!") if @driver2.nil?
        Rails.logger.info("assign_vehicle_driver: driver2 validation and creation end")


        # Assign IDs to challan
        @challan.driver1_id = @driver1&.id
        @challan.driver2_id = @driver2&.id
        @challan.vehicle_id = @vehicle&.id
        @challan.update_gps_device_id(params["challan"]["gps_device_id"]) if params["challan"]["gps_device_id"].present?
        @challan.update_pan_number!(params["challan"]["pan_number"])   if params["challan"]["pan_number"].present?
        @challan.response_id = response&.id
        @challan.request_id = response&.request_id
        # @challan.request_id = @trip&.procurement_request_id if @trip.present?
        Rails.logger.info("assign_vehicle_driver: challan saving process start")
        if @challan.save!
          @challan.reload
          @challan.compute_rate_offline
          @challan.create_and_propagate!(true)
          #test case 1
          @challan.send(:process_attached_vehicle)
          #sidekiq
          if @vehicle.present?
            if SidekiqWorker.is_worker_active?(VehicleSubscriptionWorker)
              Rails.logger.info("trips-controller---VehicleSubscriptionWorker---")
              VehicleSubscriptionWorker.perform_async(@vehicle.id, service_provider&.id, @trip&.shipper_id)
            else
              Rails.logger.info("trips-controller---delayed---")
              @vehicle.send_later(:vehicle_subscription, [service_provider&.id, @trip&.shipper_id]) if @vehicle.present?
            end
          end
          if @driver1.present?
            if SidekiqWorker.is_worker_active?(DriverSubscriptionWorker)
              Rails.logger.info("trips-controller---DriverSubscriptionWorker---")
              DriverSubscriptionWorker.perform_async(@driver1.id, service_provider&.id, @trip&.shipper_id)
            else
              Rails.logger.info("trips-controller---delayed driver_subscription---")
              @driver1.send_later(:driver_subscription, [service_provider&.id, @trip&.shipper_id]) if @driver1.present?
            end
          end
          
          @challan.create_general_event(description: "Via API: Challan details have been added successfully.")
          if SidekiqWorker.is_worker_active?(PickupDetailsMailerWorker)
            Rails.logger.info "pickup_mailer: using Sidekiq worker"
            PickupDetailsMailerWorker.perform_async(
              current_user.id,
              @challan.id,
              @trip.id
            )
          else
            Rails.logger.info "pickup_mailer: Sidekiq unavailable → falling back to DelayedJob"
            NotificationMailer.delay.pickup_details_for_user(
              current_user,
              @challan,
              @trip
            )
          end
          #NotificationMailer.delay.pickup_details_for_user(current_user, @challan, @trip)
          render_success(message: "Challan created successfully", data: @challan)
        else
          render_error(message: "Failed To Save Challan")
        end
      end
    rescue => e
      return render_error(message: "#{e.message}")
    end
  end

  def create_trip_assign_vehicle_driver(params)
    driver_params = [
        params[:challan][:vehicle_id],
        params[:challan][:driver1_id]
      ]
    @driver1 = Driver.where(id: params[:challan][:driver1_id]).last
    @driver2 = Driver.where(id: params[:challan][:driver2_id]).last
    @vehicle = Vehicle.where(id: params[:challan][:vehicle_id]).last
   return render_error(message: "Driver or vehicle details are incorrect or not found. Please verify and try again") if driver_params.any?(&:blank?) && (@driver1.nil? or @vehicle.nil?)

    begin
      user = current_user
      service_provider = user&.company
      return render_error(message: "Invalid Transporter") unless service_provider
      return render_error(message: "Trip Not Found!") if @trips.nil?
      @challan = @trips&.challan
      return render_error(message: "Challan Not Found!") if @challan.nil?
      # Log the essential data for debugging
      Rails.logger.info("assign_vehicle_driver: trip: #{@trips.inspect}, challan: #{@challan.inspect}, user: #{user.inspect}, service_provider: #{service_provider.inspect}")
      requestable = @trips
      response = requestable&.procurement_request&.booked_response
      return render_error(message: "BA is not assigned!") if response.nil?  ###
      # Use a transaction for atomicity
      Challan.transaction do
        if response.present?
          service_provider.update_document_from_procurement_response(response)
          Rails.logger.info("Assign_vehicle_driver: challan transaction started")
        end
        # Validate driver and vehicle parameters
        # Retrieve drivers and vehicle in a single query when possible

        # Assign values to challan
        @challan.driver1_id = @driver1.try(:id)
        @challan.driver2_id = @driver2.try(:id)
        @challan.vehicle_id = @vehicle.try(:id)
        @challan.driver_country_code = "IN"
        @challan.response_id = response&.id
        @challan.request_id = response&.request_id
        @challan.update_gps_device_id!(params["challan"]["gps_device_id"])
        Rails.logger.info("assign_vehicle_driver: challan saving process started")
        if @challan.save
          @challan.reload
          Rails.logger.info "---------------------challan after save: #{@challan.inspect}----"
          @vehicle.update_column(:owners_name, @challan.try(:service_provider).try(:name)) if @challan.try(:service_provider).try(:name).present?
          Rails.logger.info "-----------------owner name assigned----#{@vehicle.owners_name}--------"
          @vehicle.save(validate:false)
          # No need to reload and use create_and_propagate! in a transaction
          @challan.create_and_propagate!(true)
          #test case 1
          @challan.send(:process_attached_vehicle)
          #@vehicle.send_later(:vehicle_subscription, [service_provider&.id, @trip&.shipper_id]) if @vehicle.present?
          if @vehicle.present?
            if SidekiqWorker.is_worker_active?(VehicleSubscriptionWorker)
              Rails.logger.info("trips-controller---VehicleSubscriptionWorker---")
              VehicleSubscriptionWorker.perform_async(@vehicle.id, service_provider&.id, @trip&.shipper_id)
            else
              Rails.logger.info("trips-delayed-job---VehicleSubscriptionWorker---")

              @vehicle.send_later(:vehicle_subscription, [service_provider&.id, @trip&.shipper_id]) if @vehicle.present?
            end
          end

          @challan.create_general_event(description: "Via API: Challan details have been added successfully.")
          # NotificationMailer.delay.pickup_details_for_user(user, @challan, @trip)
          return true
        else
          return render_error(message: "Failed to save Challan")
        end
      end
    rescue => e
      Rails.logger.error("Error in create_trip_assign_vehicle_driver: #{e.message}")
      return false
    end
  end


  def process_driver(params, driver_type)
    driver_data = if driver_type == "driver1"
                    {
                      id: params["challan"]["driver1_id"],
                      name: params["challan"]["driver1_name"],
                      mobile_number: TranstechHelper.normalize_phone(params["challan"]["driver1_mobile_number"], false, params["challan"]["driver1_country_code"]),
                      license: params["challan"]["driver1_license"],
                      dob: params["challan"]["driver1_dob"],
                      country_code: params["challan"]["driver1_country_code"]
                    }
                  elsif driver_type == "driver2"
                    {
                      id: params["challan"]["driver2_id"],
                      name: params["challan"]["driver2_name"],
                      mobile_number: TranstechHelper.normalize_phone(params["challan"]["driver2_mobile_number"], false, params["challan"]["driver2_country_code"]),
                      license: params["challan"]["driver2_license"],
                      dob: params["challan"]["driver2_dob"],
                      country_code: params["challan"]["driver2_country_code"]
                    }
                  else
                      "Invalid driver type"
                  end
    driver = Driver.where(id: driver_data[:id]).first_or_initialize
    driver.assign_attributes(name: driver_data[:name],
                             mobile_number: driver_data[:mobile_number],
                             license: driver_data[:license],
                             date_of_birth: driver_data[:dob],
                             country_code: driver_data[:country_code])
    if driver.valid?
      if driver.save
        Rails.logger.info("process_driver: #{driver.inspect} created/updated successfully")
        return driver
      else
        Rails.logger.error("process_driver: Validation failed for #{driver.inspect} - #{driver.errors.full_messages.join(', ')}")
        return driver  # Return the driver object with errors attached
      end
    else
      Rails.logger.error("process_driver: Validation failed for #{driver.inspect} - #{driver.errors.full_messages.join(', ')}")
      return driver  # Return the driver object with errors attached
    end

  end

  def process_vehicle(vehicle_number, truck_category_id)
    return render_error(message: "Vehicle number blank!") if vehicle_number.blank?
    return render_error(message: "Truck category can't be blank!") if truck_category_id.blank?

    vehicle_attributes = {
      registration_number: vehicle_number,
      company_id: current_user&.company_id,
      truck_category_id: truck_category_id,
    }
     # Find the vehicle
    vehicle = Vehicle.where(registration_number: vehicle_attributes[:registration_number]).first

    # If no vehicle was found, initialize a new one
    unless vehicle
      vehicle = Vehicle.new
      vehicle.company_id = vehicle_attributes[:company_id]
      vehicle.truck_category_id = vehicle_attributes[:truck_category_id]
      vehicle.registration_number = vehicle_attributes[:registration_number]
    end

    # Save the vehicle and handle errors
    unless vehicle.save
      return render_error(message: "Failed to create vehicle: #{vehicle.errors.full_messages.join(', ')}")
    end
    vehicle
  end

  def assign_ba(params)
    if params[:challan].present?
      service_provider = ServiceProvider.find_by_id(params[:challan][:service_provider_id])
      @procurement_request = @trips.procurement_request
      get_or_create_procurement_request unless @procurement_request.present?

      status = nil
      begin
        Quote.transaction do
          if @procurement_request.book_response_now(service_provider)
            sp_response = @procurement_request.booked_response
            document = current_company.update_document_from_procurement_response(sp_response)

            if document.present?
              facility, is_primary_facility = ApplicationController.helpers.contact_facility(sp_response)
              ba_email = facility&.contact_user_email
              ba_name = facility&.contact_user_name
              if SidekiqWorker.is_worker_active?(BaMailerWorker)
                Rails.logger.info "BA email → queued in Sidekiq"
                BaMailerWorker.perform_async(
                  @procurement_request.id,
                  service_provider.id,
                  ba_email,
                  ba_name
                )
              else
                Rails.logger.info "BA email → Sidekiq unavailable, falling back to DelayedJob"
                NotificationMailer.delay.send_email_to_ba(
                  @procurement_request,
                  service_provider,
                  ba_email,
                  ba_name
                )
              end

              #NotificationMailer.delay.send_email_to_ba(@procurement_request, service_provider, ba_email, ba_name)
              @requestable.create_general_event({
                description: "BA: #{service_provider&.name} added.",
                creator_id: current_user.id
              })
              status = true
              return status
            else
              status = false
              return status
            end
          end
        end
      rescue ShipxException => exception
        invalid_record = exception
        errors = invalid_record.to_s
        status = errors
        return status
      end
    end
  end

  def get_or_create_procurement_request
    if @requestable.is_a?(Quote) || @requestable.procurement_request.blank? 
      if @requestable.class.base_class.name == 'Manifest' && @requestable.truck_category_id.to_i.zero? && 
              (@requestable.service_option.blank? || @requestable.service_option.service.is_full_load)
        store_location
        flash[:error] = 'Please assign a vehicle type first.'
        redirect_to edit_manifest_path(@requestable)
      else
        Rails.logger.info "########## procurement|start|#{current_user.email}|#{Time.now}|#{@requestable.class.name}|#{@requestable.id}"
        if @requestable.is_a?(Quote) && @requestable.quote?
          response = @requestable.responses.find(params["response_id"]) if params["response_id"].present?
          @procurement_request = @requestable.build_new_procurement_request(nil, response, current_user)
        else
          @procurement_request = @requestable.build_new_procurement_request
        end
        @procurement_request.current_user = current_user if @procurement_request
        unless @procurement_request && @procurement_request.save
          flash[:error] = "Sorry, could not create procurement request."
          redirect_to @requestable.is_a?(Lr) ? consignment_path(@requestable) :  pickup_request_path(@requestable)
        end

        if @procurement_request.is_a?(Quote) &&  @procurement_request.permissions.blank?
          @procurement_request.initialize_permissions
          @procurement_request.permissions.map(&:save)          
        end

      end
    else
      @procurement_request = @requestable.procurement_request
      if @procurement_request.requires_reprocurement?
        @procurement_request.destroy
        redirect_to procurements_path(requestable_params(@requestable))
      end
    end
  end


  def process_trip_creation_with_transaction(indifferent_params)
    success = false
    failed_lrs = {}

    begin
      ActiveRecord::Base.transaction do
        @trip = map_trip_data(indifferent_params)
        Rails.logger.info "Trip collective_create_trips 1: #{@trip.inspect}"
        raise ActiveRecord::Rollback, "Trip not saved" unless @trip&.persisted?
        @challan = map_challan_data(@trip)
        Rails.logger.info "Trip collective_create_trips 2: #{@challan.inspect}"
        raise ActiveRecord::Rollback, "Challan not saved" unless @challan&.persisted?

        @lr = map_lr_data_collective(@trip, indifferent_params)
        Rails.logger.info "Trip collective_create_trips 3: #{@lr.inspect}"
        if @lr[:failed_lrs].values.any? { |v| v.dig(:errors).present? }
          failed_lrs = @lr[:failed_lrs]
          raise ActiveRecord::Rollback, "LR validation failed"
        end

        if indifferent_params[:challan].present?
          @ba_result = assign_ba(indifferent_params)
          raise ActiveRecord::Rollback, "BA assignment failed" if @ba_result == false || @ba_result.is_a?(String)

          @vehicle_driver_result = create_trip_assign_vehicle_driver(indifferent_params)
          @parsed_response = JSON.parse(@vehicle_driver_result.first) unless [true, false].include?(@vehicle_driver_result)
          raise ActiveRecord::Rollback, "Vehicle assignment failed" if !@vehicle_driver_result.eql?(true) && @parsed_response.present?
        end

        success = true
      end
    rescue => e
      Rails.logger.error("Trip creation error: #{e.message}")
    end

    # if success
    #   DealerportalWebhookIntegration.send_success(@trip)
    #   render_trip_challan_lr_response(@trip)
    # else
    #   DealerportalWebhookIntegration.send_failure(failed_lrs)
    #   render_error(
    #     message: "Trip creation failed and rolled back",
    #     data: { failed_lrs: failed_lrs }
    #   )
    # end

    unless success
      # Cancel if records exist (rollbacks may not have been perfect due to unexpected handling)
      ref = @trip&.reference_number
      @manifest = @trip
      cancel_trip_validate(@trip, ref)
      begin
        # Manually cancel associated LRs
        @manifest.lrs.uncanceled.each do |lr|
          lr.cancel!(
          reason_for_canceling: Lr.cancel_reason_other(user.company.shipx_customer.try(:id)),
            reason_for_canceling_additional_text: "Trip creation rolled back due to error"
          )
        end

        # Update trip reference to indicate cancellation and cancel the trip
        @manifest.update_attributes(reference_number: "#{@manifest.reference_number} - Cancelled (#{Time.now.strftime("%Y-%m-%d %H:%M:%S")})")
        @manifest.cancel!
          rescue => cancel_error
        Rails.logger.error("Error while cancelling trip/challan/lrs: #{cancel_error.message}")
      end

      DealerportalWebhookIntegration.send_failure(failed_lrs, @trip)
      return render_error(
        message: "Trip creation failed and rolled back",
        data: { failed_lrs: failed_lrs }
      )
    end
    # Final success render (ensures no double render)
    render_trip_challan_lr_response(@trip) if (@trip.present? and @lr.present?) and (@ba_result.eql?(true) or @ba_result.nil? or @ba_result.class != String) and (@vehicle_driver_result.eql?(true) or @vehicle_driver_result.class != String and (@parsed_response.nil? ))
    if SidekiqWorker.is_worker_active?(SendSuccessWebhookWorker)
      Rails.logger.info("TripCreation---Webhook---SendSuccessWebhookWorker---")
      SendSuccessWebhookWorker.perform_at(3.minutes.from_now, @trip&.id)
    else
      Rails.logger.info("TripCreation---Webhook---Fallback to DelayedJob---")
      @trip.send_later_at(3.minutes.from_now, :send_success_webhook)
    end
    # DealerportalWebhookIntegration.send_success(@trip)
  end

  def cancel_trip_validate(trip, ref)
    @manifest = trip
    raise ShipxException.new("Cancel Trips unable to find trip by reference: #{ref}", trip) if @manifest.blank?
    raise ShipxException.new("Cancel Trips already Procured: #{@manifest.number}, #{ref}", trip) if @manifest.challan.present?
    raise ShipxException.new("Cancel Trips is not valid to cancel: #{@manifest.number}, #{ref}", trip) unless @manifest.cancelable?
    invalid_lrs = @manifest.lrs.uncanceled.select{|lr| !((lr.created? || lr.pickup_recorded?) && lr.requestable.blank?) }
    raise ShipxException.new("Cancel Trips, Unable to Cancel Lrs: #{invalid_lrs.map{|lr| {number: lr.number, ref1: lr.ref1, invoice_number: lr.invoice_number}}}", self) if invalid_lrs.present?
  end

  def load_default_product_id(service_provider_id)
    config = YAML.load_file(Rails.root.join("config", "assign_invoice_params.yml"))[Rails.env]
    case service_provider_id
    when 461511
      config["inbound_default_product_id"]
    when 485033
      config["outbound_default_product_id"]
    else
      config["mll_default_product_id"]
    end
  end

end