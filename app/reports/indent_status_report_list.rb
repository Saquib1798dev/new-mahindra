require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class IndentStatusReportList
attr_accessor *IndentStatusReportForm::ATTRIBUTES + ['date_difference']
attr_reader   :record_array, :criteria, :ordered_keys, :selected_columns

REQUEST_NO              = 'request_no'
CHALLAN_NUMBER          = 'challan_number'
STATE                   = 'state' 
NUMBER_OF_PLACEMENTS    = 'number_of_placements'
NUMBER_OF_TRUCKS        = 'number_of_trucks'
REASON_FOR_CANCELLATION = 'reason_for_cancellation'
TRUCK_TYPE              = 'truck_type'
INDENT_TRUCK_TYPE       = 'indent_truck_type'
VEHICLE_NO              = 'vehicle_no'
READY_FOR_PICKUP_AT     = 'ready_for_pickup_at'
VEHICLE_ARRIVED_AT      = 'vehicle_arrived_at'
VENDOR_NAME             = 'vendor_name'
SHIPPER_NAME            = 'shipper'
CONSIGNOR               = 'consignor'
CONSIGNEE               = 'consignee'
CONSIGNOR_FACILITY      = 'consignor_facility'
CONSIGNOR_FACILITY_CODE = 'consignor_facility_code'
ORIGIN_STATE            = 'origin_state'
ORIGIN_CITY             = 'origin_city'
CONSIGNEE_FACILITY      = 'consignee_facility'
CONSIGNEE_FACILITY_CODE = 'consignee_facility_code'
DESTINATION_STATE       = 'destination_state'
DESTINATION_CITY        = 'destination_city'
INDENT_CREATION_DATE    = 'indent_creation_date'
INDENT_TYPE             = 'indent_type'
SELL_SIDE_FREIGHT_CHARGES = 'sell_side_freight_charges'
SELL_SIDE_TOTAL_CHARGES   = 'sell_side_total_charges'
BUY_SIDE_FREIGHT_CHARGES  = 'buy_side_freight_charges'
BUY_SIDE_TOTAL_CHARGES    = 'buy_side_total_charges'
VHC_CREATED_DATE            = 'VHC_created_date'
VHC_CREATED_TIME            = 'VHC_created_time'
VHC_READY_FOR_PICKUP_TIME   = 'VHC_ready_for_pickup_time'
REPORT_ATTRIBUTES   = [ REQUEST_NO,CHALLAN_NUMBER,STATE,NUMBER_OF_PLACEMENTS,NUMBER_OF_TRUCKS,REASON_FOR_CANCELLATION,TRUCK_TYPE,INDENT_TRUCK_TYPE,VEHICLE_NO,READY_FOR_PICKUP_AT,VEHICLE_ARRIVED_AT,VENDOR_NAME,SHIPPER_NAME,CONSIGNOR,CONSIGNEE,CONSIGNOR_FACILITY,CONSIGNOR_FACILITY_CODE,ORIGIN_CITY,ORIGIN_STATE,CONSIGNEE_FACILITY,DESTINATION_CITY,DESTINATION_STATE,CONSIGNEE_FACILITY_CODE,INDENT_CREATION_DATE,INDENT_TYPE,SELL_SIDE_FREIGHT_CHARGES,SELL_SIDE_TOTAL_CHARGES,BUY_SIDE_FREIGHT_CHARGES,BUY_SIDE_TOTAL_CHARGES,
                       VHC_CREATED_DATE,VHC_CREATED_TIME,VHC_READY_FOR_PICKUP_TIME  ]
TOTALABLE_COLUMNS = [SELL_SIDE_FREIGHT_CHARGES,SELL_SIDE_TOTAL_CHARGES,BUY_SIDE_FREIGHT_CHARGES,BUY_SIDE_TOTAL_CHARGES]

