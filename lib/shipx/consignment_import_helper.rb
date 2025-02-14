module ConsignmentImportHelper

	COPIABLE_ATTRIBUTES = [:consignment_value, 
                         :consignor_company_name, :consignor_company_id, :consignor_facility_name, :consignor_facility_code,
                         :consignor_address_line1, :consignor_address_line2, :consignor_city, :consignor_state, :consignor_pin, 
                         :consignor_phone,:is_drop_to_door,:is_pickup_from_door, :consignor_email, 
                         :consignee_company_name, :consignee_company_id, :consignee_facility_name, :consignee_facility_code,
                         :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state, :consignee_pin, 
                         :consignee_phone, :consignee_email]


  	MAPPED_ATTRIBUTES = { reference_number_1: :ref1, reference_number_2: :ref2, 
                        consignor_contact_name: :consignor_name, consignee_contact_name: :consignee_name }

  class << self

### CREATE CONSIGNMENTS START ###
	def create_consignments(shipper_company, lr_attrs, ci_attrs_arr, current_company, slot=nil, date=nil)
	  validate_for_create(shipper_company, lr_attrs, ci_attrs_arr)
	  Rails.logger.info "Consolidate Consignment Import - Done validation : PID : #{$$} : DO No - #{lr_attrs[:lr_contents_attributes].values.map{|a| a['delivery_order_number']}} ----> #{DateTime.now}"
	  Lr.transaction do
        consignment = consolidate?(lr_attrs) ? consolidate_lr!(lr_attrs, current_company, ci_attrs_arr) : create_new_draft_lr!(lr_attrs.except(:consolidate), current_company, ci_attrs_arr)
        #below two line added by lalit 17-07-23
        new_obd_numbers = consignment.lr_contents.pluck(:delivery_order_number)
        lr_attrs[:lr_contents_attributes].select! { |_, value| new_obd_numbers.include?(value["delivery_order_number"]) }
	Rails.logger.info "Consolidate Consignment Import - Consolidate/Create Consignment-Success : PID : #{$$} : DO No - #{lr_attrs[:lr_contents_attributes].values.map{|a| a['delivery_order_number']}} ----> #{DateTime.now}"
        consignment.update_or_create_toe_record(consolidate?(lr_attrs), lr_attrs[:is_draft])
        Rails.logger.info "Consolidate Consignment Import - Updated : PID : #{$$} : DO No - #{lr_attrs[:lr_contents_attributes].values.map{|a| a['delivery_order_number']}} ----> #{DateTime.now}"
        consignment.update_consignment_invoices_table!(ci_attrs_arr, lr_attrs[:lr_contents_attributes])
        consignment.update_delivery_slot!({appointment_slot_date: date.to_date, appointment_slot_id: slot.to_i}) if date.present? && slot.present?
        update_from_challan_lr!(consignment, consignment.from_challan) if consignment.from_challan.present?
        return consignment
	  end

	end

	def validate_for_create(shipper_company, lr_attrs, ci_attrs)
	  errors = []
	  if !shipper_company.present?
			raise APIError.new(message: 'Shipper input is blank or invalid!', status: APIError::RecordInvalid)
	  end

		if shipper_company.consignor_address_type == "F"
			errors << 'Consignor Facility Code or Consignor Facility id is blank or invalid' if lr_attrs[:consignor_address_id].blank?
		elsif  shipper_company.consignor_address_type == "C"
			errors << 'Consignor Pin blank or invalid' if !lr_attrs[:consignor_pin] || lr_attrs[:consignor_pin].blank?
			errors << 'Consignor City is blank or invalid' if !lr_attrs[:consignor_city] || lr_attrs[:consignor_city].blank?
			errors << 'Consignor State is blank or invalid'if !lr_attrs[:consignor_state] || lr_attrs[:consignor_state].blank?
		elsif lr_attrs[:consignor_company_id].blank? && lr_attrs[:consignor_address_id].blank? && (lr_attrs[:consignor_pin].blank? || lr_attrs[:consignor_city].blank? || lr_attrs[:consignor_state].blank?)
			errors << 'Consignor city, state and pin must be entered'
		elsif lr_attrs[:consignor_company_id].blank? && lr_attrs[:consignor_address_id].blank?
			errors << 'Invalid consignor pin' if lr_attrs[:consignor_pin].present? && PinCode.find_by_code(TranstechHelper.sanitize_str(lr_attrs[:consignor_pin])).blank?
		end

		if shipper_company.consignee_address_type == "F"
			errors << 'Consignee Facility Code or Consignee Facility id is blank or invalid'  if lr_attrs[:consignee_address_id].blank?
		elsif  shipper_company.consignee_address_type == "C"
			errors << 'Consignee Pin blank or invalid' if !lr_attrs[:consignee_pin] || lr_attrs[:consignee_pin].blank?
			errors << 'Consignee City is blank or invalid' if !lr_attrs[:consignee_city] || lr_attrs[:consignee_city].blank?
			errors << 'Consignee State is blank or invalid' if !lr_attrs[:consignee_state] || lr_attrs[:consignee_state].blank?  
		elsif lr_attrs[:consignee_company_id].blank? && lr_attrs[:consignee_address_id].blank? && (lr_attrs[:consignee_pin].blank? || lr_attrs[:consignee_city].blank? || lr_attrs[:consignee_state].blank?)
			errors << 'Consignee city, state and pin must be entered'
		elsif lr_attrs[:consignee_company_id].blank? && lr_attrs[:consignee_address_id].blank?
			errors << 'Invalid consignee pin' if lr_attrs[:consignee_pin].present? && PinCode.find_by_code(TranstechHelper.sanitize_str(lr_attrs[:consignee_pin])).blank?
		end

	  do_numbers_in_contents = lr_attrs[:lr_contents_attributes].values.map{|a| a['delivery_order_number'].try(:to_i)}
	  do_numbers_in_consignment_invoice = ci_attrs.map{|a| a['delivery_order_number'].try(:to_i)}
	  unless (do_numbers_in_consignment_invoice - do_numbers_in_contents).compact.empty?
	    errors << 'Delivery order number discrepancy'
	  end
	  if lr_attrs[:service_provider_id].blank?
	    errors << 'Service Provider company input is invalid!'
	  end

	  if lr_attrs[:secondary_service_provider_id].present? && lr_attrs[:truck_category_id].present?
	  	#errors << 'Vehicle Number input is blank or invalid!' if lr_attrs[:vehicle_number].blank? || lr_attrs[:vehicle_number].match(Vehicle::VEHICLE_NUMBER_FORMAT).blank?
	    errors << 'Driver input is blank or invalid!' if lr_attrs[:driver1_id].blank?
	  end

	  if lr_attrs[:is_draft].present?
	  	errors << 'Draft Lr with BA is not valid!' if lr_attrs[:secondary_service_provider_id].present?
	  	errors << 'Consignment Number not required for Draft Lr' if lr_attrs[:number].present?
	  end

	  units_number = lr_attrs[:lr_contents_attributes].values.map{|a| a['units'].try(:to_i)} 
	  if units_number.last.to_i <= 0
	  	errors << 'At least one item must be present'
	  end

	  if lr_attrs[:payment_mode].blank? || !Lr::PAYMENT_MODE.include?(TranstechHelper.sanitize_str(lr_attrs[:payment_mode]))
			errors << 'Payment mode input is blank or invalid!'
		end

    if lr_attrs[:from_challan_id].present?
      ch = Challan.find_by_id lr_attrs[:from_challan_id]
      if ch.blank? || !(ch.requestable.is_a?(Request) && [Request::PROCESSED,  Request::PROCESSING].include?(ch.requestable.status) && ch.requestable.shipper_id == shipper_company.try(:id))
        errors << 'From Challan input is invalid!'
      elsif ch.closed? || ch.delivered? || !ch.edit_charge?
        errors << 'From Challan is completed!'
      end
    end

	  if lr_attrs[:shipper_id].blank?
	    errors << 'Shipper company code input is blank or invalid!'
	  end
	  if ConsignmentInvoice.check_duplicate_do_entry(lr_attrs[:shipper_id], lr_attrs[:lr_contents_attributes].values.map{|a| a['delivery_order_number']}.compact)
	    errors << 'Consignment wrt the delivery order is already addressed'
	  end
    duplicate_check_ci_h = {}
    ci_attrs.map{|a| duplicate_check_ci_h[a['invoice_number']] = a['invoice_date']}
		duplicate_entry , lr_id = ConsignmentInvoice.check_duplicate_entry_of_invoice(lr_attrs[:shipper_id], duplicate_check_ci_h, lr_attrs[:consignor_address_id])
	  if duplicate_entry
			lr_number = Lr.find(lr_id).number
	  	errors << "Consignment# #{lr_number} with invoice number #{ci_attrs.map{|a| a['invoice_number']}.join(', ')} already exists"
	  end
	  raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
	end	

	def consolidate?(lr_attrs)
      (lr_attrs[:consolidate] == true || ['y', 'yes'].include?(lr_attrs[:consolidate].to_s.try(:downcase))) && (lr_attrs[:consignor_address_id].present? && lr_attrs[:consignee_address_id].present?)
  	end

  	def consolidate_lr!(lr_attrs, current_company, ci_attrs_arr=[])
	  Lr.transaction do
	    if lr_attrs[:consignor_address_id].present? && lr_attrs[:consignee_address_id].present?
        weight_measure = lr_attrs[:weight_measure].presence || 
        									 ci_attrs_arr.map{|a| a['weight_measure']}.select(&:present?).first.presence ||
        									 lr_attrs[:lr_contents_attributes].values.map{|a| a['unit_weight_measure']}.select(&:present?).first.presence ||
                           lr_attrs[:lr_contents_attributes].values.map{|a| a['weight_measure']}.select(&:present?).first.presence
	      consignment = Lr.joins(:transport_order_extension).where(state: 'created').
      														 where(transport_order_extensions: {consolidate: true, draft: true, consignment_type: lr_attrs[:consignment_type]}).
	                                                         where(consignor_company_id: lr_attrs[:consignor_company_id]).
	                                                         where(consignor_address_id: lr_attrs[:consignor_address_id]).
	                                                         where(consignee_company_id: lr_attrs[:consignee_company_id]).
	                                                         where(consignee_address_id: lr_attrs[:consignee_address_id]).
	                                                         where(provided_service_option_id: lr_attrs[:provided_service_option_id]).
	                                                         where(ref1: lr_attrs[:ref1]).
	                                                         where(ref2: lr_attrs[:ref2]).
	                                                         where(payment_mode: lr_attrs[:payment_mode]).
	                                                         where(weight_measure: weight_measure).
                                                           where("not exists (select '1' from manifest_lrs where lr_id = transport_orders.id)").
	                                                         readonly(false).
                                                           select{|lr| lr.ready_for_pickup_at.try(:to_date) == (lr_attrs[:ready_for_pickup_at].presence || Time.zone.now).to_date}.try(:first)

          if consignment.present? && lr_attrs[:number].blank?
            lr_attrs[:lr_contents_attributes].values.each do |lr_content|
              consignment.lr_contents.create!(lr_content)
            end
            new_weight = lr_attrs[:weight]
            new_weight = ci_attrs_arr.sum{|a| a['weight'].to_f} unless new_weight.to_f > 0 
            new_weight = lr_attrs[:lr_contents_attributes].values.sum{|a| a["weight"].to_f} unless new_weight.to_f > 0
            total_weight = (new_weight + consignment.weight)
            total_volumetric_weight = nil

            # hack for backward compatibility. We were adding up at LR level before
            if consignment.volumetric_weight_input_attr.present? && consignment.volumetric_weight_input_attr.to_f > 0
            	new_volumetric_weight = lr_attrs[:volumetric_weight_input]
            	new_volumetric_weight = ci_attrs_arr.sum{|a| a['volumetric_weight_input'].to_f} unless new_volumetric_weight.to_f > 0
            	new_volumetric_weight = lr_attrs[:lr_contents_attributes].values.sum{|a| a["volumetric_weight_input"].to_f} unless new_volumetric_weight.to_f > 0
              total_volumetric_weight = (new_volumetric_weight + consignment.volumetric_weight_input_attr)
            end

            consignment.assign_attributes(:weight => total_weight, :volumetric_weight_input => total_volumetric_weight, :draft_lr => true, :ready_for_pickup_at => [consignment.ready_for_pickup_at, lr_attrs[:ready_for_pickup_at]].compact.max)
            consignment.create_consolidate_event(lr_attrs[:lr_contents_attributes].values.map{|a| a['delivery_order_number']})
            special_service_id = lr_attrs[:special_service_lines_attributes]["0"]["special_service_id"] if lr_attrs[:special_service_lines_attributes].present?
            consignment_special_service_ids = consignment.special_service_lines.map(&:special_service_id)
            consignment.attributes = {:special_service_lines_attributes => lr_attrs[:special_service_lines_attributes]} if lr_attrs[:special_service_lines_attributes].present? && special_service_id.present? && !consignment_special_service_ids.include?(special_service_id) && consignment.is_draft?
            consignment.update_volume
            consignment.save!
          else
            consignment = create_new_draft_lr!(lr_attrs.except(:consolidate), current_company, ci_attrs_arr)
          end
       	  consignment
       	else
          raise APIError.new(message: 'Consignor and consignee facility information missing for consolidation', status: APIError::RecordInvalid)
        end
      end
    end

    def create_new_draft_lr!(lr_attrs, current_company, ci_attrs_arr=[])
	  Lr.transaction do
	  	shipper = Company.find(lr_attrs[:shipper_id])
	  	service_provider = ServiceProvider.find_by_id(lr_attrs[:service_provider_id]).presence || current_company
	  	# lr_attrs[:weight] = ci_attrs_arr.sum{|a| a['weight'].to_f} if lr_attrs[:weight].to_f < 0.00 && ci_attrs_arr.sum{|a| a['weight'].to_f} < 0.00
	  	# lr_attrs[:volumetric_weight_input] = ci_attrs_arr.sum{|a| a['volumetric_weight_input'].to_f} if lr_attrs[:volumetric_weight_input].to_f < 0.00 && ci_attrs_arr.sum{|a| a['volumetric_weight_input'].to_f} < 0.00
	  	# lr_attrs[:weight_measure] = ci_attrs_arr.map{|a| a['weight_measure']}.select(&:present?).first.presence if lr_attrs[:weight_measure].blank?

	  	if lr_attrs[:number].present?
	      consignment = service_provider.lrs.build(lr_attrs.except(:consignor_facility_name, :consignor_facility_code, :consignee_facility_name, :consignee_facility_code, :is_draft, :consignment_type, :risk_at))
	    else
	    lr_attrs[:additional_ref_attributes] ||= {}  # handle the nil attributes
	    lr_attrs[:additional_ref_attributes][:data] = lr_attrs[:additional_ref_attributes].fetch(:data, {}).to_h
	      # lr_attrs[:additional_ref_attributes][:data] = lr_attrs[:additional_ref_attributes][:data].to_h
		  lr_attrs[:additional_ref_attributes][:data][:pt_priority] = lr_attrs[:additional_ref_attributes]&.dig(:data, :pt_priority).presence || "1"
        consignment = service_provider.lrs.build(lr_attrs.merge(draft_lr: lr_attrs[:is_draft]).except(:consignor_facility_name, :consignor_facility_code, :consignee_facility_name, :consignee_facility_code, :is_draft, :consignment_type, :risk_at))
	    end
	    should_gen_lr_number = (lr_attrs[:number].blank? && lr_attrs[:is_draft]) ? false : consignment.auto_generate_lr_number_for(shipper) ? true : false
	    consignment.assign_attributes(:should_generate_lr_number => should_gen_lr_number)
	    consignment.blank_out_additional_consignor_details if consignment.consignor_address_id.present? 
	    consignment.blank_out_additional_consignee_details if consignment.consignee_address_id.present?
	    consignment.calculate_billable_weight(lr_attrs)
	    consignment.create_or_update_transport_order_extension!({consolidate: consolidate?(lr_attrs), consignment_type: lr_attrs[:consignment_type], risk_at: lr_attrs[:risk_at].to_s.downcase})
	   (consolidate?(lr_attrs).blank? && lr_attrs[:is_draft].blank? && lr_attrs[:secondary_service_provider_id].present?) ? consignment.create_with_secondary! : consignment.save!
	    consignment
	  end
	end

  def update_from_challan_lr!(consignment, challan)
    Lr.transaction do
      consignment.update_attributes(request_id: challan.requestable.try(:id))
      consignment.create_and_record_pickup_if_required(consignment.creator)
      challan.sync_lr_data
      consignment
    end
  end
