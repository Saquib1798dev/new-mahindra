include TranstechHelper
include AdditionalCharges

def defined_by(data, sp = nil)
  case
  when is_value_true_or_false?(data[:attached_vehicle_contract]) == true then  Contract::DEFINED_BY_ATTACHED_VEHICLE
  when sp.present? && sp.try(:provided_supplementary_service_option_ids).include?(data[:provided_service_option_id]) then Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
  when data[:vehicle_type].blank? then Contract::DEFINED_BY_CONSIGNMENT
  else Contract::DEFINED_BY_TRUCK
  end
end

def valid_charge_UOM?(charge_type, defined_by, uom, shipx_customer=nil)
  charge_type.present? && uom.present? && defined_by.present? && 
    RatingRule.valid_rating_uoms_for(charge_type, shipx_customer, defined_by).include?(uom)
end

def get_contract_attr(data,sp,customer,contract)
  Hash.new.tap do |hash|
    hash[:name] = data[:name] if data[:name].present? || contract.nil?
    hash[:customer_id] = customer&.id 
    hash[:vendor_id] = sp.id
    hash[:original_shipper_id] = data[:original_shipper_id].presence if data[:original_shipper_id].present? || contract.nil?
    hash[:category] = data[:category] if data[:category].present? || contract.nil?
    hash[:priority] = data[:priority].presence || 10
    hash[:invoice_from_id] = data[:invoice_from_id]
    hash[:invoice_to_id] = data[:invoice_to_id].presence if data[:invoice_to_id].present? || contract.nil?
    hash[:is_customer_contract] = sp.customers.find_by_id(customer&.id).present? if contract.nil?
    hash[:internal_order_id] = data[:internal_order_id] if data[:internal_order_id].present? || contract.nil?

    if contract.nil?
      hash[:start_date] = data[:start_date].presence || Date.current
      hash[:end_date]   = data[:end_date].presence || Date.new(2025,12,31)
    else
      hash[:start_date] = data[:start_date].presence || contract.start_date
      hash[:end_date]   = data[:end_date].presence || contract.end_date
    end

    hash[:provided_service_option_id] = data[:provided_service_option_id] if data[:provided_service_option_id].present? || contract.nil?
    hash[:defined_by] = data[:defined_by]
    hash[:creator_id] = data[:creator_id]
    hash[:updater_id] = data[:updater_id]
    hash[:free_km_period]          = Contract::FREE_KM_PERIOD.detect{|op| op.downcase == data[:free_km_period].try(:downcase)}.presence || data[:free_km_period]
    hash[:attached_vehicle_period] = Contract::ATTACHMENT_PERIOD.detect{|op| op.downcase == data[:attachment_period].try(:downcase)}.presence || data[:attachment_period]
    hash[:is_adhoc]                = data[:is_adhoc] if data[:is_adhoc].to_s.present? || contract.nil?
    hash[:free_hours_per_day]      = data[:free_hours] if data[:free_hours].present? || contract.nil?
    hash[:calendar_id]             = fetch_calendar_id(sp, data[:calendar]) if data[:calendar].present? || contract.nil?
    hash[:when_to_invoice]         = convert_when_to_invoice_string(data[:when_to_invoice]) if data[:when_to_invoice].present? || contract.nil?
    hash[:when_to_provision]       = convert_when_to_provision_string(data[:when_to_provision]) if data[:when_to_provision].present? || contract.nil?
    hash[:is_taxable]              = data[:is_taxable] if data[:is_taxable].to_s.present? || contract.nil?
    hash[:billing_cycle_period]    = data[:billing_cycle_period].try(:downcase) if  data[:billing_cycle_period].present? || contract.nil?
    hash[:rounding_logic]          = data[:rounding_logic] if data[:rounding_logic].present? || contract.nil?
    hash[:is_cost_plus_model]      = data[:is_cost_plus_model] if data[:is_cost_plus_model].to_s.present? || contract.nil?
    hash[:invoice_group]           = data[:invoice_group] if data[:invoice_group].present? || contract.nil?
    hash[:is_shipper_risk]         = data[:is_shipper_risk] if data[:is_shipper_risk].to_s.present? || contract.nil?
    hash[:billing_cycle_number_of_invoices_in_the_period] = data[:billing_cycle_number_of_invoices_in_the_period] if data[:billing_cycle_number_of_invoices_in_the_period].present? || contract.nil?
    hash[:cost_center]             = data[:cost_center].presence  if data[:cost_center].present? || contract.nil?
    hash[:profit_center]           = data[:profit_center].presence  if data[:profit_center].present? || contract.nil?
    hash[:business_area]           = data[:business_area].presence  if data[:business_area].present? || contract.nil?
    hash[:credit_days]             = data[:credit_days]  if data[:credit_days].present? || contract.nil?
    hash[:notes]                   = data[:notes] if data[:notes].present? || contract.nil?
    hash[:invoice_print_group]     = data[:invoice_print_group] if data[:invoice_print_group].present? || contract.nil?
    hash[:billing_cycle_starting_day]  = data[:billing_cycle_starting_day] if data[:billing_cycle_starting_day].present? || contract.nil?
    hash[:billing_cycle_starting_date] = data[:billing_cycle_starting_date] if data[:billing_cycle_starting_date].present? || contract.nil?
    hash[:weight_per_cft]              = data[:weight_per_cft] if data[:weight_per_cft].present? || contract.nil?
    hash[:base_fuel_price]             = data[:base_fuel_price] if data[:base_fuel_price].present? || contract.nil?
    hash[:fuel_effective_date]         = data[:fuel_effective_date] if data[:fuel_effective_date].present? || contract.nil?
    hash[:fuel_location_id]            = data[:fuel_location_id] if data[:fuel_location_id].present? || contract.nil?
    hash[:average_revision_cycle_period] = data[:average_revision_cycle_period] if data[:average_revision_cycle_period].present? || contract.nil?
    hash[:payment_mode]                = data[:payment_mode] if data[:payment_mode].present? || contract.nil?
    hash[:payment_terms]               = data[:payment_terms] if data[:payment_terms].present? || contract.nil?
    hash[:pod_destination_facility_id] = data[:pod_destination_facility_id] if data[:pod_destination_facility_id].present? || contract.nil?
    hash[:bill_processing_facility_id] = data[:bill_processing_facility_id] if data[:bill_processing_facility_id].present? || contract.nil?
    hash[:accounting_facility_id] = data[:accounting_facility_id] if data[:accounting_facility_id].present? || contract.nil?

    # DB Default takes care of this.
    # hash[:when_to_invoice] = "delivered_with_pod"
    # DB Default takes care of this 
    # hash[:billing_cycle_period] = "monthly" 
  end