def initialize(attributes, user)
  @my_logger  = Rails.logger
  @my_logger.info "============================================"
  @my_logger.info "########## attributes: #{attributes.sort.inspect}"
  @my_logger.info "initializing"
  attributes.each do |k, v|
    send "#{k}=", v
  end
  @selected_columns =  REPORT_ATTRIBUTES 
  @ordered_keys = REPORT_ATTRIBUTES
  ############
  @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
  @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
  ############
  @current_user = user
  @list_of_attributes = attributes
  @company = user.employed_by
  @limit = 1000 if @report_format == HTML_FORMAT
  @date = Date.current
  @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
  @my_logger.info "########## start_date: #{@start_date.inspect}"
  @my_logger.info "########## end_date: #{@end_date.inspect}"
  @my_logger.info "initializtion done, prepare report now"
  prepare_report    
end

def prepare_report
  if !summary 
      conditions = "system_request_type = ?"
      values = ["VEHICLE"]  
      conditions << " and ready_for_pickup_at BETWEEN ? AND ?"
      values << @start_date.beginning_of_day
      values << @end_date.end_of_day
      cond_array = [] << conditions
      cond_array = cond_array + values
      @indent_count = Quote.where(requestable_id: nil).where(*cond_array)
      @date = Date.current
      if ['0', '1', '2','3','4', '5'].include? @date_difference
        conditions = "system_request_type = ? and ready_for_pickup_at < ?"
        values = ["VEHICLE", Date.yesterday]
      elsif ['6', '7','8','9', '10', '11'].include? @date_difference
        conditions = "system_request_type = ? and  ready_for_pickup_at BETWEEN ? AND ?"
        values = ["VEHICLE", Date.yesterday.beginning_of_day,Date.yesterday.end_of_day]
      elsif ['12','13','14', '15', '16', '17'].include? @date_difference
        conditions = "system_request_type = ? and ready_for_pickup_at BETWEEN ? AND ?"
        values = ["VEHICLE",Date.current.beginning_of_day,Date.current.end_of_day]
      elsif ['18','19', '20', '21', '22','23'].include? @date_difference
        conditions = "system_request_type = ? and ready_for_pickup_at BETWEEN ? AND ?"
        values = ["VEHICLE", Date.tomorrow.beginning_of_day,Date.tomorrow.end_of_day]
      elsif ['24', '25', '26', '27', '28', '29'].include? @date_difference
        conditions = "system_request_type = ? and ready_for_pickup_at > ?"
        values = ["VEHICLE", Date.tomorrow]          
      else
        conditions = "system_request_type = ?"
        values = ["VEHICLE"]
      end

      @cond_array = [] << conditions
      @cond_array = @cond_array + values
      if @shipper_id.present?
        shipper_ids = @shipper_id
      else
        if @current_user.has_privilege?(:search_consignment_across_facilities)
          shipper_ids = @company.primary_customers.where(state: [Company::CREATED_STATE,Company::ACTIVE_STATE]).pluck('companies.id')
        else
          shipper_ids = @current_user.subscribed_or_primary_customer_list.map(&:last)
        end
      end
      facility_ids = @pickup_branch_id.present? ? [@pickup_branch_id].flatten : @current_user.subscribed_facility_list.map(&:last)
      quotes = @indent_count.where(*@cond_array)
               .where(requester_id: shipper_ids)
               .joins(:quote_service_provider_responses).group('requests.id').group(:ready_for_pickup_at)
      if @company.is_a?(Shipper)
	query =  quotes.where("origin_facility_id in (?) or destination_facility_id in (?)", facility_ids, facility_ids)
      else
        quotes = quotes.where('responses.service_provider_id = ? AND responses.serving_facility_id IN (?)', @current_user.company, facility_ids)
      end
      if ['1', '7', '13','19','25','31'].include? @date_difference
        quotes = quotes.select{|q| q.is_canceled?.present?} 
      elsif ['2', '8', '14','20','26','32'].include? @date_difference
        quotes = quotes.select{|q| q.indent_placement.present?  && !q.is_canceled?} 
      elsif ['3', '9', '15','21','27','33'].include? @date_difference
        quotes = quotes.select{|q| q.indent_pending_placement && !q.is_canceled? && q.number_of_trucks_required.to_i != q.indent_placement.size.to_i }
      elsif ['4', '10', '16','22','28','34'].include? @date_difference
        quotes = quotes.select{|q| q.pending_vehicle_arrival}
      elsif ['5', '11', '17','23','29','35'].include? @date_difference
        quotes = quotes.select{|q| q.indent_status.present?}
      elsif ['0', '6', '12','18','24','30'].include? @date_difference
        quotes = quotes
      end
  else
      conditions = "system_request_type = ? and ready_for_pickup_at >= ?"
      values = ["VEHICLE", 10.days.ago]
      if @shipper_id.present?
        shipper_ids = @shipper_id
      else
        if @current_user.has_privilege?(:search_consignment_across_facilities) 
           shipper_ids = @company.primary_customer_name_list.map(&:last)
         else
           shipper_ids = @current_user.subscribed_or_primary_customer_list.map(&:last)
         end
      end
      if @pickup_branch_id.present?
        facility_ids = [@pickup_branch_id]
      else
        facility_ids = @current_user.subscribed_facility_list.map(&:last)
      end
      cond_array = [] << conditions
      cond_array = cond_array + values
      quotes = Quote.where(requestable_id: nil)
                           .where(*cond_array)
                           .where(requester_id: shipper_ids)
                           .joins(:quote_service_provider_responses).group(:request_id).group(:ready_for_pickup_at)
      if @company.is_a?(Shipper)
	query =  quotes.where("origin_facility_id in (?) or destination_facility_id in (?)", facility_ids, facility_ids)
      else
        quotes = quotes.where('responses.service_provider_id = ? AND responses.serving_facility_id IN (?)', @current_user.company, facility_ids)
      end