### CREATE CONSIGNMENTS END ###

	def get_shipper_company(attrs, current_company)
		return nil if attrs.blank?
		if attrs['shipper_id'].present?
			current_company.customers.find_by_id(TranstechHelper.sanitize_str(attrs['shipper_id']))
		elsif attrs['shipper_company_code'].present?				
			current_company.customers.find_by_code(TranstechHelper.sanitize_str(attrs['shipper_company_code']))
		elsif attrs['shipper_company_name'].present?
			current_company.customers.find_by_name(TranstechHelper.sanitize_str(attrs['shipper_company_name']))
		end
  end

    def get_service_provider_company(attrs, shipper=nil, current_company=nil)
    return nil if current_company.blank? && shipper.blank?
    return nil if attrs.blank? || ['service_provider_id', 'service_provider_company_code', 'service_provider_company_name'].detect{|str| attrs[str].present? }.blank?

    if attrs['service_provider_id'].present?
      query = ServiceProvider.where(id: TranstechHelper.sanitize_str(attrs['service_provider_id']))
    elsif attrs['service_provider_company_code'].present?
      query = ServiceProvider.where(code: TranstechHelper.sanitize_str(attrs['service_provider_company_code']))
    elsif attrs['service_provider_company_name'].present?
      query = ServiceProvider.where(name: TranstechHelper.sanitize_str(attrs['service_provider_company_name']))
    end

    if current_company.present?
      query = query.joins(:customer_relationships).where("company_relationships.customer_id in (?)", [shipper.try(:id), current_company.try(:id)].compact)
      sp = query.first
    else
      #where shipper is a direct customer of sp
      sp = query.joins(:customer_relationships).where("company_relationships.customer_id = ?", shipper.id).first
      #where shipper is an indirect customer of sp ( sp -> direct-cust -> shipper)
      sp = query.joins('inner join company_relationships as drct_cust on drct_cust.vendor_id = companies.id').
                joins('inner join company_relationships indrct_cust on indrct_cust.vendor_id = drct_cust.customer_id').
                where('indrct_cust.customer_id = ?', shipper.id).first if sp.blank?
    end

    if current_company.blank? && sp.present? && sp.customer_relationships.find_by_customer_id(shipper.try(:id)).blank?
      (sp.customers & shipper.vendors).first
    else
      sp
    end
  end

  def assign_facility_ids(values)
	  consignor_company_id = TranstechHelper.sanitize_str(values[:consignor_company_id])
	  consignor_facility_name = TranstechHelper.sanitize_str(values[:consignor_facility_name])
	  consignor_facility_code = TranstechHelper.sanitize_str(values[:consignor_facility_code])
	  values['consignor_address_id'] = consignor_company_id.presence && 
	        Facility.get_facility_id_for(consignor_company_id, consignor_facility_code, consignor_facility_name)

	  consignee_company_id = TranstechHelper.sanitize_str(values[:consignee_company_id])
	  consignee_facility_name = TranstechHelper.sanitize_str(values[:consignee_facility_name])
	  consignee_facility_code = TranstechHelper.sanitize_str(values[:consignee_facility_code])
	  values['consignee_address_id'] = consignee_company_id.presence && 
	        Facility.get_facility_id_for(consignee_company_id, consignee_facility_code, consignee_facility_name)

	  return values['consignor_address_id'], values['consignee_address_id']
	end

	def get_customer_id(shipper, company_code, company_name)
	  return shipper.present? ? shipper.get_customer_id_for(TranstechHelper.sanitize_str(company_code), company_name, true) : nil
	end

  def get_service_option_id(code, is_full_load, cc)
      return get_default_service_option(is_full_load, cc) unless code.present?
      _pso = cc.provided_service_options.select { |ps| ps.name.match(Regexp.new(TranstechHelper.sanitize_str(code).to_s.strip.gsub(/\s+/, "\\s+"), true)) }
      _pso = _pso.reject(&:is_disabled)
      _pso = _pso.reject{ |pso| pso.provided_service.service_for == ProvidedService::BUY_SIDE}
      _pso = _pso.select{|ps| ps.name.downcase == code.downcase} if _pso.size > 1
      _pso.size == 1 ? _pso.first : nil
  end

  def get_slot(slot_date,slot_name,slot_company,pso,shipper,consignee, service_provider)
    given_slot_company = Company.find_by_code(slot_company) if slot_company.present?
    company_ids = [consignee, shipper, service_provider]

    company_ids = given_slot_company.present? ?  [given_slot_company] : company_ids

    slots = AppointmentSlot.get_appointment_slots_for(company_ids, pso)

    given_slot = TranstechHelper.notify_date_without_time(slot_date.to_date) +  " " +  slot_name
    selected_slot = slots.flatten.select{ |h| h[:date] + " "  + h[:name] == given_slot} 
  end
  
  def get_default_service_option(is_full_load, cc)
    return unless cc.respond_to?(:default_ftl_provided_service_option)
    is_full_load ? cc.default_ftl_provided_service_option : cc.default_partial_provided_service_option
  end

  def special_services(cc)
    return [] unless cc
    return @special_services if @special_services.present?
    @special_services = {}
    cc.provided_service_options.map{|pso| @special_services[pso.id] = pso.service.try(:special_services).map{|ss| [ss.id, TranstechHelper.sanitize_str(ss.name.try(:upcase))]}}
    @special_services
  end