end

def get_customer(sp, data)
  sp.primary_customers.find_by_code(normalize_name(data[:customer_code]))
end

def get_or_create_contract(sp, data, contract_type = nil)
  customer = contract_type == GENERAL_CONTRACT ? nil : get_customer(sp, data)
  contracts = sp.customer_contracts(customer.try(:id)).where(name: data[:name],
                                                             customer_id: customer.try(:id),
                                                             vendor_id: sp.id,
                                                             provided_service_option_id: data[:provided_service_option_id]) if contract_type != GENERAL_CONTRACT
  contracts = sp.general_contracts.where(name: data[:name],
                                          customer_id: nil,
                                          vendor_id: sp.id,
                                          provided_service_option_id: data[:provided_service_option_id]) if contract_type == GENERAL_CONTRACT


  if data[:attached_vehicle_contract].try(:downcase) == "y"
    contract = contracts.where('defined_by = ?', Contract::DEFINED_BY_ATTACHED_VEHICLE).last
  else
    contract = contracts.where('defined_by <> ?', Contract::DEFINED_BY_ATTACHED_VEHICLE).last
  end

  if contract.present? && contract.inherited_from_contract_id.present? && data[:charge_type] == RatingRule::FREIGHT_CHARGE
    raise IndividualRecordError.new("Freight rates for contract #{contract.name} is inherited from #{contract.inherited_from_contract&.name}")
  end
  contract_attrs = get_contract_attr(data,sp,customer,contract)
  Rails.logger.info "Logger 1 -> get_or_create_contract--contract_attrs: #{contract_attrs.inspect}--#{contract.inspect}"
  is_contract_updated = false
  if contract.blank?
    contract = sp.contracts.create!(contract_attrs)
  else
    contract_attrs = contract_attrs.except(:defined_by)
    contract.assign_attributes(contract_attrs)
    is_contract_updated = true if contract.changes.present?
    contract.save!
  end
  contract.reset_next_revision_date
  [is_contract_updated, contract]