end
  @record_array = []
      if ['4', '9', '14','19','24','29'].include? @date_difference
        challans = quotes.map{|pr| pr.procurement_requests.map{|pr| pr.challans.select{|ch| [Lr::DISPATCHED, Lr::DELIVERED ].include?(ch.state)}}}.flatten          
      elsif ['2', '7', '12','17','22','27'].include? @date_difference
        challans = quotes.map{|pr| pr.procurement_requests.map{|pr| pr.challans.reject(&:canceled?)}}.flatten      
      end

    total_record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
    totalable_columns = TOTALABLE_COLUMNS
    if totalable_columns.present? && totalable_columns.size > 0
      totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = 0.0 if total_record_obj.respond_to?("#{totalable_column}=")}
    end

  batch_counter = 1
  log_time "Processing Batches" do
  ch_ids = challans.map(&:id) unless challans.nil?
  if ch_ids.present?
     relations_to_preload = [:request, :quote, :events, :booked_procurement_response, :consignor_company, :consignee_company, :consignor_address, :consignee_address, :provided_service_option, :vehicle, :truck_category, :charge_line_items, :shipper]
    ch_ids.each_slice(400) do |batch|
     log_time "Processing Batch #{batch_counter}" do
     batch_counter = batch_counter + 1
     challans = Challan.where(id: batch).preload(relations_to_preload).all
     challans.each do |ch|
        record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
        record_obj[CHALLAN_NUMBER]            = "#{ch.number}"
        record_obj[INDENT_CREATION_DATE]      =  get_datetime(ch.requestable.created_at)
        record_obj[INDENT_TYPE]               = "#{ch.requestable.pickup_request_type }"
        record_obj[REQUEST_NO]                = "#{ch.requestable.reference_number}"
        record_obj[CONSIGNOR]                 = "#{ch.consignor_company_name}"
        record_obj[CONSIGNEE]                 = "#{ch.consignee_company_name}"
        record_obj[TRUCK_TYPE]                = "#{ch.truck_category.try(:name)}"
        record_obj[INDENT_TRUCK_TYPE]         = "#{ch.requestable.try(:truck_category).try(:name)}"
        record_obj[NUMBER_OF_TRUCKS]          = "#{ch.number_of_trucks_required.to_i }"
        record_obj[NUMBER_OF_PLACEMENTS]      = "1"
        record_obj[CONSIGNOR_FACILITY]        = "#{ch.consignor_facility_name}"
        record_obj[ORIGIN_STATE]              = "#{ch.consignor_state.presence || ch.request.origin_state}"
        record_obj[ORIGIN_CITY]               = "#{ch.consignor_city.presence || ch.request.origin_city}"
        record_obj[CONSIGNEE_FACILITY]        = "#{ch.consignee_facility_name}"
        record_obj[DESTINATION_STATE]         = "#{ch.consignee_state.presence || ch.request.destination_state}"
        record_obj[DESTINATION_CITY]          = "#{ch.consignee_city.presence || ch.request.destination_city}"
        record_obj[VEHICLE_NO]                = "#{ch.vehicle.try(:registration_number)}"
        record_obj[VENDOR_NAME]               = "#{ch.service_provider.try(:name)}"
        record_obj[STATE]                     = "#{ch.state}"
        record_obj[SHIPPER_NAME]              = "#{ch.shipper.name}"
        record_obj[READY_FOR_PICKUP_AT]       = get_datetime(ch.requestable.ready_for_pickup_at)
        record_obj[VEHICLE_ARRIVED_AT]        = get_datetime(ch.vehicle_placed_event.try(:occurred_at))
        record_obj[CONSIGNOR_FACILITY_CODE]   = "#{ch.consignor_facility_code}"        
        record_obj[CONSIGNEE_FACILITY_CODE]   = "#{ch.consignee_facility_code}"
        record_obj[SELL_SIDE_FREIGHT_CHARGES] = ch.requestable.is_a?(Request) && @current_user.has_privilege?('view_charges') ? ch.requestable.booked_response.try(:freight_charge).to_f : nil.to_f
        record_obj[SELL_SIDE_TOTAL_CHARGES]   = ch.requestable.is_a?(Request) && @current_user.has_privilege?('view_charges') ? ch.requestable.booked_response.try(:total_charge).to_f : nil.to_f
        record_obj[BUY_SIDE_FREIGHT_CHARGES]  = ch.try(:freight_charge).to_f if @current_user.has_privilege?('view_procurement_charges')
        record_obj[BUY_SIDE_TOTAL_CHARGES]    = ch.try(:total_charge).to_f if @current_user.has_privilege?('view_procurement_charges')
        record_obj[VHC_CREATED_DATE]          = get_date(ch.created_at)
        record_obj[VHC_CREATED_TIME]          = get_time(ch.created_at)
        record_obj[VHC_READY_FOR_PICKUP_TIME] = get_datetime(ch.try(:ready_for_pickup_at))
        add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
    end
  end
  end
  else
   relations_to_preload = [:events, :truck_category, :origin_facility, :destination_facility, :consignor_company, :consignee_company, :quote_service_provider_responses, {:procurement_requests => {:challans => [  :vehicle, :truck_category]}}]
   q_ids = quotes.nil? ? [] : quotes.map(&:id)
   q_ids.each_slice(400) do |batch|
   log_time "Processing Batch #{batch_counter}" do
   batch_counter = batch_counter + 1
   quotes = Quote.where(id: batch).preload(relations_to_preload).all
   quotes.each do |q|
        record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
        record_obj[REQUEST_NO]                = "#{q.reference_number}"
        record_obj[INDENT_CREATION_DATE]      =  get_datetime(q.created_at)
        record_obj[INDENT_TYPE]               = "#{q.pickup_request_type }"
	record_obj[STATE]                     = "#{q.procurement_requests.map{|pr| pr.challans.reject(&:canceled?).map(&:status)}.flatten.join(", ")}"
        record_obj[CHALLAN_NUMBER]            = "#{q.procurement_requests.map{|pr| pr.challans.reject(&:canceled?).map(&:number)}.flatten.join(", ") }"
        record_obj[SHIPPER_NAME]              = "#{q.shipper.name}"
        record_obj[CONSIGNOR]                 = "#{q.consignor_company_name}"
        record_obj[CONSIGNEE]                 = "#{q.consignee_company_name}"
        record_obj[TRUCK_TYPE]                = "#{q.truck_category.try(:name)}"
        record_obj[INDENT_TRUCK_TYPE]         = "#{q.truck_category.try(:name)}"
        record_obj[NUMBER_OF_TRUCKS]          = "#{q.number_of_trucks_required.to_i }"
        record_obj[NUMBER_OF_PLACEMENTS]      = "#{q.indent_placement.size.to_i}"
        record_obj[REASON_FOR_CANCELLATION]   = "#{q.reason_for_closing}"
        record_obj[CONSIGNOR_FACILITY]        = "#{q.origin_facility.try(:name)}"
        record_obj[ORIGIN_STATE]              = "#{q.origin_facility.try(:state).presence || q.try(:origin_state)}"
        record_obj[ORIGIN_CITY]               = "#{q.origin_facility.try(:city).presence || q.try(:origin_city)}"
        record_obj[READY_FOR_PICKUP_AT]       = get_datetime(q.ready_for_pickup_at)
        record_obj[CONSIGNEE_FACILITY]        = "#{q.destination_facility.try(:name)}"
        record_obj[DESTINATION_STATE]         = "#{q.destination_facility.try(:state).presence || q.try(:destination_state)}"
        record_obj[DESTINATION_CITY]          = "#{q.destination_facility.try(:city).presence || q.try(:destination_city)}"
        record_obj[VEHICLE_ARRIVED_AT]= (q.procurement_requests.present? && q.procurement_requests.map {|pr| pr.challans.reject(&:canceled?)}.flatten.present? && q.procurement_requests.map {|pr| pr.challans.reject(&:canceled?)}.flatten.last.events.where(:event_type=> "VEHICLE_PLACED").present? ) ? get_datetime(q.procurement_requests.map {|pr| pr.challans.reject(&:canceled?)}.flatten.last.events.where(:event_type=> "VEHICLE_PLACED").last.try(:occurred_at)):nil
        record_obj[CONSIGNOR_FACILITY_CODE]   = "#{q.origin_facility.try(:code)}"        
        record_obj[CONSIGNEE_FACILITY_CODE]   = "#{q.destination_facility.try(:code)}"
        record_obj[SELL_SIDE_FREIGHT_CHARGES] = q.booked_response.try(:freight_charge).to_f if @current_user.has_privilege?('view_charges')
        record_obj[SELL_SIDE_TOTAL_CHARGES]   = q.booked_response.try(:total_charge).to_f if @current_user.has_privilege?('view_charges')
        record_obj[VEHICLE_NO]                = q.procurement_requests.map(&:challans).flatten.reject(&:canceled?).sort_by(&:id).first.try(:vehicle_number)
        record_obj[VENDOR_NAME]               = q.procurement_requests.map(&:challan).compact.map(&:service_provider).map(&:name).join(', ')
        record_obj[VHC_CREATED_DATE]          = get_date(q.procurement_requests.map(&:challans).flatten.reject(&:canceled?).sort_by(&:id).first.try(:created_at))
        record_obj[VHC_CREATED_TIME]          = get_time(q.procurement_requests.map(&:challans).flatten.reject(&:canceled?).sort_by(&:id).first.try(:created_at))
        add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
  end
  end
  end
  end
 end

      if totalable_columns.present? && totalable_columns.size > 0
      totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = @record_array.map{|rr| rr[totalable_column].is_a?(String) ? rr[totalable_column].gsub(',','').to_f :
                                                                                        rr[totalable_column].to_f}.sum.to_f.round(2) if total_record_obj.respond_to?("#{totalable_column}=") }

      totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = number_to_currency(total_record_obj[totalable_column]) if totalable_column.present? }
      add_report_obj_for_selected_col_to_record_array(@record_array, total_record_obj, @sel_record_class, selected_columns)
    end
end

def generate_report # for html view
  @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  #############
  return @record_array
end

def list_of_attributes
  return @list_of_attributes
end

def generate_header
  @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
end

def log_time(str)
  start_time = Time.current
  yield if block_given?
  end_time = Time.current
  if (end_time - start_time > 1.0e-5)
    @my_logger.debug("#{str} : @ " + end_time.to_s + ", Time Taken(" + (end_time - start_time).to_s + ")")
  else
    @my_logger.debug("#{str} : @ " + end_time.to_s)
  end
  @my_logger.debug("GC Stats :" + GC.stat.to_s)
end

end