### ASSIGN INVOICE START ###
	def assign_invoice_for_consignments(company, consignments, ci_attrs, is_add_only_do=false)
    Rails.logger.info "Assign Invoice - START : PID : #{$$} : DO - #{ci_attrs.map{|a| a[:delivery_order_number]}} : IN - #{ci_attrs.map{|a| a[:invoice_number]}} ---> #{DateTime.now}"
	  validate_for_assign_invoice(company, consignments, ci_attrs, is_add_only_do)
	  Rails.logger.info "Assign Invoice - Done validation : PID : #{$$} : DO - #{ci_attrs.map{|a| a[:delivery_order_number]}} : IN - #{ci_attrs.map{|a| a[:invoice_number]}} ---> #{DateTime.now}"
    consignments.try(:first).update_consignment_invoices_table!(ci_attrs)
    Rails.logger.info "Assign Invoice - Updated CI table : PID : #{$$} : DO - #{ci_attrs.map{|a| a[:delivery_order_number]}} : IN - #{ci_attrs.map{|a| a[:invoice_number]}} ---> #{DateTime.now}"
    consignments.try(:first).create_assign_invoice_event(ci_attrs)
    Rails.logger.info "Assign Invoice - END : PID : #{$$} : DO - #{ci_attrs.map{|a| a[:delivery_order_number]}} : IN - #{ci_attrs.map{|a| a[:invoice_number]}} ---> #{DateTime.now}"
    return consignments
	end

	def validate_for_assign_invoice(company, lrs, ci_attrs, is_add_only_do)
      errors = []
      errors << 'Shipper company code input is blank or invalid!' if company.blank?
      errors << 'No consignments for number or delivery orders entered' unless lrs.present?
      errors << 'More than one consignment for number or delivery orders entered' if lrs.present? && lrs.count > 1

      number_of_records = ci_attrs.size
      in_count = ci_attrs.map{|a| a['invoice_number']}.compact.count
      do_numbers = ci_attrs.map{|a| a['delivery_order_number']}.compact
      don_count = do_numbers.compact.count
      if lrs.present? && do_numbers.present? && !is_add_only_do
      	table_do = lrs.map(&:consignment_invoice).flatten.map(&:delivery_order_number).compact.uniq
      	do_check = do_numbers - table_do
      	errors << "check the delivery order numbers #{do_check.join(', ')}" if do_check.present?
      end

      
			Rails.logger.info "invoice validation #{ci_attrs.inspect}"
			ci_attrs.map do |a|
			  Rails.logger.info "Invoice validation after #{a.inspect}"
			  invoice_value = a['invoice_value']
			  if invoice_value.present?
					if invoice_value.match(/[^\d.,]/)
						Rails.logger.info "Invoice validation invalid: contains non-numeric characters"
						errors << "Invalid invoice value: #{invoice_value}. Only numeric values, commas, and a single decimal point are allowed."
					else
						cleaned_value = invoice_value.gsub(/[,]/, '')
						if cleaned_value.match(/\A\d+(\.\d{1,2})?\Z/)
							numeric_value = cleaned_value.to_f
							Rails.logger.info "Invoice validation valid #{numeric_value} - #{cleaned_value} - #{invoice_value}"
							# Assign the cleaned value back to the original hash
							a['invoice_value'] = cleaned_value
							Rails.logger.info "Updated invoice value to #{a['invoice_value']}"
						else
							Rails.logger.info "Invoice validation invalid: incorrect format"
							errors << "Invalid invoice value: #{invoice_value}. Ensure it follows the correct numeric format."
						end
					end
				end
			end
      
      errors << "No invoice information is provided" if number_of_records == 0
      errors << "Invoice number is mandatory" if in_count < number_of_records
      errors << "Delivery order number is mandatory" if don_count > 0 && don_count < number_of_records

      raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
    end