end

def populate_invoice_from_and_to_facility(sp, data)
  Rails.logger.info "Step 1: Starting populate_invoice_from_and_to_facility with data: #{data.inspect}"
  data[:invoice_from_id] = get_facility_by_id_or_code_or_name(sp, data[:invoice_from]).try(:id)
  Rails.logger.info "Step 2: Starting populate_invoice_from_and_to_facility with data: #{data[:invoice_from_id]}"
  customer = sp.primary_customers.find_by_code(normalize_name(data[:customer_code]))
  data[:invoice_to_id] = get_facility_by_id_or_code_or_name(customer, data[:invoice_to]).try(:id) if customer.present?
  internal_order = (customer.present? && data[:internal_order_number].present? ? sp.find_valid_customer_internal_order({customer_id: customer.id, number: data[:internal_order_number]}).last : nil)
  if internal_order.present?
    data[:internal_order_id] = internal_order.try(:id)
    data[:invoice_to_id] ||= internal_order.try(:invoice_facility_id)
    data[:cost_center]   ||= internal_order.try(:cost_center)
    data[:profit_center] ||= internal_order.try(:profit_center)
    data[:business_area] ||= internal_order.try(:business_area)
  end
  return data
end

def get_facility_by_id_or_code_or_name(company, term)
  return nil if company.blank? || term.blank?
  company.facilities.where('id = ? or code = ?', term, term).last.presence || company.facilities.where('name like ?', "%#{term}%").last
end

def populate_pod_accounting_and_bill_facility(sp, data)
  customer = sp.primary_customers.find_by_code(normalize_name(data[:customer_code]))
    data[:pod_destination_facility_id] = get_customer_vendor_facility_by_id_or_code_or_name(customer, sp, data[:pod_destination_facility]).try(:id)
    data[:bill_processing_facility_id] = get_customer_vendor_facility_by_id_or_code_or_name(customer, sp, data[:bill_processing_facility]).try(:id)
    data[:accounting_facility_id] = get_customer_vendor_facility_by_id_or_code_or_name(customer, sp, data[:accounting_facility]).try(:id)
end

def get_customer_vendor_facility_by_id_or_code_or_name(customer, sp, term)
  return nil if term.blank?
  Facility.where(company_id: [customer&.id, sp&.id]).where('id = ? or code = ?', term, term).last.presence || Facility.where(company_id: [customer&.id, sp&.id]).where('name like ?', "%#{term}%").last
end

def get_rating_rule_attr(data,rating_rule,contract, sp = nil, current_company = nil)
  Hash.new.tap do |hash|
    hash[:lane_service_id] = data[:lane_service_id] if data[:defined_by] != Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
    hash[:charge_type] = data[:charge_type]
    hash[:lower_unit_limit] = data[:lower_unit_limit] 
    hash[:higher_unit_limit] = data[:higher_unit_limit] 
    hash[:min_charges] = data[:min_charges]
    hash[:max_charges] = data[:max_charges]
    hash[:fixed_charges] = data[:fixed_charges]
    hash[:forward_transportation_charges_per_unit] = data[:forward_transportation_charges_per_unit] 
    hash[:unit] = data[:unit]
    hash[:range_uom] = data[:range_uom]
    hash[:free_units] = data[:free_units]
    hash[:start_date] = contract.start_date
    hash[:end_date] = contract.end_date
    hash[:minimum_units] = data[:minimum_units].to_f if data[:minimum_units].to_f > 0
    hash[:fixed_charges_per_unit] = data[:forward_transportation_charges_per_unit] if defined_by(data) == Contract::DEFINED_BY_ATTACHED_VEHICLE
    hash[:facility_category_id]   = get_cc_id(data[:facility_category], "Facility")
    if data[:serviced_truck_category_id].present?
      hash[:serviced_truck_category_id] = data[:serviced_truck_category_id]
      hash[:is_for_full_load] = true
    end
    if data[:product_category].present? && data[:defined_by] != Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
      pc_id = CategoryCode.where(category: "Product").find_by_name(data[:product_category]).id
      hash[:product_category_id] = pc_id
    end
    hash[:rating_category] = data[:rating_category]
    hash[:is_lane_match_external] = data[:is_lane_match_external]
    hash[:is_rateable_units_external] = data[:is_rateable_units_external]
    if sp.present? && data[:defined_by] == Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
      hash[:facility_id]  = current_company.find_sp_facility_id(data[:facility_name], [contract.vendor_id]) if current_company.present?
      hash[:service_item_id] = get_service_item_id(sp, data, contract, current_company) if data[:service_item_name].present?
    end
  end
