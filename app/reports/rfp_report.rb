require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class RfpReport
  include AdditionalCharges
  attr_accessor *RfpReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  RFP_NAME              = 'rfp_name'
  RFP_DUE_DATE          = 'rfp_due_date'
  CONTRACT_START_DATE   = 'contract_start_date'
  CONTRACT_END_DATE     = 'contract_end_date'
  SERVICE_OPTION        = 'service_option'
  SERVICE_PROVIDER      = 'service_provider'

  ORIGIN_FACILITY_COMPANY_NAME  = 'origin_facility_company_name'
  ORIGIN_FACILITY_NAME          = 'origin_facility_name'
  ORIGIN_CITY                   = 'origin_city'
  ORIGIN_STATE                  = 'origin_state'

  DESTINATION_FACILITY_COMPANY_NAME  = 'destination_facility_company_name'
  DESTINATION_FACILITY_NAME          = 'destination_facility_name'
  DESTINATION_CITY                   = 'destination_city'
  DESTINATION_STATE                  = 'destination_state'

  RESPONSE_STATUS     = 'response_status' 
  TARGET_PRICE        = 'target_price'
  QUOTED_PRICE        = 'quoted_price'


  SELECTED_ATTRIBUTES =[RFP_NAME, RFP_DUE_DATE, CONTRACT_START_DATE, CONTRACT_END_DATE, SERVICE_OPTION, SERVICE_PROVIDER, ORIGIN_CITY, DESTINATION_CITY, RESPONSE_STATUS, TARGET_PRICE,
                        QUOTED_PRICE]

  ALL_ATTRIBUTES      =[RFP_NAME, RFP_DUE_DATE, CONTRACT_START_DATE, CONTRACT_END_DATE, SERVICE_OPTION, SERVICE_PROVIDER, ORIGIN_FACILITY_COMPANY_NAME, ORIGIN_FACILITY_NAME, 
                        ORIGIN_CITY, ORIGIN_STATE, DESTINATION_FACILITY_COMPANY_NAME, DESTINATION_FACILITY_NAME, DESTINATION_CITY, DESTINATION_STATE, RESPONSE_STATUS, TARGET_PRICE,
                        QUOTED_PRICE]

  DATE_ATTRIBUTES     =[RFP_DUE_DATE, CONTRACT_START_DATE, CONTRACT_END_DATE]
  NUMERIC_ATTRIBUTES  =[TARGET_PRICE, QUOTED_PRICE]


  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    log_time "============================================"
    log_time "########## attributes: #{attributes.sort.inspect}"
    
    log_time "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end
    @current_company = user.employed_by
    selected_columns.select! { |x| x.strip.length > 0 }
    @should_print_detailed_report = (selected_columns - SELECTED_ATTRIBUTES).present?
    @ordered_keys = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############

    log_time "initializtion done, prepare report now"
    prepare_report
    log_time "REPORT Preparation complete"
  end

  def prepare_report

    @record_array = []

    states = []
    states += [Response::UNDER_REVIEW] if @response_under_review == 'true'
    states += [Response::INITIALIZED] if @waiting_for_response == 'true'
    states += [Response::REJECTED] if @response_rejected == 'true'

    states_str = states.map { |state| "'#{state}'" }.join(', ')
    
    if states_str.present?
      conditions = "(status in (#{states_str})"
    else
      conditions = "(status not in ('refined','canceled')"
    end
      values = []

    if @response_accepted == 'true' || @response_provided == 'true'
      conditions << " OR status = ?"
      values << Response::RESPONDED
      if (@response_accepted == 'true' && @response_provided == 'true')
        conditions << " OR is_booked = '1'"
      elsif @response_accepted == 'true' && @response_provided != 'true'
        conditions << " AND is_booked = '1'"
      elsif @response_accepted != 'true' && @response_provided == 'true'
        conditions << " AND is_booked = '0'"
      end
    end

    conditions << " )"

    if @rfp_name.present?
      conditions << " AND exists (select '1' from requests req where req.id = responses.request_id AND req.requester_id = ? AND exists (select '1' from proposal_request_headers prh where prh.id = req.proposal_request_header_id and prh.reference = ?))"
      values << @current_company.id
      values << @rfp_name.to_s
    end

    if @service_provider_id.present?
      conditions << " AND service_provider_id = ?"
      values << @service_provider_id
    end

    cond_array = [] << conditions
    cond_array = cond_array + values

    responses = Response.where(*cond_array).order('id ASC').all

    @my_logger.info "############ Responses size: #{responses.size}"
    @my_logger.info "############ Selected Responses: #{responses.map { |rr| rr.id}.inspect}"

    @record_array = []
    responses.each do |res|
    record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

      req = res.request
      prh = req.proposal_request_header
      record_obj[RFP_NAME]                  = prh.reference
      record_obj[RFP_DUE_DATE]              = get_date(prh.due_at)
      record_obj[CONTRACT_START_DATE]       = get_date(prh.starts_at)
      record_obj[CONTRACT_END_DATE]         = get_date(prh.ends_at)
      record_obj[SERVICE_OPTION]            = res.provided_service_option.try(:name)
      record_obj[SERVICE_PROVIDER]          = res.service_provider.try(:name)
      record_obj[ORIGIN_CITY]               = req.origin_city
      record_obj[DESTINATION_CITY]          = req.destination_city
      record_obj[RESPONSE_STATUS]           = res.readable_status
      record_obj[TARGET_PRICE]              = req.target_price.to_f
      record_obj[QUOTED_PRICE]              = res.total.to_f
    
    if @should_print_detailed_report == true
      org_facility = req.origin_facility
      des_facility = req.destination_facility
      
      record_obj[ORIGIN_FACILITY_COMPANY_NAME]      = org_facility.company.try(:name) if org_facility.present?
      record_obj[ORIGIN_FACILITY_NAME]              = org_facility.try(:name)
      record_obj[ORIGIN_STATE]                      = req.origin_state
      record_obj[DESTINATION_FACILITY_COMPANY_NAME] = des_facility.company.try(:name) if des_facility.present?
      record_obj[DESTINATION_FACILITY_NAME]         = des_facility.try(:name)
      record_obj[DESTINATION_STATE]                 = req.destination_state
    end

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end
  end

  def sort_type(attribute)
    case 
      when DATE_ATTRIBUTES.include?(attribute)    then :date 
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