### ASSIGN INVOICE END ###

### CONSIGNMENT HOLD START ###
	def hold_consignment(company, hold_attrs, consignments)
	  validate_for_hold(company, hold_attrs, consignments)
      consignments.try(:first).add_hold_status!(hold_attrs)
      return consignments
    end

	def release_consignment(company, hold_attrs, consignments)
	  validate_for_release(company, hold_attrs, consignments)
      consignments.try(:first).remove_hold_status!(hold_attrs)
      return consignments
    end

    def validate_for_hold(company, hold_attrs, consignments)
      errors = []
      errors << 'Shipper company code input is blank or invalid' unless company.present?
      errors << 'Unable to put the consignment on dispatch holds since it is already dispatched.' if [true].include?(consignments.map(&:dispatched?).uniq) && ConsignmentHold::DISPATCH_HOLD_TYPES.map(&:downcase).include?(hold_attrs['hold_type'].downcase)
      unless CategoryCode.code_names_for(HOLD).map(&:downcase).include?(hold_attrs['hold_type'].downcase)
        errors << 'Invalid hold type'
      end
      errors << 'Consignment wrt the delivery order and the shipper not found' if consignments.blank?
      errors << 'Delivery order number pointing to more than one consignment' if consignments.present? && consignments.count > 1
      errors << 'Consignment already on the mentioned hold' if consignments.present? && consignments.try(:first).try(:hold_status).present? && consignments.try(:first).consignment_holds.map(&:hold_type).map(&:downcase).include?(hold_attrs['hold_type'].try(:downcase))
      raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
    end

    def validate_for_release(company, hold_attrs, consignments)
      errors = []
      errors << 'Shipper company code input is blank or invalid' unless company.present?
      errors << 'Consignment wrt the delivery order and the shipper not found' if consignments.blank?
      errors << 'Consignment mentioned is not on hold' unless consignments.present? && consignments.try(:first).try(:hold_status).present? && consignments.try(:first).consignment_holds.map(&:hold_type).map(&:downcase).include?(hold_attrs['hold_type'].try(:downcase))
      raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
    end