end

def get_cc_id(_name, _category)
  _cc    = CategoryCode.where(name: _name, category: _category)
  _cc_id = _cc.compact.first.id if _cc.compact.present?
end

def get_service_item_id(sp, data, contract, current_company)
   is_vendor_contract  = current_company.vendor_contracts.include?(contract)
   service_item        = contract.find_service_item(data[:service_item_name], is_vendor_contract)
   service_item.try(:id)
end

def get_or_create_rating_rule(contract, lane_service, data ,is_contract_updated=false, sp = nil, current_company = nil)
  data[:lane_service_id] = lane_service.try(:id)
  is_lane_match_external = data[:is_lane_match_external].presence || [nil, false]
  is_rateable_units_external = data[:is_rateable_units_external].presence || [nil, false]
  if defined_by(data) == Contract::DEFINED_BY_ATTACHED_VEHICLE
    rating_rule = contract.rating_rules.where(lane_service_id: lane_service.try(:id),
                                              charge_type: data[:charge_type],
                                              product_category_id: get_cc_id(data[:product_category], "Product"),
                                              serviced_truck_category_id: data[:serviced_truck_category_id],
                                              unit: data[:unit],
                                              facility_category_id: nil,
                                              is_lane_match_external: is_lane_match_external,
                                              is_rateable_units_external: is_rateable_units_external,
                                              rating_category: data[:rating_category]).last
  elsif data[:defined_by] == Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
    rating_rule = contract.rating_rules.where(charge_type: data[:charge_type],
                                              serviced_truck_category_id: data[:serviced_truck_category_id],
                                              unit: data[:unit],
                                              facility_category_id: get_cc_id(data[:facility_category], "Facility"),
                                              is_lane_match_external: is_lane_match_external,
                                              is_rateable_units_external: is_rateable_units_external,
                                              rating_category: data[:rating_category],
                                              facility_id: current_company.find_sp_facility_id(data[:facility_name], [contract.vendor_id]),
                                              service_item_id: get_service_item_id(sp, data, contract, current_company)
                                              ).last
  else
    rating_rule = contract.rating_rules.where(lane_service_id: lane_service.try(:id),
                                              charge_type: data[:charge_type],
                                              product_category_id: get_cc_id(data[:product_category], "Product"),
                                              serviced_truck_category_id: data[:serviced_truck_category_id],
                                              lower_unit_limit: data[:lower_unit_limit],
                                              higher_unit_limit: data[:higher_unit_limit],
                                              unit: data[:unit],
                                              facility_category_id: get_cc_id(data[:facility_category], "Facility"),
                                              is_lane_match_external: is_lane_match_external,
                                              is_rateable_units_external: is_rateable_units_external,
                                              rating_category: data[:rating_category]).last
  end

  rating_rule_attrs = get_rating_rule_attr(data,rating_rule,contract, sp, current_company)

  if rating_rule.blank?
    rating_rule = contract.rating_rules.create!(rating_rule_attrs)
  else
    if is_contract_updated
      raise IndividualRecordError.new("Contract update: SUCCESS, Rate creation: FAILED. Rating rule id: #{rating_rule.try(:id)}")
    else
      raise IndividualRecordError.new("Given Rate already exists for the contract. Rating rule id: #{rating_rule.try(:id)}")
    end
  end
  rating_rule
end

def add_or_modify_contract(sp, lane_service, data, current_company = nil, contract_type = nil)
  Rails.logger.info "Logger 1 -> add_or_modify_contract--sp: #{sp.inspect}, lane_service: #{lane_service.inspect}, data: #{data.inspect},current_company: #{current_company.inspect}, contract_type: #{contract_type.inspect}"
  is_contract_updated, contract = get_or_create_contract(sp, data, contract_type)
  Rails.logger.info "Logger 2 -> add_or_modify_contract--is_contract_updated: #{is_contract_updated.inspect}, contract: #{contract.inspect}"
  rating_rule = get_or_create_rating_rule(contract, lane_service, data, is_contract_updated, sp, current_company)
  Rails.logger.info "Logger 3 -> add_or_modify_contract--rating_rule: #{rating_rule.inspect}"
