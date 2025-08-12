class LrImport < BaseImport
  FIELDS = { 'number'                    => {title: 'LRNumber'},
             'delivery_order_number'     => {title: 'DeliveryNumber', type: :string,line: true, submodel: 'consignment_invoice', sub_primary: true},
             'is_draft'                  => {title: 'IsDraft', type: :boolean,line: true, submodel: 'transport_order_extension'},
             'invoice_number'            => {title: 'InvoiceNumber',submodel: 'consignment_invoice', line: true, sub_primary: true},
             'service_provider_id'       => {modifier: proc{|i,x,v| i.creator_company_id}},
             'creator_id'                => {modifier: proc{|i,x,v| i.file_upload_user_id}},
             'shipper_id'                => {modifier: proc{|i,x,v| i.shipper_id}},
             'created_through_message'   => {modifier: proc{|i,x,v| "through import (#{i.document_file_name})"}},
             'is_drop_to_door'           => {modifier: proc{|i,x,v| "true"}},
             'invoice_date'              => {title: 'InvoiceDate',type: :date, submodel: 'consignment_invoice', line: true},
             'ref1'                      => {title: 'Ref 1', accumulate: true},
             'ref2'                      => {title: 'Ref 2', accumulate: true},
             'consignor_company_id'      => {title: 'ConsignorCompanyCode', modifier: proc{|i,x,v| i.get_customer_id(x, v['consignor_company_name'])}},
             'consignor_company_name'    => {title: 'ConsignorCompanyName'},
             'consignor_address_line1'   => {title: 'ConsignorAddressLine1'},
             'consignor_address_line2'   => {title: 'ConsignorAddressLine2'},
             'consignor_address_line3'   => {title: 'ConsignorAddressLine3'},
             'consignor_city'            => {title: 'ConsignorCity', modifier: proc{|i,x,v| i.get_city_name(x, v['consignor_state'])}},
             'consignor_state'           => {title: 'ConsignorState', modifier: proc{|i,x,v| i.get_state(x)}},
             'consignor_pin'             => {title: 'ConsignorPin'},
             'consignor_name'            => {title: 'ConsignorName'},
             'consignor_phone'           => {title: 'ConsignorContact', modifier: proc{|i,x,v| i.normalize_phone(x)}},
             'consignor_address_id'      => {title: 'ConsignorFacilityCode'},
             'consignor_facility_name'   => {title: 'ConsignorFacilityName'},
             'consignee_company_id'      => {title: 'ConsigneeCompanyCode', modifier: proc{|i,x,v| i.get_customer_id(x, v['consignee_company_name'])}},
             'consignee_company_name'    => {title: 'ConsigneeCompanyName'},
             'consignee_address_line1'   => {title: 'ConsigneeAddressLine1'},
             'consignee_address_line2'   => {title: 'ConsigneeAddressLine2'},
             'consignee_address_line3'   => {title: 'ConsigneeAddressLine3'},
             'consignee_city'            => {title: 'ConsigneeCity', modifier: proc{|i,x,v| i.get_city_name(x, v['consignee_state'])}},
             'consignee_state'           => {title: 'ConsigneeState', modifier: proc{|i,x,v| i.get_state(x)}},
             'consignee_pin'             => {title: 'ConsigneePin'},
             'consignee_name'            => {title: 'ConsigneeName'},
             'consignee_phone'           => {title: 'ConsigneeContact', modifier: proc{|i,x,v| i.normalize_phone(x)}},
             'consignee_address_id'      => {title: 'ConsigneeFacilityCode'},
             'consignee_facility_name'   => {title: 'ConsigneeFacilityName'},
             'notes'                     => {title: 'Notes'},
             'provided_service_option_id' => {title: 'Service', mandatory: true, modifier: proc{|i, x,v| i.get_service_option_id(x)}},
             'special_service_id'        => {title: 'Special Service', submodel: 'special_service_lines', line: true, sub_primary: true, modifier: proc{|i,x,v| i.get_special_service_id(x, v['provided_service_option_id'])}},
             'ready_for_pickup_at'       => {title: 'LRDate',type: :datetime},
             'weight'                    => {title: 'ActualWeight', accumulate: true},
             'weight_measure'            => {title: 'WeightUOM', modifier: proc{|i,x,v| i.get_weight_uom(x)}},
             'volumetric_weight_input'   => {title: 'BillableWeight', accumulate: true},
             'volumetric_weight_input_measure'   => {title: 'BillableWeightUOM', modifier: proc{|i,x,v| i.get_volumetric_weight_uom(x, v['weight_measure'])}},
             'volume'                    => {title: 'Volume', accumulate: true},
             'volume_measure'                => {title: 'VolumeUOM', modifier: proc{|i,x,v| i.get_volume_uom(x)}},
             'added_by'                  => {submodel: 'consignment_invoice', line: true},
             'invoice_value'             => {title: 'InvoiceValue',type: :float,submodel: 'consignment_invoice', line: true},
             'cod_amount'                => {title: 'CODAmount',type: :float,submodel: 'consignment_invoice', line: true},
             'pickable_units'            => {title: 'PickableUnits',type: :float,submodel: 'consignment_invoice', line: true},
             'secondary_service_provider_id'   => {title: 'BA', modifier: proc{|i,x,v| i.get_vendor_id(x, x)}},
             'product_id'                => {submodel: 'lr_contents', line: true, modifier: proc{|i,x,v| i.get_product_id(v)}},
             'product_name'              => {title: 'ProductName', line: true, submodel: 'lr_contents',modifier: proc{|i,x,v| i.get_product_name(v['product_display_name'],v['product_name'])}},
             'product_display_name'      => {title: 'ProductDisplayName', line: true, submodel: 'lr_contents'},
             'inventory_reference'       => {title: 'InventoryReference', line: true, submodel: 'lr_contents', modifier: proc{|i,x,v| x.to_s}},
             'line_delivery_order'       => {cname: 'delivery_order_number', line: true, submodel: 'lr_contents', modifier: proc{|i,x,v| v['delivery_order_number']}},
             'units'                     => {title: 'Quantity', line: true, submodel: 'lr_contents'},
             'unit_type'                 => {title: 'QtyUOM', line: true, submodel: 'lr_contents'},
             'length'                    => {title: 'Length', line: true, submodel: 'lr_contents'},
             'width'                     => {title: 'Width', line: true, submodel: 'lr_contents'},
             'height'                    => {title: 'Height', line: true, submodel: 'lr_contents'},
             'uom'                       => {title: 'UOM', line: true, submodel: 'lr_contents'},
             'vehicle_number'            => {title: 'Vehicle Number'},
             'truck_category_id'         => {title: 'Vehicle Type', modifier: proc{|i, x, v| i.get_vehicle_category(x)}},
             'driver_name'               => {title: 'DriverName'},
             'driver1_id'                => {title: 'DriverMobileNumber', modifier: proc{|i, x, v| i.get_driver_id(x, v)}},
             'ba_lr_number'              => {title: 'BA LR Number', type: :string},
             'dispatch_date_and_time'    => {title: 'Dispatched Date and Time', type: :datetime},
             'attr_seal_number'          => {title: 'Seal Number'},
             'attr_seal_number2'         => {title: "Seal Number2"},
             'from_challan_id'           => {title: 'From Challan', type: :integer},
             'payment_mode'              => {title: 'Payment Mode', modifier: proc{|i,x,v| i.get_payment_mode(x)}},
             'appointment_slot_id'       => {submodel: 'transport_order_extension',modifier: proc{|i,x,v| i.get_slot_id(v)}},
             'appointment_slot_date'     => {title: 'Slot Date', type: :date, line: true, submodel: 'transport_order_extension',modifier: proc{|i,x,v| i.get_slot_date(v)} },
             'appointment_slot_name'     => {title: 'Slot Name'},
             'appointment_slot_company'  => {title: 'Slot Company Code'},
             'eway_bill_number'          => {title: 'EwayBillNumber', type: :string, submodel: 'consignment_invoice', line: true},
             'eway_bill_expiry_date'     => {title: 'EwayBillExpiryDate', type: :date, submodel: 'consignment_invoice', line: true},
             'consolidate_eway_bill_number'=> {title: 'ConsolidateEwayBillNumber', type: :string, submodel: 'consignment_invoice', line: true},
             'vendor_pan_number'         => {title: 'Vendor PAN Number', type: :string},
             'consignment_type'          => {title: 'Consignment Type', submodel: 'transport_order_extension',modifier: proc{|i,x,v| i.get_consignment_type(x)}},
             'risk_at'                   => {title: 'Risk', submodel: 'transport_order_extension',modifier: proc{|i,x,v| x.to_s.downcase}},
             'request_id'                => {title: 'QuoteId', type: :integer}
           }

  CONFIG = { model:         Lr, 
             type:          :transaction, 
             save_method:   :create_with_secondary!,
             row_modifiers: [proc {|i, v| i.assign_facility_ids(v)}, proc {|i, v| i.default_invoice_data(v)}, proc {|i, v| i.assign_city_and_state(v)}, proc {|i, v| i.get_request_id(v)}]
           }

  def get_customer_id(id_or_code, name)
    shipper.present? && shipper.get_customer_id_for(sanitize_xlsx_str(id_or_code), name, true)
  end


  def get_vendor_id(id_or_code, name)
    creator_company.present? && creator_company.get_vendor_id_for(sanitize_xlsx_str(id_or_code), name, false)
  end

  def get_service_option_id_old(code)
    return nil if code.blank?
    _pso = provided_service_options.select { |ps| ps.name.match(Regexp.new(Regexp.escape(sanitize_xlsx_str(code).to_s.strip.gsub(/\s+/, " ")).gsub(/\\ /, "\\s+"), true)) }.compact
    _pso = _pso.select{|ps| ps.name.downcase == code.downcase} if _pso.size > 1
    _pso.size == 1 ? _pso.first.id : nil
  end

  # this was the new code added when the service option found the multiple not handle the condition # occur in only oubound
  def get_service_option_id(code)
    return nil if code.blank?
    _pso = provided_service_options.select { |ps| ps.name.match(Regexp.new(Regexp.escape(sanitize_xlsx_str(code).to_s.strip.gsub(/\s+/, " ")).gsub(/\\ /, "\\s+"), true)) }.compact
    if creator_company&.id.in?([461511, 2])
      _pso = _pso.select{|ps| ps.name.downcase == code.downcase} if _pso.size > 1
      matched_id = _pso.size == 1 ? _pso.first.id : nil
      Rails.logger.info "if Creator Company: #{creator_company&.id}, _pso : #{_pso.inspect}"
    else
      # If multiple match, filter by exact service_option name
      if _pso.size > 1
        _pso = _pso.select { |ps| ps.service_option.name.downcase == code.downcase }
      end
      matched_id = _pso.size == 1 ? _pso.first.service_option_id : nil
      Rails.logger.info "else Creator Company: #{creator_company&.id}, _pso : #{_pso.inspect}"
    end
    Rails.logger.info ">>> get_service_option_id Input: #{code.inspect}, Matched ID: #{matched_id}, Matched Options: #{_pso.map { |ps| ps.service_option.name }.inspect}"
    matched_id
  end

  def get_vehicle_category(name)
    return nil unless name.present?
    tc = TruckCategory.select{|a| a.name.match(Regexp.new(Regexp.escape(sanitize_xlsx_str(name).to_s), true))}
    tc = tc.select{|tr| tr.name.to_s.downcase == name.downcase } if tc.size > 1
    tc.size == 1 ? tc.first.id : nil
    tc.size == 1 ? tc.first.id : nil
  end

  def get_driver_id(mobile_number, record=nil)
    return nil if mobile_number.blank? 
    mobile_number, driver_name = normalize_phone(mobile_number), record['driver_name']
    d = Driver.where("company_id is null AND mobile_number = ?", mobile_number).last
    d = Driver.create(name: driver_name, mobile_number: mobile_number) if d.blank? && TranstechHelper.valid_mobile_number?(mobile_number) && driver_name.present?
    d.try(:id)
  end

  def get_product_id(attrs)
    product_name = sanitize_xlsx_str(attrs['product_name']).to_s.strip.downcase
    companies = Company.where(id: [attrs['consignor_company_id'], attrs['consignee_company_id'], attrs['shipper_id']]).uniq.compact
    product = Product.find_product(companies, product_name).presence ||
                Product.find_product([creator_company, Company.transtech], product_name)
    product.try(:id)
  end

  def get_consignment_type(type=nil)
    return nil if type.blank?
    types = CategoryCode.where(:category=> 'ConsignmentType', :company_id=> [creator_company.id, nil])
    types = types.select{|a| a.name.match(Regexp.new(Regexp.escape(sanitize_xlsx_str(type).to_s), true))}
    types.size == 1 ? types.first.name : nil
  end

  def get_slot_id(attrs)
    return nil if attrs['appointment_slot_date'].blank? && attrs['appointment_slot_name'].blank?
    shipper = Company.find(attrs['shipper_id'])
    consignee = Company.find(attrs['consignee_company_id'])
    service_provider = Company.find(attrs['service_provider_id'])
    provided_service_option = ProvidedServiceOption.find(attrs['provided_service_option_id'])
    
    given_slot_company = Company.find_by_code(attrs['appointment_slot_company']) if attrs['appointment_slot_company'].present?
    company_ids = [consignee, shipper, service_provider]

    company_ids = given_slot_company.present? ?  [given_slot_company] : company_ids

    slots = AppointmentSlot.get_appointment_slots_for(company_ids, provided_service_option)

    given_slot = TranstechHelper.notify_date_without_time(attrs['appointment_slot_date'].to_date) +  " " +  attrs['appointment_slot_name']
    selected_slot = slots.flatten.detect{ |h| h[:date] + " "  + h[:name] == given_slot} 
    selected_slot[:id] if selected_slot.present?
  end

  def get_slot_date(attrs)
    return nil if attrs['appointment_slot_date'].blank?
    TranstechHelper.notify_date_without_time(attrs['appointment_slot_date'].to_date)
  end

  def get_product_name(display_name,product_name)
    p_name = display_name.present? ? display_name : product_name
  end

  def get_special_service_id(ss_name, pso_id)
    return nil if pso_id.blank? || ss_name.blank?
    special_services[pso_id].to_a.detect{|ss| ss.last == TranstechHelper.sanitize_str(ss_name).to_s.upcase }.try(:first).to_i
  end

  def assign_facility_ids(values)
    set_draft(values)
    consignor_company_id = sanitize_xlsx_str(values['consignor_company_id'])
    consignor_facility_name = sanitize_xlsx_str(values['consignor_facility_name'])
    consignor_address_id = sanitize_xlsx_str(values['consignor_address_id'])
    values['consignor_address_id'] = consignor_company_id.presence && 
          Facility.get_facility_id_for(consignor_company_id, consignor_address_id, consignor_facility_name)

    consignee_company_id = sanitize_xlsx_str(values['consignee_company_id'])
    consignee_facility_name = sanitize_xlsx_str(values['consignee_facility_name'])
    consignee_address_id = sanitize_xlsx_str(values['consignee_address_id'])
    values['consignee_address_id'] = consignee_company_id.presence && 
          Facility.get_facility_id_for(consignee_company_id, consignee_address_id, consignee_facility_name)
  end

  def default_invoice_data(values)
    values['invoice_date'] = values['ready_for_pickup_at'] if values['invoice_number'].present? && values['invoice_date'].blank?
    values['added_by'] = 'manual' if values['invoice_number'].present? || values['delivery_order_number'].present? || values['invoice_value'].present?
  end

  def get_weight_uom(in_value)
    Request::ROAD_WEIGHT_MEASURES.detect { |wm| wm.downcase == in_value.try(:downcase) }
  end

  def get_volume_uom(in_value)
    Request::ROAD_VOLUME_MEASURES.detect { |vm| vm.downcase == in_value.try(:downcase) }
  end

  def get_volumetric_weight_uom(vw_measure, weight_measure)
    Request::ROAD_WEIGHT_MEASURES.detect { |wm| wm.downcase == vw_measure.try(:downcase) }.presence || weight_measure
  end
  
  def get_state(in_value)
    sanitize_xlsx_str(State.get_state_name(in_value)).presence || in_value
  end

  def set_draft(values)
    Rails.logger.info("Setting value for draft toggle : #{values['is_draft'] == true || ['y', 'yes'].include?(values['is_draft'].to_s.try(:downcase))}")
    values['draft_lr'] = (values['is_draft'] == true || ['y', 'yes'].include?(values['is_draft'].to_s.try(:downcase)))? true : false
  end

  def get_payment_mode(in_value)
    return Lr::TO_BILL if in_value.blank?
    Lr::PAYMENT_MODE.detect { |pm| pm.downcase == in_value.try(:downcase).try(:underscorize) }
  end

  def assign_city_and_state(values)
    if values['consignor_address_id'].blank?
      if values['consignor_city'].blank? && values['consignor_state'].blank? && values['consignor_pin'].present?
         values['consignor_city'], values['consignor_state'] = PinCode.get_city_state_for(values['consignor_pin'])
         values['consignor_state'] = sanitize_xlsx_str(values['consignor_state'])
      end
    end
    if values['consignee_address_id'].blank?
      if values['consignee_city'].blank? && values['consignee_state'].blank? && values['consignee_pin'].present?
         values['consignee_city'], values['consignee_state'] = PinCode.get_city_state_for(values['consignee_pin'])
         values['consignee_state'] = sanitize_xlsx_str(values['consignee_state'])
      end
    end
  end

  def get_request_id(attrs)
    input_from_challan_id = attrs["from_challan_id"]
    return unless input_from_challan_id.present?

    if input_from_challan_id.to_s.is_numeric?
      challan = Challan.where(id: input_from_challan_id.to_i).first
      attrs["request_id"] = challan&.requestable.is_a?(Request) ? challan.requestable.id : nil
    else
      attrs["from_challan_id"] = 999_999_999
    end
  end


  private
  def provided_service_options
    return [] unless creator_company
    @provided_service_options ||= creator_company.provided_service_options.includes(service_option: :service)
    @provided_service_options = @provided_service_options.reject{ |pso| pso.provided_service.service_for == ProvidedService::BUY_SIDE}
    @provided_service_options = @provided_service_options.reject(&:is_disabled?)
  end

  def special_services
    return [] unless creator_company
    return @special_services if @special_services.present?
    @special_services = {}
    provided_service_options.map{|pso| @special_services[pso.id] = pso.service.try(:special_services).map{|ss| [ss.id, sanitize_xlsx_str(ss.name.try(:upcase))]}}
    @special_services
  end

end
