include AdditionalCharges
require File.expand_path('../base_import', __FILE__)
require File.expand_path('../lane_import_helper', __FILE__)
require File.expand_path('../contract_import_helper', __FILE__)

def is_attached_vehicle_contract?(data)
  defined_by(data) == Contract::DEFINED_BY_ATTACHED_VEHICLE
end

def is_as_per_billing_cycle?(data_col)
  data_col.try(:downcase) == "as per billing cycle"
end

 def is_supplementary_service_contract?(data, sp)
   defined_by(data, sp) == Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
 end

def modify_data(data, creator, sp, shipx_customer, pc=nil, current_user_id=nil)
  data[:name] = data[:contract_name]
  unless is_attached_vehicle_contract?(data)
    populate_origin_coordinate(pc.present? ? pc : sp, data)
    populate_destination_coordinate(pc.present? ? pc : sp, data)
  else
    data[:free_km_period]    = is_as_per_billing_cycle?(data[:free_km_period]) ? nil : data[:free_km_period].try(:downcase)
    data[:attachment_period] = is_as_per_billing_cycle?(data[:attachment_period]) ? nil : data[:attachment_period].try(:downcase)
    data[:is_adhoc]          = is_value_true_or_false?(data[:is_adhoc])
    #data[:when_to_invoice]   = Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD
    #data[:when_to_provision]  = Contract::WHEN_TO_PROVISION_OPTION_DELIVERED
  end
  populate_invoice_from_and_to_facility(sp, data)
  data[:billing_cycle_period] = data[:billing_cycle_period].presence || Contract::BILLING_CYCLE_PERIOD_MONTHLY
  data[:is_taxable]  = is_value_true_or_false?(data[:is_taxable]) if data[:is_taxable].present?
  data[:provided_service_option_id] = get_provided_service_option_id(sp, data[:service_name])
  data[:is_contract_lane] = true
  data[:creator] = creator
  data[:creator_id] = current_user_id
  data[:updater_id] = current_user_id
  data[:transit_days] = 0 
  data[:transit_hours] = 0
  data[:defined_by] = defined_by(data, sp)
  data[:billing_cycle_number_of_invoices_in_the_period] = data[:billing_cycle_number_of_invoices_in_the_period].presence || 1
  data[:billing_cycle_starting_date] = data[:billing_cycle_starting_date].presence || 1
  data[:billing_cycle_starting_day]  = data[:billing_cycle_starting_day].presence || 1

  charge_types = []
  if data[:defined_by] == Contract::DEFINED_BY_ATTACHED_VEHICLE
    charge_types = RatingRule.charges_for_tag(RatingRule::RATING_TAG_AVO, include_freight: true)
  elsif data[:defined_by] == Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
      charge_types = RatingRule.charges_for_tag(RatingRule::RATING_TAG_SO)
  else
    charge_types = RatingRule.charges_for_tag(RatingRule::RATING_TAG_LR, include_freight: true, include_minimum: true)
  end
  charge_types = charge_types.select { |type, dtls| dtls[:description].to_s.humanize.upcase == data[:humanized_charge_type].to_s.upcase }
  data[:charge_type] = charge_types.keys.last if charge_types.present?

  stc = sp.serviced_truck_categories.includes(:truck_category).select{ |t| t.name.upcase == data[:vehicle_type].try(:upcase) }.last
  if stc.present?
    data[:serviced_truck_category_id] = stc.id 
  end
  data[:unit] = RatingRule.valid_rating_uoms_for(data[:charge_type], shipx_customer, data[:defined_by]).select{ |e| e.upcase == data[:humanized_unit].try(:upcase) || e.pluralize.upcase == data[:humanized_unit].try(:pluralize).try(:upcase) }.last
  data[:range_uom] = RatingRule.valid_rating_uoms_for(data[:charge_type], shipx_customer, data[:defined_by]).select{ |e| e.upcase == data[:humanized_range_uom].try(:upcase) || e.pluralize.upcase == data[:humanized_range_uom].try(:pluralize).try(:upcase) }.last
  if defined_by(data) == Contract::DEFINED_BY_CONSIGNMENT
    data[:calendar]   = nil
    data[:free_hours] = nil
  end
  data[:original_shipper_id] = pc.primary_customers.find_by_code(data[:original_customer_code]).try(:id) if pc.present? && pc.shipx_customer? && data[:original_customer_code].present?
  category = data[:category].present? ? CategoryCode.list_for(CategoryCode::CONTRACT, false, shipx_customer.try(:id),false).map{|k,v| v if k.downcase == data[:category].downcase}.compact.first : nil
  data[:category] = category

