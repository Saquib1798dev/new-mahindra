class Integration::ResponsesController < Integration::IntegrationsController 
  before_filter :authenticate_api_user
  before_filter :only => [:record_pickup] {|c| c.api_authorize_filter(:execute_record_pickup_api) }
  before_filter :service_provider_login_required
  before_filter :authorize_record_pick_api_user

  include ApplicationHelper

  def record_pickup
    request = @response.try(:request)
    requestable = request.try(:requestable)
    company = @response.try(:shipper)
    @flag = false
    
    c_attrs  = get_attributes_for_create_challan_or_secondary_lr(params, request)
    Response.transaction do
      if requestable.is_a?(Lr) && requestable.outsourced?

         lr_attrs = get_attributes_to_update_lr(params, requestable)
         ci_attrs = get_attributes_for_assign_invoice(params)
         assign_invoice_for_consignments(ci_attrs, requestable)

        @document = request.record_pickup(c_attrs, lr_attrs)
      else
        @document = company.build_document_from_procurement_response(@response)
        @document.assign_attributes(c_attrs)
        @document.create_and_propagate!
      end
    end

      if params[:document][:dispatch_flag]
        dispatch_datetime = params[:document][:dispatch_date]
        _dispatch_datetime = Time.parse(dispatch_datetime) if dispatch_datetime.present?
        begin
         @flag = @document.dispatch_requestable(current_company, nil, _dispatch_datetime)
        rescue Exception => e
        end
      end

    if @document.present?
      type = @document.type
      respond_to do |format|
        xml_data = @document.to_xml(only: [:id], :methods => [:number] , procs: get_proc, root: type)
        format.xml { render xml: xml_data }
        format.json { render json: Hash.from_xml(xml_data).to_json }
      end
    end
  end

  def get_attributes_for_create_challan_or_secondary_lr(attrs, request)
    requestable = request.try(:requestable)

    _attrs  = attrs[:document][:lr].present? ? attrs[:document].except(:lr) : attrs[:document]

    c_attrs = Hash.new
    c_attrs[:should_generate_lr_number] = true if manual_challan_or_lr_number_not_required?(requestable) && @response.auto_generate_lr_number?

    if request.is_full_load
      vehicle = Vehicle.find_by_registration_number(_attrs[:vehicle_number])
      attached_vehicle = vehicle.active_attached_vehicle_for(@response.service_provider_id, request.requester_id).first if vehicle.present?

      c_attrs[:attr_vehicle_number] = _attrs[:vehicle_number]
      c_attrs[:vehicle_id] = vehicle.try(:id)
      c_attrs[:attr_engine_number] = _attrs[:engine_number].presence || vehicle.try(:engine_number)
      c_attrs[:attr_chasis_number] = _attrs[:chasis_number].presence || vehicle.try(:chasis_number)
      c_attrs[:attr_permit_number] = _attrs[:permit_number].presence || vehicle.try(:permit_number)
      c_attrs[:attr_insurance_number] = _attrs[:insurance_number].presence ||  vehicle.try(:insurance_number)
      c_attrs[:attr_insurance_with]   =  _attrs[:insurance_with].presence  ||  vehicle.try(:insurance_with)
      
      c_attrs[:fleet_owner] = _attrs[:fleet_owner].presence || @response.service_provider.try(:name)
      c_attrs[:fleet_owner_contact] =  _attrs[:fleet_owner_contact].presence || contact_details(@response, "/ ", false)

      c_attrs[:attr_gps_device_id] = get_gps_id(_attrs[:gps_device_name], _attrs[:gps_device_service_provider_name], _attrs[:gps_device_service_provider_code])

      driver = get_driver(_attrs)
      c_attrs[:driver1_id] = driver.try(:id)
      c_attrs[:driver_mobile_number] = _attrs[:driver_mobile_number].presence || driver.try(:mobile_number)
      c_attrs[:transport_order_extension_attributes] = {:is_market_vehicle => @response.service_provider.try(:is_broker?) }
      c_attrs[:is_creation_form] = true
    end
    c_attrs[:number] = c_attrs[:should_generate_lr_number].blank?  ? _attrs[:number] : ""
    c_attrs
  end

  def get_proc
    Proc.new do |op, rec|
      op[:builder].tag!('status', get_status)
    end
  end

  def get_status
    @flag ? "Dispatched" : @document.try(:status)
  end

  def get_attributes_to_update_lr(attrs, requestable)
    _attrs  = attrs[:document][:lr]
    shipper = requestable.try(:shipper)
    service_provider = requestable.try(:service_provider)

    lr_attrs = Hash.new
    consignee_company, consignee_facility = shipper.get_customer_and_facility_for(_attrs['consignee_company_id'], _attrs['consignee_company_code'], _attrs['consignee_company_name'], nil, _attrs['consignee_facility_code'], _attrs['consignee_facility_name'])
    lr_attrs[:consignee_company_id] = consignee_company.try(:id) if consignee_company.present?
    lr_attrs[:consignee_company_name] = consignee_company.try(:name) if consignee_company.present?
    lr_attrs[:consignee_address_id] = consignee_facility.try(:id)  if consignee_facility.present?
    lr_attrs[:consignee_address_line1] = _attrs[:consignee_address_line1].presence || consignee_facility.try(:address_line1) if _attrs[:consignee_address_line1].present? || consignee_facility.present? 
    lr_attrs[:consignee_address_line2] = _attrs[:consignee_address_line2].presence || consignee_facility.try(:address_line2) if _attrs[:consignee_address_line2].present? || consignee_facility.present?
    lr_attrs[:consignee_city]  = _attrs[:consignee_city].presence || consignee_facility.try(:city)   if _attrs[:consignee_city].present? || consignee_facility.present?
    lr_attrs[:consignee_state] = _attrs[:consignee_state].presence || consignee_facility.try(:state) if _attrs[:consignee_state].present? || consignee_facility.present?
    lr_attrs[:consignee_pin]   = _attrs[:consignee_pin].presence || consignee_facility.try(:pin)     if _attrs[:consignee_pin].present? || consignee_facility.present?

    lr_attrs[:weight] = _attrs[:weight] if _attrs[:weight].present?
    lr_attrs[:volume] = _attrs[:volume] if _attrs[:volume].present?

    weight_measure = get_weight_uom(_attrs[:weight_measure]) if _attrs[:weight_measure].present?
    lr_attrs[:weight_measure] = weight_measure if weight_measure.present?
    volume_measure = get_volume_uom(_attrs[:volume_measure]) if _attrs[:volume_measure].present?
    lr_attrs[:volume_measure] = volume_measure if volume_measure.present?
    n = 0
    lr_attrs[:lr_contents_attributes] = Hash.new

     requestable.try(:lr_contents).each do |content|
     consignment_content_attrs = _attrs['consignment_content']
     product = content.product

       [consignment_content_attrs].flatten.each do |content_attrs|
        product_name = content_attrs[:product_name]
        units        = content_attrs[:units]
        if product_name.present? &&  (product_name.downcase == product.name.downcase || product_name.downcase == content.product_name.downcase)
        lr_attrs[:lr_contents_attributes]["#{n}"] = {"id" => content.try(:id),
                                                     "units" => content_attrs[:units]
                                                    }
         n = n + 1
        else
          raise APIError.new(message: "Unable to find product #{content_attrs[:product_name]}", status:APIError::RecordInvalid) if units.present?
        end
      end
     end
     lr_attrs
  end

  def assign_invoice_for_consignments(ci_attrs, consignment)
    return nil if ci_attrs.blank? || consignment.blank?
    validate_for_assign_invoice(ci_attrs, consignment)

    consignment.update_consignment_invoices_table!(ci_attrs)
  end

  def validate_for_assign_invoice(ci_attrs, consignment)
    errors = []

      number_of_records = ci_attrs.size
      in_count = ci_attrs.map{|a| a['invoice_number']}.compact.count
      do_numbers = ci_attrs.map{|a| a['delivery_order_number']}.compact
      don_count = do_numbers.compact.count
    
      errors << "Invoice number is mandatory" if in_count < number_of_records

      raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
  end

  def get_attributes_for_assign_invoice(attrs)
      ci_attrs_arr = []

      _attrs = attrs[:document][:lr]
     [_attrs[:consignment_invoice]].flatten.each { |ci_attr|  ci_attrs_arr << ci_attr if  ci_attr.present? && ci_attr.values.compact.present? }
      ci_attrs_arr1 = []
      ci_attrs_arr.flatten.each do |a|
        invoice_date =  a['invoice_date'].present? ? TranstechHelper.sanitize_str(a['invoice_date']) : Time.now
        o = OpenStruct.new(:delivery_order_number => TranstechHelper.sanitize_str(a['delivery_number']), :invoice_number => TranstechHelper.sanitize_str(a['invoice_number']),:eway_bill_number => TranstechHelper.sanitize_str(a['eway_bill_number']),:added_by => a['added_by'], :consolidate_eway_bill_number => TranstechHelper.sanitize_str(a['consolidate_eway_bill_number']), :eway_bill_expiry_date => TranstechHelper.sanitize_str(a['eway_bill_expiry_date']), :invoice_date => invoice_date, :invoice_value => a['invoice_value'], :pickable_units => a['pickable_units'], :cod_amount => a['cod_amount'], :weight => a['weight'].to_f, :weight_measure => a['weight_measure'], :volumetric_weight => a['billable_weight'].to_f)
        ci_attrs_arr1 << {:delivery_order_number => o.delivery_order_number, :invoice_number => o.invoice_number,:eway_bill_number => o.eway_bill_number, :consolidate_eway_bill_number => o.consolidate_eway_bill_number, :eway_bill_expiry_date => o.eway_bill_expiry_date , :added_by => o.added_by, :invoice_date => o.invoice_date.try(:to_date), :invoice_value => o.invoice_value, :cod_amount => o.cod_amount,:pickable_units =>o.pickable_units, :weight =>o.weight,:weight_measure => o.weight_measure,:volumetric_weight => o.volumetric_weight}.with_indifferent_access
      end
      all_do_numbers = ci_attrs_arr1.map{|a| a[:delivery_order_number]}.compact.uniq
      return  ci_attrs_arr1
  end

  def manual_challan_or_lr_number_not_required?(requestable)
    requestable.present? && requestable.is_a?(Lr) && !requestable.is_full_load?
  end

  def manual_vhc_number_required?(requestable, attached_vehicle)
    attached_vehicle.blank? && requestable.present? && requestable.is_a?(Lr) && requestable.is_full_load? && requestable.outsourced? 
  end

  private

   def get_gps_id(gps_device_name, gps_device_sp_name, gps_device_sp_code)
    return nil unless gps_device_name.present?
    gps_devices = GpsDevice.where(identifier: gps_device_name).preload(:service_provider).all
    raise APIError.new(message: "Unable To Find Gps Device", status:APIError::RecordInvalid) if gps_devices.size == 0

    gps_devices = gps_devices.select { |gps| gps.service_provider&.code.to_s.downcase == gps_device_sp_code.downcase } if gps_device_sp_code.present?
    gps_devices = gps_devices.select { |gps| gps.service_provider&.name.to_s.downcase == gps_device_sp_name.downcase } if gps_device_sp_name.present?

    gps_devices = gps_devices.select { |gps|  @response.shipx_customer.vendors.where(id: gps.service_provider_id).present? } if @response.shipx_customer.present?

    if gps_devices.count == 1
      gps_devices.last.try(:id)
    else
      raise APIError.new(message: "Unable To Find Gps Device", status:APIError::RecordInvalid)
    end
  end

  def get_driver(attrs)
    return nil if attrs[:driver_mobile_number].blank?
    mobile_number, driver_name = TranstechHelper.normalize_phone(attrs[:driver_mobile_number]), attrs[:driver_name]
    driver = Driver.where("company_id is null AND mobile_number = ?", mobile_number).last
    driver = Driver.create(name: driver_name, mobile_number: mobile_number) if driver.blank? && TranstechHelper.valid_mobile_number?(mobile_number) && driver_name.present?
    raise APIError.new(message: "Driver Number is Invalid", status: APIError::RecordInvalid) if driver.blank? && attrs[:vehicle_number].present?
    driver
  end

  def get_weight_uom(in_value)
    Request::ROAD_WEIGHT_MEASURES.detect { |wm| wm.downcase == in_value.try(:downcase) }
  end

  def get_volume_uom(in_value)
    Request::ROAD_VOLUME_MEASURES.detect { |vm| vm.downcase == in_value.try(:downcase) }
  end

  def authorize_record_pick_api_user
    @response = QuoteServiceProviderResponse.where(id: params[:id], is_booked: true).last if params[:id].present?
    raise APIError.new(message: "Unable To Find Boooked Response", status:APIError::RecordInvalid) unless @response.present?
    raise APIError.new(message: "Access Denied", status:APIError::RecordInvalid, code:"AUTH0002") unless [@response.service_provider, @response.shipper].include?(current_user.employed_by)
  end
end
