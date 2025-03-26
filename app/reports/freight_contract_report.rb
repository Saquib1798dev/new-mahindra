require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class FreightContractReport
  include AdditionalCharges
  attr_accessor *FreightContractReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  CONTRACT_NAME             = 'contract_name'
  CONTRACT_ID               = 'contract_id '
  CONTRACT_START_DATE       = 'contract_start_date'
  CONTRACT_END_DATE         = 'contract_end_date'
  RATING_RULE_START_DATE    = 'eff_start_date'
  RATING_RULE_END_DATE      = 'effective_end_date'
  SERVICE_OPTION            = 'service_option'
  INVOICE_GROUP             = 'invoice_group'
  CONTRACT_STATUS           = 'contract_status'
  IS_COST_PLUS              = 'is_cost_plus'
  IS_COST_PLUS_PERCENTAGE   = 'is_cost_plus_percentage'
  CUSTOMER_NAME             = 'customer_name'
  VENDOR_NAME               = 'vendor_name'
  CUSTOMER_CODE             = 'customer_code'
  VENDOR_CODE               = 'vendor_code'
  INTERNAL_ORDER_NUMBER     = 'internal_order_number'
  RATING_RULE_ID            = 'rating_rule_ids'
  REVISED                   = 'revised'
  BASE_FUEL_PRICE           = 'base_fuel_price'
  BASE_FUEL_PRICE_DATE      = 'base_fuel_price_date'
  FUEL_LOCATION             = 'fuel_location'
  FUEL_TOLERANCE            = 'fuel_tolerance'
  FUEL_REVISION_FIRST_ALERT = 'fuel_revision_first_alert'
  FUEL_REVISION_ALERT_PRICE = 'fuel_revision_alert_price'
  FUEL_DIFFERENCE           = 'fuel_difference'

  LANE_NAME                 = 'lane_name'
  LANE_ID                   = 'lane_id'
  ORIGIN_FACILITY_COMPANY_NAME= 'origin_facility_company_name'
  ORIGIN_FACILITY_COMPANY_ID= 'origin_facility_company_ids'
  ORIGIN_FACILITY_ID        = 'origin_facility_ids'
  ORIGIN_FACILITY_CODE      = 'origin_facility_code'
  ORIGIN_FACILITY_NAME      = 'origin_facility_name'
  ORIGIN_CITY               = 'origin_city'
  ORIGIN_STATE              = 'origin_state'
  DESTINATION_FACILITY_COMPANY_NAME = 'destination_facility_company_name'
  DESTINATION_FACILITY_COMPANY_ID = 'destination_facility_company_ids'
  DESTINATION_FACILITY_ID = 'destination_facility_ids'
  DESTINATION_FACILITY_CODE = 'destination_facility_code'
  DESTINATION_FACILITY_NAME = 'destination_facility_name'
  DESTINATION_CITY          = 'destination_city'
  DESTINATION_STATE         = 'destination_state'
  LOWER_LIMIT               = 'lower_limit'
  HIGHER_LIMIT              = 'higher_limit'
  TRUCK_CATEGORY_NAME       = 'truck_category_name'
  PRODUCT_CATEGORY_NAME     = 'product_category_name'
  FACILITY_CATEGORY_NAME    = 'facility_category_name'

  CHARGE_TYPE               = 'charge_type'
  CHARGE                    = 'charge'
  CHARGE_UOM                = 'charge_uom'
  MIN_CHARGE                = 'minimum_charge'
  FIXED_CHARGE              = 'fixed_charge'

  PAYMENT_MODE                     = 'billing_type'
  ROUNDING_LOGIC                   = 'rounding_logic'
  WEIGHT_PER_CFT                   = 'weight_per_cft'
  IS_TAXABLE                       = 'tax_applicable'
  WHEN_TO_INVOICE                  = 'when_to_invoice'
  INVOICE_FROM                     = 'invoice_from'
  INVOICE_TO                       = 'invoice_to'
  INVOICE_PRINT_LAYOUT             = 'invoice_print_layout'
  BILLING_CYCLE_PERIOD             = 'billing_cycle_period'
  NUMBER_OF_INVOICES_IN_THE_PERIOD = 'no_of_invoices_in_the_period'
  STARTING_DAY                     = 'starting_day'
  STARTING_DATE                    = 'starting_date'
  COST_CENTER                      = 'cost_center'
  PROFIT_CENTER                    = 'profit_center'
  BUSINESS_AREA                    = 'business_area'
  CREDIT_DAYS                      = 'credit_days'
  NOTES                            = 'notes'

  ORIGINAL_SHIPPER                 = 'original_customer_name'
  IS_ADHOC                         = 'daily_adhoc_vehicle'
  DEFINED_BY                       = 'defined_by'
  TRIP_LEVEL_CHARGE_REQUIRED       = 'allow_trip_level_charges'
  ATTACHED_VEHICLE_PERIOD          = 'attachment_period'
  FREE_KMS_PERIOD                  = 'free_kms_period'
  CALENDAR                         = 'calendar'
  FREE_HOURS_PER_DAY               = 'free_hours'
  IS_SHIPPER_RISK                  = 'is_shipper_risk'
  PAYMENT_TERMS                    = 'payment_terms'


  SELECTED_ATTRIBUTES =[CONTRACT_NAME, CONTRACT_ID, CONTRACT_START_DATE, CONTRACT_END_DATE, SERVICE_OPTION, INVOICE_GROUP, IS_COST_PLUS, IS_COST_PLUS_PERCENTAGE, CUSTOMER_NAME, VENDOR_NAME, CUSTOMER_CODE, VENDOR_CODE, INTERNAL_ORDER_NUMBER, CONTRACT_STATUS,PAYMENT_TERMS]

  ALL_ATTRIBUTES      =[CONTRACT_NAME, CONTRACT_ID, CONTRACT_START_DATE, CONTRACT_END_DATE, SERVICE_OPTION, INVOICE_GROUP, IS_COST_PLUS, IS_COST_PLUS_PERCENTAGE, CUSTOMER_NAME, CUSTOMER_CODE, VENDOR_CODE, INTERNAL_ORDER_NUMBER, VENDOR_NAME, LANE_NAME, LANE_ID, REVISED,
                        ORIGIN_FACILITY_COMPANY_NAME, ORIGIN_FACILITY_COMPANY_ID, ORIGIN_FACILITY_ID, ORIGIN_FACILITY_CODE, ORIGIN_FACILITY_NAME, ORIGIN_CITY, ORIGIN_STATE, DESTINATION_FACILITY_COMPANY_NAME, DESTINATION_FACILITY_COMPANY_ID,
                        DESTINATION_FACILITY_ID, DESTINATION_FACILITY_CODE, DESTINATION_FACILITY_NAME, DESTINATION_CITY, DESTINATION_STATE, LOWER_LIMIT, HIGHER_LIMIT, TRUCK_CATEGORY_NAME, PRODUCT_CATEGORY_NAME, FACILITY_CATEGORY_NAME, 
                        CHARGE_TYPE, CHARGE, CHARGE_UOM, RATING_RULE_START_DATE, RATING_RULE_END_DATE, MIN_CHARGE, FIXED_CHARGE, RATING_RULE_ID, BASE_FUEL_PRICE, BASE_FUEL_PRICE_DATE, FUEL_LOCATION, FUEL_TOLERANCE,
                        FUEL_REVISION_FIRST_ALERT, FUEL_REVISION_ALERT_PRICE, FUEL_DIFFERENCE, CONTRACT_STATUS, PAYMENT_MODE, ROUNDING_LOGIC, WEIGHT_PER_CFT, IS_TAXABLE, WHEN_TO_INVOICE, INVOICE_FROM, INVOICE_TO, INVOICE_PRINT_LAYOUT, BILLING_CYCLE_PERIOD, NUMBER_OF_INVOICES_IN_THE_PERIOD, STARTING_DAY, STARTING_DATE, COST_CENTER, PROFIT_CENTER, BUSINESS_AREA, CREDIT_DAYS, NOTES, ORIGINAL_SHIPPER, IS_ADHOC, DEFINED_BY, TRIP_LEVEL_CHARGE_REQUIRED, ATTACHED_VEHICLE_PERIOD, FREE_KMS_PERIOD, CALENDAR, FREE_HOURS_PER_DAY, IS_SHIPPER_RISK , PAYMENT_TERMS]

  RATING_RULE_ATTRIBUTES = [RATING_RULE_ID, RATING_RULE_START_DATE, RATING_RULE_END_DATE, LANE_NAME, LANE_ID, REVISED, LOWER_LIMIT, HIGHER_LIMIT, TRUCK_CATEGORY_NAME, PRODUCT_CATEGORY_NAME,
                            ORIGIN_FACILITY_COMPANY_NAME, ORIGIN_FACILITY_COMPANY_ID, ORIGIN_FACILITY_ID, ORIGIN_FACILITY_CODE, ORIGIN_FACILITY_NAME, ORIGIN_CITY, ORIGIN_STATE, DESTINATION_FACILITY_ID, 
                            DESTINATION_FACILITY_COMPANY_NAME, DESTINATION_FACILITY_COMPANY_ID, DESTINATION_FACILITY_CODE, DESTINATION_FACILITY_NAME, DESTINATION_CITY, DESTINATION_STATE,
                            FACILITY_CATEGORY_NAME, CHARGE_TYPE, CHARGE, CHARGE_UOM, MIN_CHARGE, FIXED_CHARGE]

  DATE_ATTRIBUTES     =[CONTRACT_START_DATE, CONTRACT_END_DATE]


  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    log_time "============================================"
    log_time "########## attributes: #{attributes.sort.inspect}"
    
    log_time "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end
 
    #https://github.com/rails/rails/commit/faba406fa15251cdc9588364d23c687a14ed6885  Commit needs this removal of blanks from selected columns
    selected_columns.select! { |x| x.strip.length > 0 }

    @should_print_detailed_report = (selected_columns - SELECTED_ATTRIBUTES).present?
    @ordered_keys = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES
    @included_rating_rules_columns = (selected_columns & RATING_RULE_ATTRIBUTES).present?
    @current_company_id = user&.company_id
    @current_company = Company.find(@current_company_id)

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############
    @user_location = user.facility

    log_time "########## effective_date: #{@effective_date.inspect}"
    log_time "initializtion done, prepare report now"
    prepare_report(@user_location)
    log_time "REPORT Preparation complete"
  end

  def prepare_report(user_location)

    query = @included_rating_rules_columns ? RatingRule.joins(:contract) : Contract

    states = []
    states += [Contract::CREATED] if @created_status == 'true'
    states += [Contract::SUSPENDED] if @suspended_status == 'true'
    states += [Contract::CLOSED] if @closed_status == 'true'
    states_str = states.map { |state| "'#{state}'" }.join(', ')
    query = query.where("contracts.status in (#{states_str})") if states.present?
    query = query.where("contracts.customer_id = ?", @customer_id) if @customer_id.present?
    query = query.where("contracts.vendor_id = ?", @vendor_id) if @vendor_id.present?
    query = query.where("contracts.vendor_id = ?", @current_company_id) if default_vendor_to_current_company?
    query = query.where("contracts.customer_id = ?", @current_company_id) if default_customer_to_current_company?
    query = query.where("contracts.name = ?", @contract_name.to_s) if @contract_name.present?
    query = query.where("contracts.provided_service_option_id in (select id from provided_service_options where service_option_id in (?))", @current_company.provided_service_options.where(id: @provided_service_option_id).map(&:service_option_id)) if @provided_service_option_id.present?

    if @expired == 'true'
      query = query.where("contracts.end_date < ?", Date.today)
    elsif @revision_required == 'true'
      if @included_rating_rules_columns
        query = query.joins(contract: :revision_request_headers).where("revision_request_headers.active = ?", true)
      else
        query = query.joins(:revision_request_headers).where("revision_request_headers.active = ?", true)
      end
    elsif @date_type == FreightContractReportForm::EFFECTIVE_DATE
      date = Date.today + @number_of_days.to_i.days
      query = query.where("? BETWEEN contracts.start_date AND contracts.end_date", date)
    elsif @date_type == FreightContractReportForm::END_DATE
      date = Date.today + @number_of_days.to_i.days
      query = query.where("contracts.end_date <= ?", date)
    end   

    if @included_rating_rules_columns
       relations_to_preload = [:lane_service, contract: [:customer, :vendor, :internal_order, :provided_service_option], lane: [:origin_coordinate, :destination_coordinate]]
      rating_rules_or_contracts = @only_current_rating_rule == 'true' ? query.where("rating_rules.revised = ?", false).order('rating_rules.id ASC').preload(relations_to_preload).all : query.order('rating_rules.id ASC').preload(relations_to_preload).all
    else
      relations_to_preload = [:customer, :vendor, :internal_order, :provided_service_option, rating_rules: [:lane_service, lane: [:origin_coordinate, :destination_coordinate]]]
      rating_rules_or_contracts = query.order('contracts.id ASC').preload(relations_to_preload).all
    end

    @my_logger.info "############ Rating_rules_or_Contract size: #{rating_rules_or_contracts.size}"
    @my_logger.info "############ Selected Rating_rules_or_Contract: #{rating_rules_or_contracts.map { |rr| rr.id}.inspect}"

    @record_array = []
    rating_rules_or_contracts.each do |rr|
    record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

    c = @included_rating_rules_columns == true ? rr.contract : rr
      record_obj[CONTRACT_NAME]             = c.name
      record_obj[CONTRACT_ID]               = c.id
      record_obj[CONTRACT_START_DATE]       = get_date(c.start_date)
      record_obj[CONTRACT_END_DATE]         = get_date(c.end_date)
      record_obj[SERVICE_OPTION]            = c.provided_service_option_name
      record_obj[INVOICE_GROUP]             = c.invoice_group
      record_obj[IS_COST_PLUS]              = c.is_cost_plus_model ? "True" : ""
      record_obj[IS_COST_PLUS_PERCENTAGE]   = c.cost_plus_percentage.to_f if c.is_cost_plus_model.present?
      record_obj[CUSTOMER_NAME]             = c.customer_name
      record_obj[VENDOR_NAME]               = c.vendor_name
      record_obj[CUSTOMER_CODE]             = c.customer.try(:code)
      record_obj[VENDOR_CODE]               = c.vendor.try(:code)
      record_obj[INTERNAL_ORDER_NUMBER]     = c.internal_order.try(:number)
      record_obj[CONTRACT_STATUS]           = c.status.try(:titleize)
      record_obj[PAYMENT_TERMS]             = c.payment_terms
    
    if @should_print_detailed_report == true

      if @included_rating_rules_columns
        record_obj[RATING_RULE_ID]          = rr.id
        record_obj[RATING_RULE_START_DATE]  = get_date(rr.start_date)
        record_obj[RATING_RULE_END_DATE]    = get_date(rr.end_date)
        record_obj[LANE_NAME]               = rr.lane.try(:name)
        record_obj[LANE_ID]                 = rr.lane.try(:id)
        record_obj[REVISED]                 = rr.revised ? "Y" : "N"
        record_obj[ORIGIN_FACILITY_ID]  = rr.lane.try(:origin_facility).try(:id) if selected_columns.include?(ORIGIN_FACILITY_ID) && !rr.lane.try(:origin_region?)
        record_obj[ORIGIN_FACILITY_COMPANY_NAME]  = rr.lane.try(:origin_facility).try(:company).try(:name) if selected_columns.include?(ORIGIN_FACILITY_COMPANY_NAME) && !rr.lane.try(:origin_region?)
        record_obj[ORIGIN_FACILITY_COMPANY_ID]  = rr.lane.try(:origin_facility).try(:company).try(:id) if selected_columns.include?(ORIGIN_FACILITY_COMPANY_ID) && !rr.lane.try(:origin_region?)
        record_obj[ORIGIN_FACILITY_CODE]    = rr.lane.try(:origin_facility).try(:code) if selected_columns.include?(ORIGIN_FACILITY_CODE) && !rr.lane.try(:origin_region?)
        record_obj[ORIGIN_FACILITY_NAME]    = rr.lane.try(:origin_facility).try(:name) if selected_columns.include?(ORIGIN_FACILITY_NAME) && !rr.lane.try(:origin_region?)
        record_obj[ORIGIN_CITY]             = rr.lane.try(:origin_city) if selected_columns.include?(ORIGIN_CITY)
        record_obj[ORIGIN_STATE]            = rr.lane.try(:origin_state) if selected_columns.include?(ORIGIN_STATE)
        record_obj[DESTINATION_FACILITY_ID] = rr.lane.try(:destination_facility).try(:id) if selected_columns.include?(DESTINATION_FACILITY_ID) && !rr.lane.try(:destination_region?)
        record_obj[DESTINATION_FACILITY_COMPANY_NAME] = rr.lane.try(:destination_facility).try(:company).try(:name) if selected_columns.include?(DESTINATION_FACILITY_COMPANY_NAME) && !rr.lane.try(:destination_region?)
        record_obj[DESTINATION_FACILITY_COMPANY_ID] = rr.lane.try(:destination_facility).try(:company).try(:id) if selected_columns.include?(DESTINATION_FACILITY_COMPANY_ID) && !rr.lane.try(:destination_region?)
        record_obj[DESTINATION_FACILITY_CODE] = rr.lane.try(:destination_facility).try(:code) if selected_columns.include?(DESTINATION_FACILITY_CODE) && !rr.lane.try(:destination_region?)
        record_obj[DESTINATION_FACILITY_NAME] = rr.lane.try(:destination_facility).try(:name) if selected_columns.include?(DESTINATION_FACILITY_NAME) && !rr.lane.try(:destination_region?)
        record_obj[DESTINATION_CITY]        = rr.lane.try(:destination_city) if selected_columns.include?(DESTINATION_CITY)
        record_obj[DESTINATION_STATE]       = rr.lane.try(:destination_state) if selected_columns.include?(DESTINATION_STATE)
        record_obj[LOWER_LIMIT]             = rr.lower_unit_limit.to_f
        record_obj[HIGHER_LIMIT]            = rr.higher_unit_limit.to_f
        record_obj[TRUCK_CATEGORY_NAME]     = rr.serviced_truck_category.truck_category.try(:name) if rr.serviced_truck_category.present?
        record_obj[PRODUCT_CATEGORY_NAME]   = rr.product_category.try(:name)
        record_obj[FACILITY_CATEGORY_NAME]  = rr.facility_category.try(:name)

        record_obj[CHARGE_TYPE]             = rr.charge_type.try(:titleize)
        record_obj[CHARGE]                  = rr.forward_transportation_charges_per_unit.to_f
        record_obj[CHARGE_UOM]              = rr.unit
        record_obj[MIN_CHARGE]              = rr.min_charges
        record_obj[FIXED_CHARGE]            = rr.fixed_charges
      end

      record_obj[BASE_FUEL_PRICE]           = c.base_fuel_price.to_f
      record_obj[BASE_FUEL_PRICE_DATE]      = get_date(c.fuel_effective_date)
      record_obj[FUEL_LOCATION]             = c.fuel_location.try(:name)
      
      currency_code  = @current_company.try(:shipx_customer).try(:currency_code) 
      currency_code = (currency_code != "Rs.") ? currency_code : "Rupees" 

      record_obj[FUEL_TOLERANCE]            = c.base_fuel_price.to_f > 0 ? "(-#{c.lower_rate_revision_point}/+#{c.upper_rate_revision_point})  #{currency_code}" : ''
      record_obj[FUEL_REVISION_FIRST_ALERT] = get_date(c.revision_request_header.try(:revision_request_details).try(:last).try(:created_at))
      record_obj[FUEL_REVISION_ALERT_PRICE] = c.revision_request_header.try(:revision_request_details).try(:last).try(:requested_value).to_f
      record_obj[FUEL_DIFFERENCE]           = record_obj[FUEL_REVISION_ALERT_PRICE].to_f - record_obj[BASE_FUEL_PRICE].to_f

      record_obj[PAYMENT_MODE]                     = c.payment_mode.to_s.try(:humanize)
      record_obj[ROUNDING_LOGIC]                   = case c.rounding_logic
                                                     when "O" then "Round Off"
                                                     when "D" then "Round Down"
                                                     when "U" then "Round Up"
                                                     else nil
                                                     end
      record_obj[WEIGHT_PER_CFT]                   = c.weight_per_cft.to_f
      record_obj[IS_TAXABLE]                       = c.is_taxable? ? "Yes" : "No"
      record_obj[WHEN_TO_INVOICE]                  = c.when_to_invoice.try(:humanize)
      record_obj[INVOICE_FROM]                     = c.invoice_from_name
      record_obj[INVOICE_TO]                       = c.invoice_to_name
      record_obj[INVOICE_PRINT_LAYOUT]             = c.invoice_print_group
      record_obj[BILLING_CYCLE_PERIOD]             = c.billing_cycle_period.try(:humanize)
      record_obj[NUMBER_OF_INVOICES_IN_THE_PERIOD] = c.billing_cycle_number_of_invoices_in_the_period.to_i
      record_obj[STARTING_DAY]                     = c.billing_cycle_starting_day
      record_obj[STARTING_DATE]                    = c.billing_cycle_starting_date
      record_obj[COST_CENTER]                      = c.cost_center
      record_obj[PROFIT_CENTER]                    = c.profit_center
      record_obj[BUSINESS_AREA]                    = c.business_area
      record_obj[CREDIT_DAYS]                      = c.actual_credit_days
      record_obj[NOTES]                            = c.notes

      record_obj[ORIGINAL_SHIPPER]                 = Shipper.find_by_id(c.original_shipper_id).try(:name)
      record_obj[IS_ADHOC]                         = c.is_adhoc? ? "Yes" : "No"
      record_obj[DEFINED_BY]                       = c.defined_by.try(:humanize)
      record_obj[TRIP_LEVEL_CHARGE_REQUIRED]       = c.trip_level_charge_required? ? "Yes" : "No"
      record_obj[ATTACHED_VEHICLE_PERIOD]          = c.attached_vehicle_period.present? ? c.attached_vehicle_period.try(:humanize)
                                                                                        : "As Per Billing Cycle Period"
      record_obj[FREE_KMS_PERIOD]                  = c.free_km_period.try(:humanize)
      record_obj[CALENDAR]                         = c.calendar.try(:name)
      record_obj[FREE_HOURS_PER_DAY]               = c.free_hours_per_day.to_f
      record_obj[IS_SHIPPER_RISK]                  = c.is_shipper_risk? ? "Yes" : "No"
    end

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end
    sort_report(@record_array) unless @record_array.empty?
  end

  def sort_type(attribute)
    case 
      when DATE_ATTRIBUTES.include?(attribute)    then :date 
      else :string 
    end
  end

  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end

  def log_time(str)
    #memory_usage = 'RAM USAGE: ' + `pmap #{Process.pid} | tail -1`[10,40].strip
    @my_logger.info "########### #{str}"
  end

  def default_vendor_to_current_company?
    return false if @vendor_id.present?
    return true if @included_rating_rules_columns
    @customer_id != @current_company_id
  end

  def default_customer_to_current_company?
    return false if @customer_id.present?
    return true if @included_rating_rules_columns
    @vendor_id != @current_company_id
  end

end
