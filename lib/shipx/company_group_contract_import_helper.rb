require "#{Rails.root.to_s}/lib/import/base_import.rb"
require "#{Rails.root.to_s}/lib/import/lane_import_helper.rb"
require "#{Rails.root.to_s}/lib/import/company_group_import_helper.rb"
require "#{Rails.root.to_s}/lib/import/contract_import_helper.rb"
include TranstechHelper
include AdditionalCharges


module CompanyGroupContractImportHelper
  class << self

    def create_or_update_freight_contract(data, creator, sp, pc, current_user_id, contract_type = nil)
      begin
        Rails.logger.info "Logger 1 -> create_or_update_freight_contract"
        shipx_customer = pc.try(:shipx_customer).presence || sp.try(:shipx_customer).presence || sp
        Rails.logger.info "Logger 2 -> create_or_update_freight_contract--#{shipx_customer.inspect}"
        modify_data(data, creator, sp, pc, current_user_id, shipx_customer, contract_type)
        Rails.logger.info "Logger 3 -> create_or_update_freight_contract--#{data.inspect}--sp: #{sp.inspect}"
        validate_data(data,shipx_customer, sp, creator, pc, contract_type)
        l = Lane.find_by_id(data[:lane_id]) if data[:lane_id].present?
        Rails.logger.info "Logger 4 -> create_or_update_freight_contract--#{l.inspect}"
        lane_data = data.merge(name: data[:lane_name], contract_customer_id: get_customer(sp, data).try(:id))
        Rails.logger.info "Logger 5 -> create_or_update_freight_contract--#{lane_data.inspect}"
        lane_service = add_or_modify_lane(sp, lane_data, l) unless is_attached_vehicle_contract?(data) || is_supplementary_service_contract?(data, sp)
        Rails.logger.info "Logger 6 -> create_or_update_freight_contract--#{lane_service.inspect}"
        current_user = User.where(id: current_user_id).last
        Rails.logger.info "Logger 7 -> create_or_update_freight_contract--#{current_user.inspect}"
        add_or_modify_contract(sp,lane_service,data, current_user.try(:employed_by), contract_type)
        Rails.logger.info "Logger 8 -> create_or_update_freight_contract--#{current_user.inspect}"
        puts "#{@counter}|Success|#{difftime(Time.current , @t0)}"
      rescue Exception => ex
        error_message = ex.present? && ex.message || "Exception during import "
        puts "#{@counter}|Error|#{difftime(Time.current , @t0)}"
        raise IndividualRecordError.new(error_message)  #to roll back this record
      end
    end

    def update_company_group_on_contract(data, creator, sp, pc, current_user_id, contract_type = nil)
      begin
        Rails.logger.info "Step 1: Starting update_company_group_on_contract with data: #{data.inspect}"
        shipx_customer = pc.try(:shipx_customer).presence || sp.try(:shipx_customer).presence || sp
        Rails.logger.info "shipx_customer resolved as: #{shipx_customer.inspect}"
        modify_group_data(data, creator, sp, pc, current_user_id, shipx_customer, contract_type)
        Rails.logger.info "Step 2: After modify_group_data, data: #{data.inspect}"
        current_user = User.where(id: current_user_id).last
        Rails.logger.info "Step 3: Current user found: #{current_user&.id}, Company: #{current_user&.employed_by&.id}"
        validate_group_data(data, shipx_customer, sp, creator, pc, contract_type)
        Rails.logger.info "Step 4: Validation passed"
        update_contract_data(sp,data, current_user.try(:employed_by), contract_type)
        Rails.logger.info "Step 5: update_contract_data complete"
      rescue Exception => ex
        error_message = ex.present? && ex.message || "Exception during import "
        Rails.logger.error "Exception occurred: #{error_message}"
        puts "#{@counter}|Error|#{difftime(Time.current , @t0)}"
        raise IndividualRecordError.new(error_message)  #to roll back this record
      end
    end

    def is_attached_vehicle_contract?(data)
      defined_by(data) == Contract::DEFINED_BY_ATTACHED_VEHICLE
    end

    def is_supplementary_service_contract?(data, sp)
      defined_by(data, sp) == Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
    end
    
    def is_as_per_billing_cycle?(data_col)
      data_col.try(:downcase) == "as per billing cycle"
    end

    def modify_data(data, creator, sp, pc=nil, current_user_id=nil, shipx_customer=nil, contract_type=nil)
      Rails.logger.info "modify_data contract data ->  #{data.inspect}---#{data[:billing_cycle_period]}"
      unless is_attached_vehicle_contract?(data)
        populate_origin_coordinate(pc.present? ? pc : sp, data)
        populate_destination_coordinate(pc.present? ? pc : sp, data)
        data[:is_shipper_risk]    = false
      else
        data[:free_km_period]     = is_as_per_billing_cycle?(data[:free_km_period]) ? nil : data[:free_km_period].try(:downcase)
        data[:attachment_period]  = is_as_per_billing_cycle?(data[:attachment_period]) ? nil : data[:attachment_period].try(:downcase)
        data[:when_to_invoice]    = Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD
        data[:when_to_provision]  = Contract::WHEN_TO_PROVISION_OPTION_DELIVERED
        data[:is_shipper_risk]    = false
        data[:weight_per_cft]     = nil
      end
      data[:customer_id] = get_customer(sp, data).try(:id)
      populate_invoice_from_and_to_facility(sp, data) if contract_type != GENERAL_CONTRACT
      data[:invoice_to_id] = nil if contract_type == GENERAL_CONTRACT
      data[:invoice_from_id] = nil if contract_type == GENERAL_CONTRACT
      populate_pod_accounting_and_bill_facility(sp, data)
      Rails.logger.info "Billing Cycle Period from input: #{data[:billing_cycle_period].inspect}"
      data[:billing_cycle_period] = data[:billing_cycle_period].presence || Contract::BILLING_CYCLE_PERIOD_MONTHLY
      Rails.logger.info "Billing Cycle Period from input: #{data[:billing_cycle_period].inspect}"
      data[:provided_service_option_id] = get_provided_service_option_id(sp, data[:service_name])
      data[:is_contract_lane] = true
      data[:creator] = creator
      data[:creator_id] = creator.try(:id) 
      data[:updater_id] = creator.try(:id) 
      data[:transit_days] = 0
      data[:transit_hours] = 0
      data[:defined_by] = defined_by(data, sp)
      bill_start_day = (data[:billing_cycle_period].try(:downcase) == Contract::BILLING_CYCLE_PERIOD_WEEKLY) ? data[:billing_cycle_starting_day] 
                                                                                                             : 1

      data[:billing_cycle_starting_day]  = bill_start_day
      data[:billing_cycle_number_of_invoices_in_the_period] = data[:billing_cycle_number_of_invoices_in_the_period].presence || 1
      data[:fuel_effective_date] = data[:base_fuel_price].present? ? (data[:fuel_effective_date].presence || Date.today) : nil
      data[:fuel_location_id]    = data[:base_fuel_price].present? ? data[:fuel_location_id] : nil
      if data[:billing_cycle_period].try(:downcase) == Contract::BILLING_CYCLE_PERIOD_MONTHLY
        data[:billing_cycle_starting_date] = data[:billing_cycle_starting_date].presence || 1
      else
        data[:billing_cycle_starting_date] = 1
      end
    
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
      data[:range_uom] = RatingRule.unit_types_with_ranges(shipx_customer, data[:defined_by]).select{ |e| e.upcase == data[:humanized_range_uom].try(:upcase) || e.pluralize.upcase == data[:humanized_range_uom].try(:pluralize).try(:upcase) }.last
      if defined_by(data) == Contract::DEFINED_BY_CONSIGNMENT
        data[:calendar]  = nil
        data[:free_hours]   = nil
      end
      data[:rating_category] = data[:rating_category].presence
      data[:is_lane_match_external] = ["y", "yes", "true"].include?(data[:is_lane_match_external].to_s.downcase)
      data[:is_rateable_units_external] = ["y", "yes", "true"].include?(data[:is_rateable_units_external].to_s.downcase)
      data[:when_to_invoice]         = convert_when_to_invoice_string(data[:when_to_invoice]) if data[:when_to_invoice].present? || contract.nil?
      data[:when_to_provision]       = convert_when_to_provision_string(data[:when_to_provision]) if data[:when_to_provision].present? || contract.nil?
      # Rails.logger.info "Logger 1 -> modify_data #{data.inspect}"
      # data[:original_shipper_id] = pc.primary_customers.find_by_code(data[:original_customer_code]).try(:id) if pc.present? && pc.shipx_customer? && data[:original_customer_code].present?
      # # data[:original_shipper_group_id] = CompanyGroupCompany.includes(:company_group).references(:company_group).where(parent_id: sp.id).where("company_groups.name = ?", data[:original_customer_group_code]).last&.company_group_id if data[:original_customer_group_code].present?
      # data[:original_shipper_group_id] =  CompanyGroup.where("name = ?", data[:original_customer_group_code])&.last&.id  if data[:original_customer_group_code].present?
      # Rails.logger.info "Logger 2 -> modify_data #{data[:original_shipper_group_id].inspect}"
      # data[:shippers] = CompanyGroup.find(data[:original_shipper_group_id]).companies if data[:original_shipper_group_id]
      # Rails.logger.info "Logger 3 -> modify_data #{data[:shippers].inspect}"
      # data[:company_group] = data[:company_group] if data[:company_group].present? && (data[:company_group].eql? 1)
      # Rails.logger.info "Logger 3 -> modify_data #{data[:company_group].inspect}"
      # data[:billing_logic_type] = data[:billing_logic_type] if data[:billing_logic_type].present?
      # Rails.logger.info "Logger 4 -> modify_data #{data[:billing_logic_type].inspect}"
      # data[:internal_order_id] = InternalOrder.where(number: data[:internal_order_number])&.last&.id if data[:internal_order_number].present?
    end

    def modify_group_data(data, creator, sp, pc=nil, current_user_id=nil, shipx_customer=nil, contract_type=nil)
      data[:contract] = Contract.where(name: data[:name]).last
      data[:original_shipper_group_id] =  CompanyGroup.where("name = ?", data[:original_customer_group_code])&.last&.id  if data[:original_customer_group_code].present?
      data[:shippers] = CompanyGroup.find(data[:original_shipper_group_id]).companies if data[:original_shipper_group_id]
      data[:shipper] = Company.where(name: data["shipper"])
      Rails.logger.info "Logger 1 -> modify_group_data #{data[:shippers].inspect}"
      data[:company_group] =  data[:shippers].any? { |shipper| shipper.id == data[:shipper].first.id }
      Rails.logger.info "Logger 2 -> modify_group_data #{data[:company_group].inspect}"
      data[:billing_logic_type] = data[:billing_logic_type] if data[:billing_logic_type].present?
      Rails.logger.info "Logger 3.0 -> modify_group_data bhartee sahare sonu sahare#{data.inspect} ---#{data[:invoice_from_id]} ----#{data[:invoice_from_id]}---#{data[:invoice_from]}-----#{data[:invoice_to]}"
      data = populate_invoice_from_and_to_facility(sp, data) if contract_type != GENERAL_CONTRACT
      Rails.logger.info "Logger 3.1 -> modify_group_data bhartee sahare sonu sahare #{data.inspect} ---#{data[:invoice_from_id]} ----#{data[:invoice_from_id]}---#{data[:invoice_from]}-----#{data[:invoice_to]}"
      data[:internal_order_id] = InternalOrder.where(number: data[:internal_order_number])&.last&.id if data[:internal_order_number].present?
      Rails.logger.info "Logger 4 -> modify_group_data bhartee sahare#{data.inspect}"
      # data[:invoice_from_id] = sp.facilities.select(&:is_invoice_facility?).select { |facility| facility.code&.include?("#{data[:invoice_from_id]}") }&.last&.id if data[:invoice_from_id].present?
      data[:invoice_from_id] =  sp.facility_list_with_code.find { |name, id| name.include?(data[:invoice_from].to_s) }&.last if data[:invoice_from]
      Rails.logger.info "Logger 4 -> modify_group_data bhartee sahare sonu sahare#{data[:invoice_from_id]}"
      data[:invoice_to_id] = data[:shipper].first.facilities.select(&:is_invoice_facility?).detect { |facility| facility.code.include?("#{data[:invoice_to]}") }&.id if data[:invoice_to].present?
      Rails.logger.info "Logger 4 -> modify_group_data bhartee sahare sonu sahare #{data[:invoice_to_id]}"
      return data 
    end

    def validate_group_data(data,shipx_customer, sp=nil, creator, pc, contract_type)
      errors = []
      Rails.logger.info "validate_group_data errors start#{errors}"
      # Checking mandatory fields
      errors << "Contract Name is mandatory" if data[:contract].blank?
      errors << "Group id is mandatory" if data[:original_shipper_group_id].blank?
      errors << "Invalid Group" if data[:company_group] == false
      errors << "Billing Logic Type is mandatory" if data[:billing_logic_type].blank?
      errors << "Internal Order Number is mandatory" if data[:internal_order_id].blank?
      errors << "Invoice from is mandatory" if data[:invoice_from_id].blank?
      errors << "Invoice to is mandatory" if data[:invoice_to_id].blank?
      Rails.logger.info "validate_group_data errors ending #{errors}"
      errors
    end

    def validate_data(data,shipx_customer, sp=nil, creator, pc, contract_type)
      errors=[]
      errors << "Invalid Rounding Logic" if data[:rounding_logic] == false
      errors << "Invalid Service" if data[:provided_service_option_id].blank?
      errors << "Invalid Invoice print layout" unless is_invoice_layout_valid?(data[:invoice_print_group], creator, pc, sp)
      errors << "Invalid Starting Day"  if data[:billing_cycle_starting_day].to_i > 6
      errors << "Invalid Starting Date" unless data[:billing_cycle_starting_date].is_a?(Integer) && data[:billing_cycle_starting_date] < 31
      errors << "Invalid Fuel Location" if data[:fuel_location_id].nil? && data[:base_fuel_price].present?
      errors << "Invalid Payment Mode" if data[:payment_mode] == false
      errors << "Invalid Facility Category" unless valid_category_code?(data[:facility_category], FACILITY, shipx_customer.try(:id))
      errors << "Invalid Rating Category" unless valid_category_code?(data[:rating_category], RATING_CATEGORY, shipx_customer.try(:id))
      errors << "Invalid Fuel Location Type" if data[:fuel_location_type].present? && (!FuelLocation::FUEL_LOCATION_TYPES.include? data[:fuel_location_type].capitalize)
      errors << "Invalid Averaging Cycle Period" if data[:average_revision_cycle_period].present? && (!CategoryCode.codes_for("AverageRevisionCyclePeriod").include? data[:average_revision_cycle_period].upcase!)
      errors << "Invalid Original customer" if data[:original_customer_code].present? && data[:original_shipper_id].blank?

      l = nil

      if data[:lane_id].present?
        l = Lane.find_by_id(data[:lane_id])
      elsif data[:lane_name].present?
       ct_name = data[:name]
       data[:name] = data[:lane_name]
       lane_data = data.merge(contract_customer_id: get_customer(sp, data).try(:id))
       l = get_lane(get_shipx_customer(sp, lane_data), data)
       data[:name] = ct_name
       data[:lane_id] = l.id if l.present?
      end

      if data[:attached_vehicle_contract].present? || data[:is_adhoc].present?
          if data[:attached_vehicle_contract] == 'Y' || data[:is_adhoc] == "Y"
            data[:payment_mode] = ""
          end
      end
    
      unless defined_by(data) == Contract::DEFINED_BY_CONSIGNMENT
        unless shipx_customer.calendars.map{|c| c.name.try(:downcase)}.unshift(nil).include?(data[:calendar].try(:downcase))
          errors << "Invalid Calendar"
        end
      end

      unless is_attached_vehicle_contract?(data) || is_supplementary_service_contract?(data, sp)
        if (data[:lane_id].present? || data[:lane_name].present?) && l.blank?
          errors << "Invalid Lane ID/Name"
        end

        if data[:lane_id].blank? && data[:lane_name].blank?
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
        errors << "Invalid Billing Cycle Period" unless Contract::ATTACHED_VEHICLE_BILLING_CYCLE_PERIODS.unshift(nil).include?(data[:billing_cycle_period].try(:downcase))
        errors << "Fixed Charges is not applicable for attached vehicle Contract" if data[:fixed_charges].present?
        errors << "Minimum Units is not applicable for attached vehicle Contract" if data[:minimum_units].to_f > 0
      end
    
    
      if data[:name].blank?
        errors << "Contract Name is mandatory"
      else
        if data[:invoice_from].blank? && !sp.try(:shipx_customer?) && contract_type != GENERAL_CONTRACT
          errors << "Invoice From is mandatory"
        elsif data[:invoice_from_id].blank? && !sp.try(:shipx_customer?) && contract_type != GENERAL_CONTRACT
          errors << "Invalid Invoice From ( #{data[:invoice_from]} )"
        end
    
        if data[:invoice_to].blank? && sp.try(:shipx_customer?) && contract_type != GENERAL_CONTRACT
          errors << "Invoice To is mandatory"
        elsif data[:invoice_to_id].blank? && sp.try(:shipx_customer?) && contract_type != GENERAL_CONTRACT
          errors << "Invalid Invoice To ( #{data[:invoice_to]} )"
        end
      end

      errors << "Invalid When to Invoice# #{data[:when_to_invoice]}" if data[:when_to_invoice].blank?
      errors << "Invalid When to Provision# #{data[:when_to_provision]}" if data[:when_to_provision].blank?

      errors << "Service Receiver mandatory" if contract_type == GENERAL_CONTRACT && !sp.shipx_customer?
      errors << "Invalid Service Receiver# #{data[:customer_code]}" if data[:customer_code].present? && data[:customer_id].blank?
      errors << "Invalid POD Destination Facility# #{data[:pod_destination_facility]}" if data[:pod_destination_facility].present? && data[:pod_destination_facility_id].blank?
      errors << "Invalid Bill Processing Facility# #{data[:bill_processing_facility]}" if data[:bill_processing_facility].present? && data[:bill_processing_facility_id].blank?
      errors << "Invalid Accounting Facility# #{data[:accounting_facility]}" if data[:accounting_facility].present? && data[:accounting_facility_id].blank?


      errors << "Invalid Internal Order# #{data[:internal_order_number]}" if data[:internal_order_number].present? && data[:internal_order_id].blank?
    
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

     if data[:min_charges].to_f > 0.0 && data[:max_charges].to_f > 0.0 && data[:min_charges].to_f > data[:max_charges].to_f
       errors << "Maximum charge should be greater than Minimum charge."
     end

     if (data[:lower_unit_limit].to_i > 0 || data[:higher_unit_limit].to_i > 0) && !RatingRule.allow_range?(data[:charge_type], data[:defined_by], data[:range_uom], shipx_customer)
       errors << "Cannot specify range for this Charge Type - Unit combination"
     end

     if (data[:lower_unit_limit].to_i > 0 || data[:higher_unit_limit].to_i > 0) && data[:range_uom].blank? && !RatingRule.allow_range?(data[:charge_type], data[:defined_by], data[:unit], shipx_customer)
       errors << 'Cannot specify range for this Charge Type - Unit combination'
     end
    
      raise IndividualRecordError.new(errors.join(", ")) if errors.present?
    end

    def is_invoice_layout_valid?(str, creator, customer, vendor)
      return true if str.nil?
      companies = [creator.employed_by.try(:id)]
      companies = companies + [vendor.id] if vendor.present?
      companies = companies + [customer.id] if customer.present?
      refs      = CustomTemplate.references(companies, 'print', 'invoice_print')
      refs.include?(str)
    end

    def valid_category_code?(str, category, company_id)
      return true if str.blank?
      CategoryCode.code_names_for(category, company_id).detect { |cat| cat.to_s.downcase == str.downcase }
    end

    def validate_data_group_data(data,shipx_customer, sp=nil, creator, pc, contract_type)
      errors=[]
      errors << "Invalid Rounding Logic" if data[:rounding_logic] == false
      errors << "Invalid Service" if data[:provided_service_option_id].blank?
      errors << "Invalid Invoice print layout" unless is_invoice_layout_valid?(data[:invoice_print_group], creator, pc, sp)
      errors << "Invalid Starting Day"  if data[:billing_cycle_starting_day].to_i > 6
      errors << "Invalid Starting Date" unless data[:billing_cycle_starting_date].is_a?(Integer) && data[:billing_cycle_starting_date] < 31
      errors << "Invalid Fuel Location" if data[:fuel_location_id].nil? && data[:base_fuel_price].present?
      errors << "Invalid Payment Mode" if data[:payment_mode] == false
      errors << "Invalid Facility Category" unless valid_category_code?(data[:facility_category], FACILITY, shipx_customer.try(:id))
      errors << "Invalid Rating Category" unless valid_category_code?(data[:rating_category], RATING_CATEGORY, shipx_customer.try(:id))
      errors << "Invalid Fuel Location Type" if data[:fuel_location_type].present? && (!FuelLocation::FUEL_LOCATION_TYPES.include? data[:fuel_location_type].capitalize)
      errors << "Invalid Averaging Cycle Period" if data[:average_revision_cycle_period].present? && (!CategoryCode.codes_for("AverageRevisionCyclePeriod").include? data[:average_revision_cycle_period].upcase!)
      errors << "Invalid Original customer" if data[:original_customer_code].present? && data[:original_shipper_id].blank?

      l = nil

      if data[:lane_id].present?
        l = Lane.find_by_id(data[:lane_id])
      elsif data[:lane_name].present?
       ct_name = data[:name]
       data[:name] = data[:lane_name]
       lane_data = data.merge(contract_customer_id: get_customer(sp, data).try(:id))
       l = get_lane(get_shipx_customer(sp, lane_data), data)
       data[:name] = ct_name
       data[:lane_id] = l.id if l.present?
      end

      if data[:attached_vehicle_contract].present? || data[:is_adhoc].present?
          if data[:attached_vehicle_contract] == 'Y' || data[:is_adhoc] == "Y"
            data[:payment_mode] = ""
          end
      end
    
      unless defined_by(data) == Contract::DEFINED_BY_CONSIGNMENT
        unless shipx_customer.calendars.map{|c| c.name.try(:downcase)}.unshift(nil).include?(data[:calendar].try(:downcase))
          errors << "Invalid Calendar"
        end
      end
      unless is_attached_vehicle_contract?(data) || is_supplementary_service_contract?(data, sp)
        if (data[:lane_id].present? || data[:lane_name].present?) && l.blank?
          errors << "Invalid Lane ID/Name"
        end

        if data[:lane_id].blank? && data[:lane_name].blank?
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
        errors << "Invalid Billing Cycle Period" unless Contract::ATTACHED_VEHICLE_BILLING_CYCLE_PERIODS.unshift(nil).include?(data[:billing_cycle_period].try(:downcase))
        errors << "Fixed Charges is not applicable for attached vehicle Contract" if data[:fixed_charges].present?
        errors << "Minimum Units is not applicable for attached vehicle Contract" if data[:minimum_units].to_f > 0
      end
    
    
      if data[:name].blank?
        errors << "Contract Name is mandatory"
      else
        if data[:invoice_from].blank? && !sp.try(:shipx_customer?) && contract_type != GENERAL_CONTRACT
          errors << "Invoice From is mandatory"
        elsif data[:invoice_from_id].blank? && !sp.try(:shipx_customer?) && contract_type != GENERAL_CONTRACT
          errors << "Invalid Invoice From ( #{data[:invoice_from]} )"
        end
        if data[:invoice_to].blank? && sp.try(:shipx_customer?) && contract_type != GENERAL_CONTRACT
          errors << "Invoice To is mandatory"
        elsif data[:invoice_to_id].blank? && sp.try(:shipx_customer?) && contract_type != GENERAL_CONTRACT
          errors << "Invalid Invoice To ( #{data[:invoice_to]} )"
        end
      end

      errors << "Service Receiver mandatory" if contract_type == GENERAL_CONTRACT && !sp.shipx_customer?
      errors << "Invalid Shipper Group# #{data[:original_shipper_group_id]}" if data[:original_shipper_group_id].present? && data[:shippers].blank?
      errors << "Invalid POD Destination Facility# #{data[:pod_destination_facility]}" if data[:pod_destination_facility].present? && data[:pod_destination_facility_id].blank?
      errors << "Invalid Bill Processing Facility# #{data[:bill_processing_facility]}" if data[:bill_processing_facility].present? && data[:bill_processing_facility_id].blank?
      errors << "Invalid Accounting Facility# #{data[:accounting_facility]}" if data[:accounting_facility].present? && data[:accounting_facility_id].blank?


      errors << "Invalid Internal Order# #{data[:internal_order_number]}" if data[:internal_order_number].present? && data[:internal_order_id].blank?
    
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

     if data[:min_charges].to_f > 0.0 && data[:max_charges].to_f > 0.0 && data[:min_charges].to_f > data[:max_charges].to_f
       errors << "Maximum charge should be greater than Minimum charge."
     end

     if (data[:lower_unit_limit].to_i > 0 || data[:higher_unit_limit].to_i > 0) && !RatingRule.allow_range?(data[:charge_type], data[:defined_by], data[:range_uom], shipx_customer)
       errors << "Cannot specify range for this Charge Type - Unit combination"
     end

     if (data[:lower_unit_limit].to_i > 0 || data[:higher_unit_limit].to_i > 0) && data[:range_uom].blank? && !RatingRule.allow_range?(data[:charge_type], data[:defined_by], data[:unit], shipx_customer)
       errors << 'Cannot specify range for this Charge Type - Unit combination'
     end
    
      raise IndividualRecordError.new(errors.join(", ")) if errors.present?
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
  end
end