### CONSIGNMENT HOLD END ###

### CONSIGNMENT EVENT CREATE START ###

	def create_event_from_import(attrs, current_user)
	  company, event_attrs, consignment = get_attributes_for_create_event(attrs, current_user)
	  TransportOrder.transaction do
			consignment = create_event_for_consignment(company, consignment, event_attrs)
	  end
	end

	def get_attributes_for_create_event(attrs, current_user)
		company = attrs['service_provider_id'].present? ? Company.find(attrs['service_provider_id']) : current_user.try(:company)
		consignment = nil
		if attrs['number'].present? && company.present?
		  consignment = company.find_deliverable_consignment_by_number(attrs['number'])
		  if attrs['event_type'] == Event::OPERATIONAL
			consignment = consignment.try(:master_lr) if company.id != current_user.try(:company_id)
		  else
			consignment = nil unless consignment.try(:delivered?)
			consignment = consignment.try(:master_lr)
		  end
		end
		event_master_record	= EventMasterRecord.where(entity_type: 'Lr', name: attrs['event_type']).try(:first)
		e_attrs ={:event_type => event_master_record.try(:name), :occurred_at => attrs['occurred_at'].try(:to_datetime), :event_location => attrs['event_location'],
								:event_master_record_id => event_master_record.try(:id), :description => attrs['description'],
								:creator_id => current_user.try(:id), :reported_by => current_user.try(:name),:operational_reason_code_id => attrs['operational_reason_code_id']}

		return company, e_attrs, consignment
  	end

	def create_event_for_consignment(company, consignment, event_attrs)
	  validate_for_create_event(company, consignment, event_attrs)
      consignment.events.create!(event_attrs)
      if consignment.can_record_pod? && consignment.pod.present?
         consignment.update_pod_record_status(event_attrs[:creator_id], event_attrs[:event_master_record_id],event_attrs[:event_location_facility_id],event_attrs[:occurred_at] )  
      end

      return consignment
	end

	def validate_for_create_event(company=nil, lr=nil, event_attrs)
		errors = []
		errors << 'Serivce Provider company code input is blank or invalid!' if company.blank?
		errors << 'Could not find any consignment wrt the consignment numbers entered or POD receipt cannot be recorded before delivery' unless lr.present?
		errors << 'Invalid Event type' unless event_attrs[:event_type].present?
		errors << 'Invalid Event Location' unless event_attrs[:event_location].present?
		errors << "Reason Code input is blank or invalid!" if event_attrs[:event_type] == Event::OPERATIONAL && event_attrs[:operational_reason_code_id].blank?
		errors << "EPOD not yet received" if event_attrs[:event_type] == Event::EPOD_COPY_VERIFIED && !lr.epod_received?
		raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
  	end

	def find_facility_by(ids, str)
		return nil if str.blank? && ids.blank?
		_facilities = Facility.where('id in (?) and (name like ? OR code like ?)', ids, str.likefy, str.likefy).all
		return _facilities.first if _facilities.present? && _facilities.size == 1
	end

### CONSIGNMENT EVENT CREATE END ###


### CONSIGNMENT CANCEL START ###
	def cancel_get_consignment_for_package(params)
    current_company = current_user.try(:company)
    params['shipper_company_code'] = (params['shipper_company_code'].presence || params['shipper_code'])
    params['service_provider_company_code'] = (params['service_provider_company_code'].presence || params['service_provider_code'])
    return nil if params[:number].blank? || current_company.blank?
    if current_company.is_a?(Shipper)
      shipper         = current_company
      current_company = ConsignmentImportHelper.get_service_provider_company(params, shipper)
    else
      shipper = ConsignmentImportHelper.get_shipper_company(params, current_company)
    end
    service_provider = ConsignmentImportHelper.get_service_provider_company(params, shipper, current_company)
    service_provider = current_company if service_provider.blank? && current_company.is_a?(ServiceProvider)
    return nil if service_provider.blank?
    lrs = service_provider.lrs.where(number: params[:number])
    lrs = lrs.select{|lr| lr.original_shipper.try(:id) == shipper.try(:id)} if shipper.present?
    return lrs.size == 1 ? lrs.last : nil
  end

	def cancel_consignment(consignment, attrs, user)
	  cancel_attrs = get_attributes_for_cancel_consignment(consignment, attrs)
	  validate_for_cancel_consignment(consignment, cancel_attrs)
	  consignment.cancel!(cancel_attrs)
	end

	def get_attributes_for_cancel_consignment(consignment, attrs)
		cancel_attrs = {}
		cancel_attrs['reason_for_canceling'] = attrs['reason_for_canceling'].present? && Lr.reason_for_canceling_list(consignment.shipx_customer_id).detect{|reason| reason.first.downcase == attrs['reason_for_canceling'].downcase }.try(:last)
		cancel_attrs["transport_order_extension_attributes"] = {"reason_for_canceling_text" => attrs["reason_for_canceling"], "id" => consignment.transport_order_extension.try(:id)}
		cancel_attrs['reason_for_canceling_additional_text'] = attrs['reason_for_canceling_additional_text'].presence
		cancel_attrs
  end

	def validate_for_cancel_consignment(consignment, cancel_attrs={})
		errors = []
		errors << 'Reason mandatory' if cancel_attrs['reason_for_canceling'].blank?
		errors << "Can't cancel delivered consignment" if consignment.delivered?
		errors << 'Not eligible for cancel' unless consignment.cancelable?
		errors << 'Please close DEPS to cancel the LR.' if consignment.deps_incidents.map(&:open?).any?
		raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
  end

