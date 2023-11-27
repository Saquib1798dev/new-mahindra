class PickupRequestImport < BaseImport
  FIELDS = { 'service_provider_id'       => {modifier: proc{|i,x,v| i.get_service_provider_id}},
             'creator_id'                => {modifier: proc{|i,x,v| i.file_upload_user_id}},
             'created_through_message'   => {modifier: proc{|i,x,v| "through import (#{i.document_file_name})"}},
             'current_user'              => {modifier: proc{|i,x,v| i.get_current_user(v['creator_id'])}},
             'shipper_id'                => {modifier: proc{|i,x,v| i.shipper_id}},

             'consignor_company_id'      => {title: 'ConsignorCompanyCode', modifier: proc{|i,x,v| i.get_customer_id(x, v['consignor_company_name'])}},
             'consignor_company_name'    => {title: 'ConsignorCompanyName'},
             'consignor_address_id'      => {title: 'ConsignorFacilityCode'},
             'consignor_facility_name'   => {title: 'ConsignorFacilityName'},
             'origin_city'               => {title: 'ConsignorCity', modifier: proc{|i,x,v| i.get_city_name(x, v['origin_state'])}},
             'origin_state'              => {title: 'ConsignorState'},
             'pickup_pincode'            => {title: 'ConsignorPin'},
             'consignor_name'            => {title: 'ConsignorName'},
             'consignor_phone'           => {title: 'ConsignorPhone', modifier: proc{|i,x,v| i.normalize_phone(x)}},
             'consignor_user_id'         => {title: 'ConsignorContactName', modifier:proc{|i,x,v| i.get_user_id(v['consignor_company_id'],v['consignor_name'],v['consignor_phone'])}},

             'consignee_company_id'      => {title: 'ConsigneeCompanyCode', modifier: proc{|i,x,v| i.get_customer_id(x, v['consignee_company_name'])}},
             'consignee_company_name'    => {title: 'ConsigneeCompanyName'},
             'consignee_address_id'      => {title: 'ConsigneeFacilityCode'},
             'consignee_facility_name'   => {title: 'ConsigneeFacilityName'},
             'destination_city'          => {title: 'ConsigneeCity', modifier: proc{|i,x,v| i.get_city_name(x, v['destination_state'])}},
             'destination_state'         => {title: 'ConsigneeState'},
             'delivery_pincode'          => {title: 'ConsigneePin'},
             'consignee_name'            => {title: 'ConsigneeName'},
             'consignee_phone'           => {title: 'ConsigneePhone', modifier: proc{|i,x,v| i.normalize_phone(x)}},
             'consignee_user_id'         => {title: 'ConsignorContactName', modifier:proc{|i,x,v| i.get_user_id(v['consignee_company_id'],v['consignee_name'],v['consignee_phone'])}},

             'weight'                    => {title: 'ActualWeight', accumulate: true},
             'weight_measure'            => {title: 'WeightUOM', modifier: proc{|i,x,v| i.get_weight_uom(x)}},
             'service_option_id'         => {title: 'Service', mandatory: true, modifier: proc{|i,x,v| i.get_service_option_id(x, v)}},
             'truck_category_id'         => {title: 'VehicleType', modifier: proc{|i,x,v| i.get_vehicle_category(x)}},

             'product_id'                => {submodel: 'consignment_contents', line: true, modifier: proc{|i,x,v| i.get_product_id(v)}},
             'product_display_name'      => {title: 'ProductDisplayName', line: true, submodel: 'consignment_contents'},
             'description'               => {title: 'ProductName', line: true, submodel: 'consignment_contents',modifier: proc{|i,x,v| i.get_product_name(v)}},
             'units'                     => {title: 'Quantity', line: true, submodel: 'consignment_contents'},
             'unit_type'                 => {title: 'QtyUOM', line: true, submodel: 'consignment_contents'},
             'inventory_reference'       => {title: 'InventoryReference', line: true, submodel: 'consignment_contents'},
             'length'                    => {title: 'Length', line: true, submodel: 'consignment_contents'},
             'width'                     => {title: 'Width', line: true, submodel: 'consignment_contents'},
             'height'                    => {title: 'Height', line: true, submodel: 'consignment_contents'},
             'dimensional_uom'           => {title: 'DimensionUOM', line: true, submodel: 'consignment_contents', modifier: proc{|i,x,v| i.get_dimension_uom(x)}},

             'ready_for_pickup_at'       => {title: 'RequestDate', mandatory: true},
             'pickup_request_type'       => {title: 'PickupRequestType', mandatory: true},
             'invoice_number'            => {title: 'ReferenceNumber', mandatory: true},
             'additional_notes'          => {title: 'AdditionalNotes'},
             'additional_contact_name'   => {title: 'AdditionalContactName'},
             'additional_mobile'         => {title: 'AdditionalMobile', modifier: proc{|i,x,v| i.normalize_phone(x)}},
             'additional_email'          => {title: 'AdditionalEmail'},
             'number_of_trucks_required' => {title: 'NumberOfTrucksRequired'},
             'target_price'              => {title: 'TargetPrice'},
             'pickup_request_only'       => {submodel: 'consignment_contents', line: true, modifier: proc{|i,x,v| i.pickup_request_only(v)} },
             'skip_unit_validation'      => {submodel: 'consignment_contents', line: true, modifier: proc{|i,x,v| i.skip_unit_validation(v)}}
           }

  CONFIG = { model: Quote,
             type: :transaction,
             row_modifiers: [proc {|i, v| i.row_modifier(v)}]
           }

  def get_service_provider_id
    current_service_provider.try(:id)
  end


  def get_current_user(creator_id)
    User.find_by_id(creator_id)
  end

  def get_customer_id(id_or_code, name)
    shipper.present? && shipper.get_customer_id_for(sanitize_xlsx_str(id_or_code), name, true)
  end

  def skip_unit_validation(v)
    is_full_load = ServiceOption.find_by_id(v['service_option_id']).try(:is_full_load_service?).present?
       v['skip_unit_validation'] = true if is_full_load
  end

  def pickup_request_only(v)
    return v['pickup_request_only'] = false unless v['pickup_request_type'].present? 
    return v['pickup_request_only'] = false if v['pickup_request_type'] == Quote::SYSTEM_TYPE_VEHICLE
    
    current_company_id = get_current_user(v['creator_id']).try(&:company_id)
    cc = CategoryCode.where(category: "RequestType", name: v['pickup_request_type'], company_id: current_company_id).last 

    v['pickup_request_only'] = cc.present? && cc.require_pickup_request_only?
  
  end

  def get_user_id(company_id, name, mobile_number)
    return nil unless company_id.present? && (name.present? || mobile_number.present?)
    users = User.where(company_id: company_id)
    users = users.where(name: TranstechHelper.sanitize_xlsx_str(name)) if name.present?
    users = users.where(mobile_number: normalize_phone(mobile_number)) if mobile_number.present?
    users = users.all
    users.size == 1 ? users.first.try(:id) : nil
  end

  def get_weight_uom(in_value)
    Request::ROAD_WEIGHT_MEASURES.detect { |wm| wm.downcase == in_value.try(:downcase) }
  end

  def get_service_option_id(code, v)
    return nil if code.blank? || current_service_provider.blank?
    _pso = current_service_provider.associated_service_options.reject(&:is_disabled?)
    _pso = _pso.reject{ |pso| pso.provided_service.service_for == ProvidedService::BUY_SIDE}
    _pso = _pso.select{ |ps| ps.name.match(Regexp.new(Regexp.escape(sanitize_xlsx_str(code).to_s.strip.gsub(/\s+/, " ")).gsub(/\\ /, "\\s+"), true)) }
    _pso = _pso.select{|ps| ps.name.downcase == code.downcase} if _pso.size > 1
    _pso.size == 1 ? _pso.first.service_option_id : nil
  end

  def get_vehicle_category(name)
    return nil if name.blank? || current_service_provider.blank?
    tc = current_service_provider.truck_categories.select{|a| a.name.match(Regexp.new(Regexp.escape(sanitize_xlsx_str(name).to_s), true))}
    tc = tc.select { |tc| tc.name.downcase == name.downcase } if tc.size > 1
    tc = tc.select { |tc| tc.name == name } if tc.size > 1
    tc.size == 1 ? tc.first.truck_category_id : nil
  end

  def get_product_name(v)
    description = v['product_display_name'].presence || v['product_name']
  end  

  def get_dimension_uom(v)
    ConsignmentContent::ROAD_DIMENSIONAL_UOM_TYPES.detect { |c| c.to_s.downcase == v.to_s.downcase }.presence || v
  end

  def get_product_id(v)
    consignor_company = Company.find_by_id v['consignor_company_id']
    consignee_company = Company.find_by_id v['consignee_company_id']
    product_name = sanitize_xlsx_str(v['product_name'].presence || v['description']).to_s.strip
    product = Product.find_product([shipper], product_name).presence ||
                Product.find_product([current_service_provider, consignor_company, consignee_company, creator_company, Company.transtech].compact.uniq, product_name)
    product.try(:id)
  end

  def row_modifier(values)
    set_service_data(values)
    consignor_company_id              = sanitize_xlsx_str(values['consignor_company_id'])
    consignee_company_id              = sanitize_xlsx_str(values['consignee_company_id'])

    values['origin_facility_id']      = consignor_company_id.present? ? Facility.get_facility_id_for(consignor_company_id, sanitize_xlsx_str(values['consignor_address_id']), sanitize_xlsx_str(values['consignor_facility_name'])) : nil
    values['destination_facility_id'] = consignee_company_id.present? ? Facility.get_facility_id_for(consignee_company_id, sanitize_xlsx_str(values['consignee_address_id']), sanitize_xlsx_str(values['consignee_facility_name'])) : nil
    values['pickup_pincode']          = sanitize_xlsx_str(values['pickup_pincode'])
    values['delivery_pincode']        = sanitize_xlsx_str(values['delivery_pincode'])
    if values['origin_facility_id'].blank?
      values['origin_input'] = [values['origin_city'], values['origin_state']].compact.join(', ')
      values['pickup_area']  = values['pickup_pincode']
    end

    if values['destination_facility_id'].blank?
      values['destination_input'] = [values['destination_city'], values['destination_state']].compact.join(', ')
      values['delivery_area']     = values['delivery_pincode']
    end

    values['is_pickup_request']       = true
    values['pickup_request_transporter_id']       = values['service_provider_id']
    values['is_service_provider_created_request'] = true
  end

  def set_service_data(values)
    values['is_full_load'] = ServiceOption.find_by_id(values['service_option_id']).try(:is_full_load_service?).present?
    values['number_of_trucks_required'] = (values['is_full_load'] && values['number_of_trucks_required'].to_f > 0) ? values['number_of_trucks_required'] : 1
  end

private
  def current_service_provider
    return @current_service_provider if @current_service_provider.present?
    @current_service_provider = ServiceProvider.find_by_id(service_provider) if service_provider.present?
    @current_service_provider = creator_company if @current_service_provider.blank? && creator_company.is_a?(ServiceProvider)
    @current_service_provider
  end

end
