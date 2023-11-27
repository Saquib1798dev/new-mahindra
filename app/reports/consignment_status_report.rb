require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class ConsignmentStatusReport
  include AdditionalCharges
  attr_accessor *ConsignmentStatusReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  CONSIGNEE_NAME            = 'consignee_name'
  CONSIGNEE_COMPANY_NAME    = 'consignee_company_name'
  CONSIGNEE_ADDRESS         = 'consignee_address'
  CONSIGNEE_PHONE           = 'consignee_phone'
  CONSIGNEE_FACILITY_CODE   = 'consignee_facility_code'
  CONSIGNEE_FACILITY_NAME   = 'consignee_facility_name'

  CONSIGNOR_COMPANY_NAME    = 'consignor_company_name'
  CONSIGNOR_ADDRESS         = 'consignor_address'
  CONSIGNOR_CITY            = 'consignor_city'
  CONSIGNEE_CITY            = 'consignee_city'
  CONSIGNOR_STATE           = 'consignor_state'
  CONSIGNEE_STATE           = 'consignee_state'
  CONSIGNOR_FACILITY_CODE   = 'consignor_facility_code'
  CONSIGNOR_FACILITY_NAME   = 'consignor_facility_name'

  CONSIGNMENT_NUMBER        = 'consignment_no'
  CONSIGNMENT_STATUS        = 'consignment_status'
  CONSIGNMENT_WEIGHT        = 'weight'
  REFERENCE_NUMBER          = 'reference_number'
  REFERENCE_1               = 'ref1'
  REFERENCE_2               = 'ref2'
  CONSIGNMENT_SERVICE       = 'service'

  CONSIGNMENT_CREATION_DATE = 'consignment_creation_date'
  CONSIGNMENT_CREATION_TIME = 'consignment_creation_time'
  DISPATCH_DATE             = 'dispatch_date'
  DISPATCH_TIME             = 'dispatch_time'  
  DELIVERY_DATE             = 'delivery_date'
  DELIVERY_TIME             = 'delivery_time'
  READY_FOR_PICKUP_DATE     = 'ready_for_pickup_date'

  CURRENT_LOCATION          = 'current_location'
  DELIVERY_STATUS           = 'delivery_status'
  TOTAL_PACKAGE_QUANTITY    = 'total_packages'

  CURRENT_ETA               = 'current_eta'
  ORIG_ETA                  = 'original_eta'
  DELAY_DAYS                = 'delay_days'



  REPORT_ATTRIBUTES   = [CONSIGNMENT_NUMBER, REFERENCE_NUMBER, CONSIGNOR_COMPANY_NAME, CONSIGNEE_COMPANY_NAME, DELIVERY_DATE, CONSIGNMENT_WEIGHT, TOTAL_PACKAGE_QUANTITY]

  NON_DETAILED_ATTRIBUTES = [ CONSIGNEE_COMPANY_NAME, CONSIGNEE_FACILITY_CODE, CONSIGNMENT_NUMBER, CONSIGNMENT_WEIGHT, CONSIGNOR_COMPANY_NAME, CONSIGNOR_FACILITY_CODE, CURRENT_ETA,
                              CONSIGNOR_FACILITY_NAME, CONSIGNEE_FACILITY_NAME, DELAY_DAYS, DELIVERY_DATE, DELIVERY_STATUS, ORIG_ETA, REFERENCE_1, REFERENCE_2, REFERENCE_NUMBER,
                              TOTAL_PACKAGE_QUANTITY, CONSIGNMENT_STATUS]

  DETAILED_ATTRIBUTES = [ CONSIGNEE_ADDRESS, CONSIGNEE_COMPANY_NAME, CONSIGNEE_FACILITY_CODE, CONSIGNEE_NAME, CONSIGNEE_PHONE, DELIVERY_DATE, CONSIGNMENT_STATUS,
                          CONSIGNMENT_CREATION_DATE, CONSIGNMENT_CREATION_TIME, CONSIGNMENT_NUMBER, CONSIGNMENT_SERVICE, CONSIGNMENT_WEIGHT,
                          CONSIGNOR_ADDRESS, CONSIGNOR_CITY,CONSIGNEE_CITY, CONSIGNOR_STATE,CONSIGNEE_STATE, CONSIGNOR_COMPANY_NAME, CONSIGNOR_FACILITY_CODE, CONSIGNOR_FACILITY_NAME, CONSIGNEE_FACILITY_NAME,
                          CURRENT_ETA, CURRENT_LOCATION, DELAY_DAYS,READY_FOR_PICKUP_DATE, DELIVERY_STATUS, DELIVERY_TIME, DISPATCH_DATE, DISPATCH_TIME, ORIG_ETA,
                          REFERENCE_1, REFERENCE_2, REFERENCE_NUMBER, TOTAL_PACKAGE_QUANTITY]

  ## for sorting
  DATE_ATTRIBUTES     = [ DISPATCH_DATE, DELIVERY_DATE, CONSIGNMENT_CREATION_DATE, CURRENT_ETA, ORIG_ETA]
  TIME_ATTRIBUTES     = [ CONSIGNMENT_CREATION_TIME, DISPATCH_TIME, DELIVERY_TIME]
  NUMERIC_ATTRIBUTES  = [ TOTAL_PACKAGE_QUANTITY, DELAY_DAYS]
  TOTALABLE_ATTRIBUTES = NUMERIC_ATTRIBUTES + [CONSIGNMENT_WEIGHT]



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

    @should_print_line_items      =  selected_columns.present? ? true : false
    @should_print_detailed_report =  (selected_columns - REPORT_ATTRIBUTES).present? ? true : false

    if @should_print_detailed_report   == true
      @ordered_keys = @should_print_line_items == true ? DETAILED_ATTRIBUTES : DETAILED_ATTRIBUTES
    else
      @ordered_keys = @should_print_line_items == true ? NON_DETAILED_ATTRIBUTES : NON_DETAILED_ATTRIBUTES
    end

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date
    @user_location = user.facility


    log_time "########## start_date: #{@start_date.inspect}"
    log_time "########## end_date: #{@end_date.inspect}"
    log_time "initializtion done, prepare report now"
    prepare_report(@user_location)
    log_time "REPORT Preparation complete"
  end

  def prepare_report(user_location)

    @consignments = []
    @date_type = ConsignmentStatusReportForm::DELIVERY_DATE if @date_type.blank?
    @delivered_consignments = 'true' if @created_consignments != 'true' && @dispatched_consignments != 'true' && @delivered_consignments != 'true'

    states = []
    states += [Lr::CREATED, Lr::PICKUP_RECORDED] if @created_consignments == 'true'
    states += [Lr::DISPATCHED] if @dispatched_consignments == 'true'
    states += [Lr::DELIVERED] if @delivered_consignments == 'true'

    states_str = states.map { |state| "'#{state}'" }.join(', ')


    conditions = "shipper_id = ? AND (is_secondary is null or is_secondary = ?) AND state in (#{states_str}) "
    values = [@current_company_id.to_i, false]

    if @consignor_facility_name.present? && @consignor_company_id.present?
      conditions << " AND consignor_company_id = ? AND consignor_address_id = ?"
      values <<  @consignor_company_id << @consignor_address_id
    end

    if @consignor_location_is_user_location == 'yes'
      conditions << " AND consignor_address_id = ?"
      values << user_location.id
    end

    if @consignee_facility_name.present? && @consignee_company_id.present?
      conditions << " AND consignee_company_id = ? AND consignee_address_id = ?"
      values <<  @consignee_company_id << @consignee_address_id
    end

    if @consignee_location_is_user_location == 'yes'
      conditions << " AND consignee_address_id = ?"
      values << user_location.id
    end

    if @date_type == ConsignmentStatusReportForm::DELIVERY_DATE
      conditions << " AND delivered_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == ConsignmentStatusReportForm::DELIVERY_RECORDED_DATE
      conditions << " AND exists (select '1' from events where event_type = ? AND eventable_type = ? AND eventable_id = transport_orders.id AND created_at BETWEEN ? AND ?)"
      values << Event::DELIVERED
      values << TransportOrder.to_s
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == ConsignmentStatusReportForm::READY_FOR_PICKUP_DATE
      conditions << " AND ready_for_pickup_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == ConsignmentStatusReportForm::DISPATCH_DATE
      conditions << " AND dispatch_date BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    end

    if @service_id.present?
      conditions << " AND service_id = ?"
      values << @service_id
    end

    if @reason_for_delay_code_id.present?
      conditions << " AND reason_for_delay_code_id = ?"
      values <<  @reason_for_delay_code_id
    end

    if @delayed_by_eta == ConsignmentStatusReportForm::DELAYED_BY_CURRENT_ETA
      conditions << " AND ((state = ? and current_eta < delivered_at) or (state != 'delivered' and current_eta < ?))"
      values << Lr::DELIVERED
      values << Time.current
    elsif @delayed_by_eta == ConsignmentStatusReportForm::DELAYED_BY_ORIG_ETA
      conditions << " AND ((state = ? and original_eta < delivered_at) or (state != 'delivered' and original_eta < ?))"
      values << Lr::DELIVERED
      values << Time.current
    end

    cond_array = [] << conditions
    cond_array = cond_array + values

    consignments = Lr.where(*cond_array).order('id ASC').all

    @my_logger.info "############ Consignments size: #{consignments.size}"
    @my_logger.info "############ Selected Consignments: #{consignments.map { |c| c.id}.inspect}"

    @record_array = []
    consignments.each do |c|
      ############
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      ############

      if c.state == Lr::DELIVERED
        units_delivered, units_damaged, total_units = 0, 0, 0

        c.lr_contents.each do |content|
          units_delivered += content.units_delivered if content.units_delivered
          units_damaged   += content.units_damaged + content.units_short if content.units_damaged && content.units_short
          total_units     += content.units if content.units
        end

        if units_delivered == 0 
          record_obj[DELIVERY_STATUS] = 'Returned'
        else
          record_obj[DELIVERY_STATUS] = (units_delivered < total_units) ? 'Partially Delivered' : 'Delivered'
        end

        next if @delivery_status == (units_delivered == total_units && units_damaged == 0)
      end


      first_manifest                = c.manifests.first

      consignment_dispatch_or_pickup_recorded_date = c.dispatch_event_occurred_at || c.loading_finished_at
      consignment_pickup_ready_date = c.ready_for_pickup_at || c.created_at
      manifest_dispatch_date, manifest_creation_date = nil, nil
      if first_manifest.present?
        dispatch_event = first_manifest.dispatch_event
        if dispatch_event.present?
          manifest_dispatch_date = dispatch_event.occurred_at
        else
          manifest_creation_date = first_manifest.created_at
        end
      end

      dispatch_date = nil
      if manifest_dispatch_date.present?
        dispatch_date = manifest_dispatch_date
      elsif consignment_dispatch_or_pickup_recorded_date.present?
        dispatch_date = consignment_dispatch_or_pickup_recorded_date
      elsif manifest_creation_date.present?
        dispatch_date = manifest_creation_date
      elsif consignment_pickup_ready_date.present?
        dispatch_date = consignment_pickup_ready_date
      end

      delivery_date = c.delivered_at
      if delivery_date.present? && dispatch_date > delivery_date
        dispatch_date = delivery_date
      end

      record_obj[CONSIGNMENT_NUMBER] = c.number
      record_obj[CONSIGNMENT_STATUS] = c.state
      record_obj[REFERENCE_NUMBER] = c.invoice_number
      record_obj[REFERENCE_1] = c.ref1
      record_obj[REFERENCE_2] = c.ref2
      record_obj[CONSIGNMENT_WEIGHT] = "#{c.weight} #{c.weight_measure}"
      record_obj[CONSIGNEE_COMPANY_NAME] = c.consignee_company_name
      record_obj[CONSIGNOR_COMPANY_NAME] = c.consignor_company_name
      record_obj[CONSIGNOR_FACILITY_CODE] = c.consignor_address_code
      record_obj[CONSIGNOR_FACILITY_NAME] = c.consignor_address_name
      record_obj[CONSIGNEE_FACILITY_CODE] = c.consignee_address_code
      record_obj[CONSIGNEE_FACILITY_NAME] = c.consignee_address_name
      record_obj[CURRENT_ETA] = get_datetime(c.current_eta)
      record_obj[ORIG_ETA]    = get_datetime(c.original_eta)
      record_obj[DELIVERY_DATE]  = get_date(delivery_date)
      record_obj[TOTAL_PACKAGE_QUANTITY] = c.number_of_packages
      record_obj[DELAY_DAYS] = (delivery_date.to_date - c.original_eta.to_date ).to_i if c.original_eta.present? && delivery_date.present?

      if @should_print_detailed_report == true
        record_obj[CONSIGNMENT_SERVICE] = c.provided_service_option.try(:name)
        record_obj[CONSIGNMENT_CREATION_DATE] = get_date(c.created_at)
        record_obj[CONSIGNMENT_CREATION_TIME] = get_time(c.created_at)
        record_obj[CURRENT_LOCATION]        = c.tracking_status
        record_obj[DISPATCH_DATE] = get_date(dispatch_date)
        record_obj[DISPATCH_TIME] = get_time(dispatch_date)
        record_obj[READY_FOR_PICKUP_DATE] = get_datetime(c.ready_for_pickup_at)
        record_obj[DELIVERY_TIME]  = get_time(delivery_date)

        record_obj[CONSIGNEE_NAME]           = c.consignee_name
        record_obj[CONSIGNEE_ADDRESS]        = c.consignee_address_text
        record_obj[CONSIGNEE_PHONE]          = c.consignee_phone.present? ? "\"#{c.consignee_phone}\"" : "\"#{c.consignee_address.try(:phone_number)}\""

        record_obj[CONSIGNOR_ADDRESS]        = c.consignor_address_text
        record_obj[CONSIGNOR_CITY]           = c.consignor_city.present? ? c.consignor_city : c.consignor_address.try(:city)
        record_obj[CONSIGNEE_CITY]           = c.consignee_city.present? ? c.consignee_city : c.consignee_address.try(:city)
        record_obj[CONSIGNOR_STATE]          = c.consignor_state.present? ? c.consignor_state : c.consignor_address.try(:state)
        record_obj[CONSIGNEE_STATE]          = c.consignee_state.present? ? c.consignee_state : c.consignee_address.try(:state)

      end
      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end
    sort_report(@record_array) unless @record_array.empty?
    log_time "Consignment Status Report, Number of records: #{@record_array.size}"
  end

  def sort_type(attribute)
    case 
      when DATE_ATTRIBUTES.include?(attribute)    then :date 
      when TIME_ATTRIBUTES.include?(attribute)    then :time 
      when NUMERIC_ATTRIBUTES.include?(attribute) then :number 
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
end
