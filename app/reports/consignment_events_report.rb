require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class ConsignmentEventsReport
  include AdditionalCharges
  attr_accessor *ConsignmentEventsReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  CONSIGNEE_COMPANY_NAME    = 'consignee_company_name'
  CONSIGNEE_CITY            = 'consignee_city'
  CONSIGNEE_FACILITY_NAME   = 'consignee_facility_name'
  DESTINATION_STATE         = 'destination_state'
  CONSIGNOR_COMPANY_NAME    = 'consignor_company_name'
  CONSIGNOR_CITY            = 'consignor_city'
  CONSIGNOR_FACILITY_NAME   = 'consignor_facility_name'
  ORIGIN_STATE              = 'origin_state'

  EVENT_REPORTED_BY         = 'reported_by'
  EVENT_NOTES               = 'notes'
  EVENT_DATE                = 'event_date'
  EVENT_DATE_TIME           = 'event_date_time'
  EVENT_LOCATION            = 'event_location'
  EVENT_TYPE                = 'event_type'
  EVENT_CREATED_DATE        = 'event_recorded_date'

  CONSIGNMENT_NUMBER        = 'consignment_no'
  REFERENCE_NUMBER          = 'reference_number'


  SELECTED_ATTRIBUTES =[CONSIGNMENT_NUMBER, EVENT_DATE_TIME, EVENT_REPORTED_BY, EVENT_NOTES, EVENT_LOCATION, EVENT_TYPE]

  ALL_ATTRIBUTES      =[CONSIGNEE_CITY, CONSIGNEE_COMPANY_NAME, CONSIGNMENT_NUMBER, CONSIGNOR_CITY, DESTINATION_STATE, CONSIGNOR_COMPANY_NAME,
                        EVENT_DATE, EVENT_NOTES, EVENT_REPORTED_BY, EVENT_DATE_TIME, ORIGIN_STATE, REFERENCE_NUMBER, EVENT_LOCATION, EVENT_TYPE,
                        CONSIGNOR_FACILITY_NAME, CONSIGNEE_FACILITY_NAME, EVENT_CREATED_DATE]

  DATE_ATTRIBUTES     =[EVENT_DATE, EVENT_DATE_TIME, EVENT_CREATED_DATE]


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

    @record_array = []
    conditions = " occurred_at BETWEEN ? AND ? AND eventable_type = ?"
    values = [@start_date.midnight, @end_date_plus_one.midnight, TransportOrder.to_s]


    if @branch_is_user_location == 'yes'
      conditions << " AND event_location_facility_id = ?"
      values << user_location.id
    elsif @branch.present?
      conditions << " AND event_location_facility_id = ?"
      values << @branch
    end

    if !@event_types.blank?
      conditions << " AND event_type = ?"
      values << @event_types.to_s
    end

    cond_array = [] << conditions
    cond_array = cond_array + values

    events = Event.where(*cond_array).joins('inner join transport_orders on transport_orders.id = events.eventable_id').where('transport_orders.service_provider_id = ?', @current_company_id).order('id ASC').all

    @my_logger.info "############ Events size: #{events.size}"
    @my_logger.info "############ Selected Events: #{events.map { |c| c.id}.inspect}"

    @record_array = []
    events.each do |e|
    record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      record_obj[EVENT_REPORTED_BY]      = e.reported_by
      record_obj[EVENT_NOTES]            = e.description
      record_obj[EVENT_DATE_TIME]        = get_datetime(e.occurred_at)
      record_obj[EVENT_LOCATION]         = e.event_location
      record_obj[EVENT_TYPE]             = e.event_type

      record_obj[CONSIGNMENT_NUMBER] = e.eventable.number
    
    if @should_print_detailed_report == true

      record_obj[EVENT_DATE]             = get_date(e.occurred_at)
      record_obj[EVENT_CREATED_DATE]     = get_date(e.created_at)

      c = e.eventable
      record_obj[REFERENCE_NUMBER] = c.invoice_number
      record_obj[CONSIGNEE_COMPANY_NAME]  = c.consignee_company_name
      record_obj[CONSIGNOR_COMPANY_NAME]  = c.consignor_company_name
      record_obj[CONSIGNOR_FACILITY_NAME] = c.consignor_address.try(:name)
      record_obj[CONSIGNEE_FACILITY_NAME] = c.consignee_address.try(:name)
      record_obj[CONSIGNEE_CITY]          = c.consignee_city.present? ? c.consignee_city : c.consignee_address.try(:city)
      record_obj[CONSIGNOR_CITY]           = c.consignor_city.present? ? c.consignor_city : c.consignor_address.try(:city)
      record_obj[ORIGIN_STATE]             = c.consignor_state.present? ? c.consignor_state : c.consignor_address.try(:state)
      record_obj[DESTINATION_STATE]        = c.consignee_state.present? ? c.consignee_state : c.consignee_address.try(:state)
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
end