end

def validate_data(data,shipx_customer, sp=nil)
  errors=[]
  msg_possible_inputs = "(possible inputs Y/N, Yes/No, True/False, '')"

  errors << "Invalid Service" if data[:provided_service_option_id].blank?
  l = data[:lane_id].blank? ? nil : Lane.find_by_id(data[:lane_id]).present? ? Lane.find_by_id(data[:lane_id]) : nil

  errors << "Invalid Original Customer" if data[:original_customer_code].present? && data[:original_shipper_id].blank?
  unless defined_by(data) == Contract::DEFINED_BY_CONSIGNMENT
    unless shipx_customer.calendars.map{|c| c.name.try(:downcase)}.unshift(nil).include?(data[:calendar].try(:downcase))
      errors << "Invalid Calendar"
    end
  end
  unless is_attached_vehicle_contract?(data) || is_supplementary_service_contract?(data, sp)
    if data[:lane_id].present? && l.blank?
      errors << "Invalid Lane ID"
    end
  
    if data[:lane_id].blank?
      if data[:origin_coordinatable_str].blank?
        errors << "Invalid Origin Facility/City/State" 
      elsif data[:origin_coordinate_id].blank?
        errors << "Cannot determine origin coordinate" 
      end
  
      if data[:destination_coordinatable_str].blank?
        errors << "Invalid Destination Facility/City/State" 
      elsif data[:destination_coordinate_id].blank?
        errors << "Cannot determine destination coordinate" 
      end
    end
    
    errors << "Invalid Billing Cycle Period" unless Contract::BILLING_CYCLE_PERIODS.unshift(nil).include?(data[:billing_cycle_period].try(:downcase))
  else
    errors << "Invalid value for Daily Adhoc vehicle " + msg_possible_inputs unless [true, false].include?(data[:is_adhoc]) || is_supplementary_service_contract?(data, sp)
    errors << "Invalid Billing Cycle Period" unless Contract::ATTACHED_VEHICLE_BILLING_CYCLE_PERIODS.unshift(nil).include?(data[:billing_cycle_period].try(:downcase))
    errors << "Fixed Charges is not applicable for attached vehicle Contract" if data[:fixed_charges].present? && !is_supplementary_service_contract?(data, sp)
    errors << "Minimum Units is not applicable for attached vehicle Contract" if data[:minimum_units].to_f > 0 && !is_supplementary_service_contract?(data, sp)
  end

if data[:is_taxable].to_s.present?
  errors << "Invalid Tax Applicable" + msg_possible_inputs unless [true, false].include?(data[:is_taxable])