### CONSIGNMENT CANCEL END ###

	def assign_invoices_from_import(attrs, current_company)
	  company, ci_attrs, consignments, is_add_only_do = get_attributes_for_assign_invoice(attrs, current_company)
	  Lr.transaction do
	  	consignments = assign_invoice_for_consignments(company, consignments, ci_attrs, is_add_only_do)
	  end
	end

	def get_attributes_for_assign_invoice(attrs, current_company)
      company = get_shipper_company(attrs, current_company)
      company = current_company if company.blank? && current_company.is_a?(Shipper)
      current_company = current_company.is_a?(Shipper) ? get_service_provider_company(attrs, current_company) : current_company
      ci_attrs_arr = []
      #unless attrs['created_through_message'].present?
       ci_attrs_arr << attrs[:consignment_invoices][:consignment_invoice]
  	  #else
      # ci_attrs_arr << attrs
      #end
      ci_attrs_arr1 = []
      ci_attrs_arr.flatten.each do |a|
      	invoice_date =  a['invoice_date'].present? ? TranstechHelper.sanitize_str(a['invoice_date']) : Time.now
        o = OpenStruct.new(:delivery_order_number => TranstechHelper.sanitize_str(a['delivery_number']), :invoice_number => TranstechHelper.sanitize_str(a['invoice_number']),:eway_bill_number => TranstechHelper.sanitize_str(a['eway_bill_number']),:added_by => a['added_by'], :consolidate_eway_bill_number => TranstechHelper.sanitize_str(a['consolidate_eway_bill_number']), :eway_bill_expiry_date => TranstechHelper.sanitize_str(a['eway_bill_expiry_date']), :invoice_date => invoice_date, :invoice_value => a['invoice_value'], :pickable_units => a['pickable_units'], :cod_amount => a['cod_amount'], :weight => a['weight'].to_f, :weight_measure => a['weight_measure'], :volumetric_weight => a['billable_weight'].to_f)
        ci_attrs_arr1 << {:delivery_order_number => o.delivery_order_number, :invoice_number => o.invoice_number,:eway_bill_number => o.eway_bill_number, :consolidate_eway_bill_number => o.consolidate_eway_bill_number, :eway_bill_expiry_date => o.eway_bill_expiry_date , :added_by => o.added_by, :invoice_date => o.invoice_date.try(:to_date), :invoice_value => o.invoice_value, :cod_amount => o.cod_amount,:pickable_units =>o.pickable_units, :weight =>o.weight,:weight_measure => o.weight_measure,:volumetric_weight => o.volumetric_weight, is_add_only_do: a['is_add_only_do'].presence }.with_indifferent_access
      end
      all_do_numbers = ci_attrs_arr1.map{|a| a[:delivery_order_number].presence}.compact.uniq
      is_add_only_do = ci_attrs_arr1.detect{|a| a[:is_add_only_do].present? && ['y', 'yes', 'true'].include?(a[:is_add_only_do].to_s.downcase)}.present?
      consignments = consignments_for_number_or_dos(company, current_company, all_do_numbers, attrs['consignment_number'], nil, is_add_only_do)

      return company, ci_attrs_arr1, consignments, is_add_only_do
    end

  def consignments_for_number_or_dos(shipper, service_provider, do_numbers, lr_number, ba=nil, is_add_only_do=false)
    return [] if shipper.blank? || service_provider.blank?
    return if do_numbers.blank? && lr_number.blank?
    consignments = []
    if do_numbers.present?
      consignments = ConsignmentInvoice.where(shipper_id: shipper.id).
                                        where(delivery_order_number: do_numbers).
                                        map(&:lr).compact.uniq.select { |lr| !lr.canceled? }
      consignments = consignments.select { |lr| lr.number.downcase == lr_number.downcase } if lr_number.present?
    end
    if consignments.blank? && lr_number.present?

      query = TransportOrder.where(number: lr_number).uncanceled
      query = query.where(service_provider_id: ba) if ba.present?
      consignments = query.map(&:master_lr).compact.select { |lr| lr.is_a?(Lr) }
      consignments = consignments.select { |lr| lr.shipper_id == shipper.id && lr.service_provider_id == service_provider.id }
      consignments = consignments.select { |lr| lr.consignment_invoice.map(&:delivery_order_number).compact.blank? } unless is_add_only_do# if DO, API/import should be driven by DO
    end
    consignments
  end

	def consolidate_consignments_from_import(attrs, current_company)
	  Rails.logger.info "Consolidate Consignment Import - START : PID : #{$$} : DO No - #{attrs['consignment_contents']['consignment_content']['delivery_number']} ----> #{DateTime.now}"
	  shipper, lr_attrs, ci_attrs_arr, slot, slot_date = get_attributes_for_create(attrs, current_company)
	  Rails.logger.info "Consolidate Consignment Import - Got all attrs(create) : PID : #{$$} : DO No - #{attrs['consignment_contents']['consignment_content']['delivery_number']} ----> #{DateTime.now}"
	  Lr.transaction do
      	consignment = create_consignments(shipper, lr_attrs, ci_attrs_arr, current_company, slot, slot_date)
      end
      Rails.logger.info "Consolidate Consignment Import - END : PID : #{$$} : DO No - #{attrs['consignment_contents']['consignment_content']['delivery_number']} ----> #{DateTime.now}"
	end

   def get_product(shipper_id , product_name , consignor_c_id , consignee_c_id , service_p_id)
   	product_name = product_name.to_s.downcase
		companies = Company.where(id: [consignor_c_id, consignee_c_id, shipper_id]).uniq.compact.presence
		products = Product.find_products_like(companies, product_name) if companies.present?
		service_company = Company.where(id: [service_p_id]).uniq.compact.presence if products.blank?
		products = Product.find_products_like(service_company , product_name) if products.blank?
		product = (products.size > 1) ? products.detect { |c| c.name.to_s.downcase == product_name } : nil
		product = products.first if product.blank? && products.size == 1
		product
     end

	def get_attributes_for_create(attrs, current_company)
	    _shipper = get_shipper_company(attrs, current_company)
	    shipper = _shipper.try(:holds).blank? ? _shipper : nil
	    service_provider = get_service_provider_company(attrs, shipper, current_company)
	    service_provider = service_provider.blank? && current_company.is_a?(ServiceProvider) ? current_company : service_provider
	    return nil, [], [] if shipper.blank? || service_provider.blank?
	    lr_attributes = Hash.new
	    COPIABLE_ATTRIBUTES.each do |attr|
	      lr_attributes[attr] = TranstechHelper.sanitize_str(attrs[attr.try(:to_s)])
	    end

	    MAPPED_ATTRIBUTES.each do |k, v|
	      lr_attributes[v] = TranstechHelper.sanitize_str(attrs[k.try(:to_s)])
	    end

	    lr_attributes[:consignor_state] = attrs['consignor_state'].present? ? State.get_state_name(attrs['consignor_state']) : attrs['consignor_state']
	    lr_attributes[:consignee_state] = attrs['consignee_state'].present? ? State.get_state_name(attrs['consignee_state']) : attrs['consignee_state']
		lr_attributes[:consignor_city] = City.get_city_by_alias(attrs['consignor_city'],attrs['consignor_state'])
		lr_attributes[:consignee_city] = City.get_city_by_alias(attrs['consignee_city'],attrs['consignee_state'])

	 	_consignor_company, _consignor_facility = shipper.get_customer_and_facility_for(attrs['consignor_company_id'], attrs['consignor_company_code'], attrs['consignor_company_name'], nil, attrs['consignor_facility_code'], attrs['consignor_facility_name'])
		_consignee_company, _consignee_facility = shipper.get_customer_and_facility_for(attrs['consignee_company_id'], attrs['consignee_company_code'], attrs['consignee_company_name'], nil, attrs['consignee_facility_code'], attrs['consignee_facility_name'])		
		consignor_company, consignor_facility = _consignor_company.try(:holds).blank? ? [_consignor_company, _consignor_facility] : nil
		consignee_company, consignee_facility = _consignee_company.try(:holds).blank? ? [_consignee_company, _consignee_facility] : nil
		if consignor_facility.blank? && lr_attributes[:consignor_pin].present? &&
				lr_attributes[:consignor_city].blank? && lr_attributes[:consignor_state].blank?
		   lr_attributes[:consignor_city], lr_attributes[:consignor_state] = PinCode.get_city_state_for(lr_attributes[:consignor_pin])
		end

		if consignee_facility.blank? && lr_attributes[:consignee_pin].present? &&
				lr_attributes[:consignee_city].blank? && lr_attributes[:consignee_state].blank?
		   lr_attributes[:consignee_city], lr_attributes[:consignee_state] = PinCode.get_city_state_for(lr_attributes[:consignee_pin])
		end

	##Products
	    n = 0
	    lr_attributes[:lr_contents_attributes] = Hash.new
	    weight_measure_attr = nil
	    consignment_contents = [attrs['consignment_contents']['consignment_content']].flatten.compact
	    consignment_contents.each do |content|
	      product = content['product_id'].present? ? Product.find_by_id(content['product_id']) : get_product( shipper.try(:id), TranstechHelper.sanitize_str(content['product_name']), consignor_company.try(:id), consignee_company.try(:id) , service_provider.try(:id))
	      #product = Product.get_product_wrt_consignor_consignee(TranstechHelper.sanitize_str(content['product_id']), shipper.try(:id), TranstechHelper.sanitize_str(content['product_name']), consignor_company.try(:id), consignee_company.try(:id))
	      raise APIError.new(message: 'Could not determine product with the input provided', status: APIError::RecordInvalid) if product.blank?
	      weight_measure_attr = TranstechHelper.get_weight_uom(content['weight_measure'].to_s)
        content["weight"] = nil if content["weight"].to_f == 0.0
        content["billable_weight"] = nil if content["billable_weight"].to_f == 0.0
	      raise APIError.new(message: 'No / invalid input for weight-measure', status: APIError::RecordInvalid) if weight_measure_attr.blank? && product.unit_weight_measure.blank?
        if content['length'].present? || content['width'].present? || content['height'].present?
          raise APIError.new(message: 'Invalid Dimensions : Length X Width X Height', status: APIError::RecordInvalid) if content['length'].blank? ||
                                                                                                                    content['width'].blank? ||
                                                                                                                    content['height'].blank?
        end

        raise APIError.new(message: 'Could not overried UOM', status: APIError::RecordInvalid) if content['uom'].present? && !product.uom_can_be_overridden && content['uom'].to_s.downcase != product.uom.to_s.downcase

	      lr_attributes[:lr_contents_attributes]["#{n}"] = Hash.new
	      lr_attributes[:lr_contents_attributes]["#{n}"] = {"product_id" => product.try(:id),
	                                                      	"product_name" => content['product_display_name'].present? ? content['product_display_name'] : product.try(:display_name),
	                                                      	"unit_weight_measure" => TranstechHelper.get_weight_uom(content['weight_measure'].to_s),
                                                            "units"  => content['units'],
                                                            "length" => content['length'].presence || product.length,
                                                            "width"  => content['width'].presence  || product.width,
                                                            "height" => content['height'].presence || product.height,
                                                            "uom"    => content['uom'].presence || product.uom,
	                                                      	"unit_type" => content['unit_type'].present? ? content['unit_type'] : product.try(:unit_type),
	                                                      	"weight" => content['weight'].to_s,
	                                                      	"b_weight" => content['billable_weight'].to_s,
	                                                      	"delivery_order_number" => TranstechHelper.sanitize_str(content['delivery_number']),
	                                                      	"inventory_reference" => content['reference_number'].present? ? TranstechHelper.sanitize_str(content['reference_number']) : '',
	                                                      	"weight_input" => content['weight'].to_s,
	                                                        "weight_measure" => weight_measure_attr.present? ? weight_measure_attr : product.try(&:unit_weight_measure),
	                                                        "volumetric_weight_input" => content['billable_weight'].to_s,
	                                                        "volumetric_weight_input_measure" => weight_measure_attr.present? ? weight_measure_attr : product.try(&:unit_weight_measure)}
				lr_attributes[:lr_contents_attributes]["#{n}"]["additional_ref_attributes"]	= {data: content['additional_refs'] } if content['additional_refs'].present?                                       
	      n = n + 1      
	    end

  ##Additional_references
    lr_attributes[:additional_ref_attributes] = {data: attrs['additional_refs'] }  if attrs['additional_refs'].present?

	##General
		lr_attributes[:is_drop_to_door] = true unless lr_attributes[:is_drop_to_door].to_s.present?
		lr_attributes[:is_pickup_from_door] = true unless lr_attributes[:is_pickup_from_door].to_s.present?
		lr_attributes[:consignor_company_id] = consignor_company.id if consignor_company.present?
		lr_attributes[:consignor_address_id] = consignor_facility.id if consignor_facility.present?
		lr_attributes[:consignee_company_id] = consignee_company.id if consignee_company.present?
		lr_attributes[:consignee_address_id] = consignee_facility.id if consignee_facility.present?
		lr_attributes[:consignment_type] = attrs['consignment_type']
    lr_attributes[:risk_at] = attrs['risk_at'].to_s.downcase
	  lr_attributes[:truck_category_id] = TruckCategory.find_by_name(TranstechHelper.sanitize_str(attrs['truck_category'])).try(:id)
    is_full_load = lr_attributes[:truck_category_id].present? # we will assume FTL if truck category is specifief

	    pso = get_service_option_id(attrs['service_option'], is_full_load, current_company)
        raise APIError.new(message: 'Invalid input for Service Option', status: APIError::RecordInvalid) unless pso.present?
        slot_id = get_slot(attrs['slot_date'],attrs['slot_name'],attrs['slot_company_code'],pso,shipper,consignee_company, service_provider) if attrs['slot_date'].present? && attrs['slot_name'].present?
        raise APIError.new(message: "Appointment Slot is not valid", status: APIError::RecordInvalid) if attrs['slot_date'].present? && attrs['slot_name'].present? && !slot_id.present? 
        attrs['appointment_slot_id'] = slot_id.first[:id] if slot_id.present?
	    lr_attributes[:consolidate] = attrs['consolidate']
	    lr_attributes[:shipper_id] = shipper.try(:id)
	    lr_attributes[:payment_mode] = (attrs['payment_mode'].presence || Lr::TO_BILL).try(:downcase).try(:underscorize)
	    lr_attributes[:ready_for_pickup_at] = Time.zone.parse("#{attrs['ready_for_pickup_at']}")
	    lr_attributes[:provided_service_option_id] = pso.try(:id)
	    lr_attributes[:service_id] = pso.present? ? pso.try(:service_option).try(:service_id) : nil
	    lr_attributes[:number] = attrs['consignment_number']
	    lr_attributes[:is_draft] = (attrs['is_draft'].blank? && lr_attributes[:number].present?) ? false : Lr.check_if_draft_lr(attrs['is_draft'])
	    lr_attributes[:creator_id] = attrs['creator_id'].presence
	    lr_attributes[:updater_id] = attrs['creator_id'].presence
	    lr_attributes[:ref1] = lr_attributes[:ref1].presence || ""
	    lr_attributes[:ref2] = lr_attributes[:ref2].presence || ""
      lr_attributes[:from_challan_id] = attrs['from_challan_id'].presence
      lr_attributes[:notes] = attrs['notes'].presence || ""

      if attrs['volume'].present?
	    	lr_attributes[:volume] = attrs['volume'].to_f
	    	lr_attributes[:volume_measure] = Request::ROAD_VOLUME_MEASURES.detect { |vm| vm.downcase == attrs['volume_measure'].try(:downcase) }
	    	raise APIError.new(message: 'Invalid input for volume measure', status: APIError::RecordInvalid) if lr_attributes[:volume_measure].blank?
	    end

	    if attrs['weight'].present?
	    	lr_attributes[:weight] = attrs['weight'].to_f
	    	lr_attributes[:weight_measure] = TranstechHelper.get_weight_uom(attrs['weight_measure'])
	    	raise APIError.new(message: 'Invalid input for weight measure', status: APIError::RecordInvalid) if lr_attributes[:weight_measure].blank?
	    else	    	
	    	lr_attributes[:weight_measure] = weight_measure_attr
	    end

	    if attrs['billable_weight'].present?
	    	lr_attributes[:volumetric_weight_input] = attrs['billable_weight']
	    end

	    if consolidate?(lr_attributes).blank? && lr_attributes[:is_draft].blank? && service_provider.present?
	    	if service_provider == current_company
	    		lr_attributes[:service_provider_id] = current_company.id
	    	elsif current_company.vendor_relationships.find_by_vendor_id(service_provider.try(:id)).present?
	    		lr_attributes[:service_provider_id] = current_company.id
	    		lr_attributes[:secondary_service_provider_id] = service_provider.try(:id)
    		else
    			sp_id = (service_provider.vendor_relationships.map(&:vendor_id) & shipper.vendor_relationships.map(&:vendor_id)).first
    			if sp_id.present?
	    			lr_attributes[:service_provider_id] = sp_id
	    			lr_attributes[:secondary_service_provider_id] = service_provider.try(:id)
	    		else
	    			lr_attributes[:service_provider_id] = nil
	    		end
    		end
      elsif service_provider.present?
        lr_attributes[:service_provider_id] = service_provider == current_company ? current_company.try(:id) : nil
    	else
    		lr_attributes[:service_provider_id] = current_company.try(:id)
		  end

		  if !(pso.try(:provided_service).try(:outsourced?).present? && !pso.try(:is_full_load_service?))
			  lr_attributes[:vehicle_number] = TranstechHelper.sanitize_str(attrs['vehicle_number'].try(:upcase))
				lr_attributes[:driver1_id] = attrs['driver1_id']
			end

	##Special Service
	if attrs['consignment_special_services'].present?
    n = 0
    lr_attributes[:special_service_lines_attributes] = Hash.new
    consignment_special_services = [attrs['consignment_special_services']['consignment_special_service']].flatten.compact
    consignment_special_services.each do |ssl|
    	special_service_id = special_services(current_company)[pso.try(:id)].to_a.detect{|ss| ss.last == TranstechHelper.sanitize_str(ssl).to_s.upcase }.try(:first)
      raise APIError.new(message: 'Could not determine special service with the input provided', status: APIError::RecordInvalid) if special_service_id.blank?
      lr_attributes[:special_service_lines_attributes]["#{n}"] = Hash.new
      lr_attributes[:special_service_lines_attributes]["#{n}"] = {"added" => '1', "_destroy" => 'false', "special_service_id" => special_service_id}
      n = n + 1
    end
  end

	##ConsignmentInvoices
	    ci_values = []
	    # if attrs['consignment_invoices'].present?
	    if attrs['consignment_invoices'].present? and attrs['consignment_invoices']['consignment_invoice'].present?
	      attrs['consignment_invoices'].values.try(:flatten).each do |ci|
	      	invoice_date = ci['invoice_date'].present? ? ci['invoice_date'] : [attrs['ready_for_pickup_at'], Time.zone.now].compact.min
	        a = {"delivery_order_number" => ci['delivery_number'], "invoice_number" => ci['invoice_number'], "invoice_date" => Time.zone.parse(invoice_date.to_s).try(:to_date), "invoice_value" => ci['invoice_value'], "cod_amount" => ci['cod_amount'],"pickable_units" => ci['pickable_units'],"weight" => ci['weight'],"weight_measure" => ci['weight_measure'],"volumetric_weight" => ci['billable_weight'].to_f,"eway_bill_number"=>ci['eway_bill_number'],"added_by"=> ci['added_by'],"consolidate_eway_bill_number"=>ci['consolidate_eway_bill_number'],"eway_bill_expiry_date"=>Time.zone.parse(ci['eway_bill_expiry_date'].to_s).try(:to_date)}.with_indifferent_access
          ##Consignment Invoice Additional_references
          a[:additional_ref_attributes] = {data: ci['additional_refs'] }  if ci['additional_refs'].present?
	        ci_values << a
	      end
	    end

		attrs['appointment_slot_id'] = slot_id.first[:id] if slot_id.present?
	  attrs['appointment_slot_date'] = attrs['slot_date'].presence || ""

	  return shipper, lr_attributes, ci_values ,attrs['appointment_slot_id'], attrs['appointment_slot_date']
	end

  end
end