end

  def update_contract_data(sp, data, current_company = nil, contract_type)
    Rails.logger.info "Entered update_contract_data #{data[:billing_logic_type]}"
    Rails.logger.info "Contract: #{data[:contract]&.id} - #{data[:contract]&.name}"
    contract = data[:contract]
    return unless contract.present? 
    group_data = data[:contract].group_data.present? ? JSON.parse(data[:contract].group_data) : {}
    Rails.logger.info "Existing group_data keys: #{group_data.keys}"
    # Clean up empty rows first
    group_data.delete_if do |key, row|
      row["rowId"] == "row-" &&
      row["invoiceOrderFrom"].blank? &&
      row["invoiceOrderTo"].blank? &&
      row["profitCenter"].blank? &&
      row["internalOrder"].blank?
    end

    shipper_id = data[:shipper].first.id
    row_id = "row-#{shipper_id}-#{data[:internal_order_id]}"
    Rails.logger.info "Calculated row_id: #{row_id}"
    # found_key = nil

    # group_data.each do |key, row|
    #   if row["rowId"] == row_id
    #     found_key = key
    #     break
    #   end
    # end
    found_key = group_data.find { |_, row| row["rowId"] == row_id }&.first
    Rails.logger.info "Found matching row key: #{found_key || 'None'}"

    # Prepare new row data
    new_row = {
      "rowId" => row_id,
      "invoiceOrderFrom" => data[:invoice_from_id].to_s,
      "invoiceOrderTo" => data[:invoice_to_id].to_s,
      "profitCenter" => nil,
      "internalOrder" => data[:internal_order_id].to_s
    }

    if found_key
      # Update existing row
      group_data[found_key] = new_row
      Rails.logger.info "Updated existing group_data at key #{found_key}"
    else
      # ➕ Add new row with next index
      next_index = group_data.keys.map(&:to_i).max.to_i + 1
      group_data[next_index.to_s] = new_row
      Rails.logger.info "Inserted new group_data at index #{next_index}"
    end

    # Finally, convert it back to JSON
    updated_group_data_json = group_data.to_json

    hash = Hash.new.tap do |hash|
      if data[:original_shipper_group_id].present?
        hash[:original_shipper_group_id] = data[:original_shipper_group_id]
        hash[:billing_logic_type] = "Weight"
        hash[:group_data] = updated_group_data_json
      end
    end
    contract.update(hash) if contract.present?
    Rails.logger.info "Contract updated with group_data: #{contract}"
  end

def is_ftl_service?(service_name, sp)
  _service = sp.provided_service_options.find_by_id(get_provided_service_option_id(sp, service_name))
  _service.present? ? _service.is_full_load_service? : false
end

#def is_attached_vehicle_contract_uom_valid?(charge_type, uom)
#  charge_type == RatingRule::FREIGHT_CHARGE && RatingRule::ATTACHED_VEHICLE_UNITS.include?(uom)
#end

def is_additional_hrs_charge?(data)
  data[:charge_type] != ADDITIONAL_HOURS_CHARGE[:description] 
end

def fetch_calendar_id(company, string)
  company.calendars.detect{|c| c.name.try(:downcase) == string.try(:downcase) }.try(:id)
end

def convert_when_to_invoice_string(str)
  case str.try(:downcase)
  when 'delivered with pod' then Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD
  when 'delivered with pod commercial' then Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD_COMMERCIAL
  when 'received by consignee' then Contract::WHEN_TO_INVOICE_OPTION_RECEIVED_BY_CONSIGNEE
  when nil then Contract::WHEN_TO_INVOICE_OPTION_DELIVERED
  else str.try(:downcase)
  end
end

def convert_when_to_provision_string(str)
  case str.try(:downcase)
  when 'delivered with pod' then Contract::WHEN_TO_PROVISION_OPTION_DELIVERED_WITH_POD
  when nil then Contract::WHEN_TO_PROVISION_OPTION_DELIVERED
  else str.try(:downcase)
  end
end