end

  if data[:contract_name].blank?
    errors << "Contract Name is mandatory"
  else
    if data[:invoice_from].blank?
      errors << "Invoice From is mandatory"
    elsif data[:invoice_from_id].blank?
      errors << "Invalid Invoice From ( #{data[:invoice_from]} )"
    end

    if data[:invoice_to].blank?
      errors << "Invoice To is mandatory"
    elsif data[:invoice_to_id].blank?
      errors << "Invalid Invoice To ( #{data[:invoice_to]} )"
    end
  end

  if data[:charge_type].blank?
    errors << "Invalid Charge Type #{data[:humanized_charge_type]}"
  end

  if data[:unit].blank? || !valid_charge_UOM?(data[:charge_type], data[:defined_by], data[:unit], shipx_customer)
    errors << "Invalid Charge UOM #{data[:humanized_unit]}"
  end

  if data[:vehicle_type].present? && data[:serviced_truck_category_id].blank? 
    errors << "Invalid Vehicle Type #{data[:vehicle_type]}"
  end

  if data[:product_category].present? && !CategoryCode.codes_for(PRODUCT,shipx_customer.try(:id),true).include?(data[:product_category])
    errors << "Product Category not in list"
  end

  errors << "Attached/Provided Vehicle Contract is applicable for FTL service only" if sp.present? && is_attached_vehicle_contract?(data) &&
                                                                       !is_ftl_service?(data[:service_name], sp)
  errors << "Vehicle Type is mandatory" if is_additional_hrs_charge?(data) && data[:vehicle_type].nil? && is_attached_vehicle_contract?(data)

  if data[:minimum_units].to_f > 0 && !RatingRule.allow_minimum_units?(data[:unit], shipx_customer)
    errors << "Minimum Units not supported for #{data[:unit].presence || 'unit type'}"
  end

  errors << "Invalid Facility Category" if data[:facility_category].present? && CategoryCode.list_for(FACILITY, select_option=false, shipx_customer.try(:id), include_id=false).collect{|k,v| k}.uniq.compact.exclude?(data[:facility_category])

  if (data[:lower_unit_limit].to_i > 0 || data[:higher_unit_limit].to_i > 0) && !RatingRule.allow_range?(data[:charge_type], data[:defined_by], data[:range_uom], shipx_customer)
    errors << 'Cannot specify range for this Charge Type - Unit combination'
  end

  raise IndividualRecordError.new(errors.join(", ")) if errors.present?
end

unless ARGV.size == 3 || ARGV.size == 4
  puts "Usage: load_service_lane.rb <User ID> <Service Provider ID> <file.psv> [<Y/N>(live_run)]"
  exit
end
current_user_id = ARGV.shift
vendor_id = ARGV.shift
filename = ARGV.shift
live_run = ARGV.shift
live_run = live_run.present? && "Y" == live_run.to_s.upcase

sp = ServiceProvider.find(vendor_id) # throw error if not found
creator = sp.users.first.try(:id)

DELIM = '|'
fields = [:contract_name,:customer_code,:service_name, :origin_company_code, :origin_facility_code, :origin_city, :origin_state, :destination_company_code, :destination_facility_code, :destination_city, :destination_state,  :vehicle_type, :humanized_charge_type, :lower_unit_limit,:higher_unit_limit, :min_charges,:forward_transportation_charges_per_unit,:humanized_unit, :product_category, :lane_id, :fixed_charges, :invoice_from, :invoice_to, :category, :priority,:origin_region_name,:destination_region_name, :free_hours, :calendar, :is_taxable, :when_to_invoice, :when_to_provision, :billing_cycle_period, :attached_vehicle_contract, :free_km_period, :attachment_period, :is_adhoc, :minimum_units, :internal_order_number, :facility_category, :facility_name, :service_item_name, :original_customer_code]

@counter = 0
process_file(filename, fields, DELIM, live_run) do |data|
@counter += 1
@t0 = Time.current
pc = ServiceProvider.find_by_code(data[:customer_code]) if !sp.shipx_customer? && ServiceProvider.find_by_code(data[:customer_code]).present? && ServiceProvider.find_by_code(data[:customer_code]).shipx_customer?
  begin
    shipx_customer = pc.try(:shipx_customer).presence || sp.try(:shipx_customer).presence || sp
    modify_data(data, creator, sp, shipx_customer, pc, current_user_id)
    validate_data(data,shipx_customer, sp)
    l = data[:lane_id].blank? ? nil : Lane.find(data[:lane_id]).present? ? Lane.find(data[:lane_id]) : nil
    lane_service = is_attached_vehicle_contract?(data) || is_supplementary_service_contract?(data, sp) ? nil : add_or_modify_lane(sp, data.merge(name: nil), l)
    current_user = User.where(id: current_user_id).last
    add_or_modify_contract(sp,lane_service,data, current_user.try(:employed_by))
    puts "#{@counter}|Success|#{difftime(Time.current , @t0)}"
  rescue Exception => ex
    error_message = ex.present? && ex.message || "Exception during import "
    puts "#{@counter}|Error|#{difftime(Time.current , @t0)}"
    raise IndividualRecordError.new(error_message)  #to roll back this record
  end
end
