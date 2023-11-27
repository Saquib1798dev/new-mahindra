require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class IndentStatusReport
attr_accessor *IndentStatusReportForm::ATTRIBUTES + ['report_delivery']
attr_reader   :criteria, :lists, :record_array, :ordered_keys, :selected_columns

SHIPPER                        = 'shipper'
PAST_REQUESTED                 = 'past_requested'
PAST_CANCELED                  = 'past_canceled'
PAST_PLACED                    = 'past_placed'
PAST_PENDING_TO_PLACE          = 'past_pending_to_place'
PAST_DISPATCHED                = 'past_dispatched'
YESTERDAY_REQUESTED            = 'yesterday_requested'
YESTERDAY_CANCELED             = 'yesterday_canceled'
YESTERDAY_PLACED               = 'yesterday_placed'
YESTERDAY_PENDING_TO_PLACE     = 'yesterday_pending_to_place'
YESTERDAY_DISPATCHED           = 'yesterday_dispatched'
TODAY_REQUESTED                = 'today_requested'
TODAY_CANCELED                 = 'today_canceled'
TODAY_PLACED                   = 'today_placed'
TODAY_PENDING_TO_PLACE         = 'today_pending_to_place'
TODAY_DISPATCHED               = 'today_dispatched'
TOMMORROW_REQUESTED            = 'tommorrow_requested'
TOMMORROW_CANCELED             = 'tommorrow_canceled'
TOMMORROW_PLACED               = 'tommorrow_placed'
TOMMORROW_PENDING_TO_PLACE     = 'tommorrow_pending_to_place'
TOMMORROW_DISPATCHED           = 'tommorrow_dispatched'
FUTURE_REQUESTED               = 'future_requested'
FUTURE_CANCELED                = 'future_canceled'
FUTURE_PLACED                  = 'future_placed'
FUTURE_PENDING_TO_PLACE        = 'future_pending_to_place'
FUTURE_DISPATCHED              = 'future_dispatched'
TOTAL_REQUESTED                = 'total_requested'
TOTAL_CANCELED                 = 'total_canceled'
TOTAL_PLACED                   = 'total_placed'
TOTAL_PENDING_TO_PLACE         = 'total_pending_to_place'
TOTAL_DISPATCHED               = 'total_dispatched'

SELECTED_ATTRIBUTES =[SHIPPER, PAST_REQUESTED, PAST_CANCELED,PAST_PLACED,PAST_PENDING_TO_PLACE, PAST_DISPATCHED, YESTERDAY_REQUESTED, YESTERDAY_CANCELED,YESTERDAY_PLACED ,YESTERDAY_PENDING_TO_PLACE,YESTERDAY_DISPATCHED ,
                     TODAY_REQUESTED,TODAY_CANCELED,TODAY_PLACED , TODAY_PENDING_TO_PLACE,TODAY_DISPATCHED ,      
                     TOMMORROW_REQUESTED,TOMMORROW_CANCELED,TOMMORROW_PLACED, TOMMORROW_PENDING_TO_PLACE ,      
                     TOMMORROW_DISPATCHED,FUTURE_REQUESTED,FUTURE_CANCELED,FUTURE_PLACED, FUTURE_PENDING_TO_PLACE,           
                     FUTURE_DISPATCHED,TOTAL_REQUESTED , TOTAL_CANCELED,          
                     TOTAL_PLACED, TOTAL_PENDING_TO_PLACE,TOTAL_DISPATCHED]

ALL_ATTRIBUTES      =[SHIPPER, PAST_REQUESTED, PAST_CANCELED,PAST_PLACED,PAST_PENDING_TO_PLACE, PAST_DISPATCHED, YESTERDAY_REQUESTED, YESTERDAY_CANCELED,YESTERDAY_PLACED ,YESTERDAY_PENDING_TO_PLACE,YESTERDAY_DISPATCHED ,
                     TODAY_REQUESTED,TODAY_CANCELED,TODAY_PLACED , TODAY_PENDING_TO_PLACE,TODAY_DISPATCHED ,      
                     TOMMORROW_REQUESTED,TOMMORROW_CANCELED,TOMMORROW_PLACED, TOMMORROW_PENDING_TO_PLACE ,      
                     TOMMORROW_DISPATCHED,FUTURE_REQUESTED,FUTURE_CANCELED,FUTURE_PLACED, FUTURE_PENDING_TO_PLACE,           
                     FUTURE_DISPATCHED,TOTAL_REQUESTED , TOTAL_CANCELED,          
                     TOTAL_PLACED, TOTAL_PENDING_TO_PLACE,TOTAL_DISPATCHED]


def initialize(attributes, user)
  @my_logger  = Rails.logger
  @my_logger.info "============================================"
  @my_logger.info "########## attributes: #{attributes.sort.inspect}"
  @my_logger.info "initializing"
  attributes.each do |k, v|
    send "#{k}=", v
  end
  @selected_columns = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES
  @ordered_keys = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES
  ############
  @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
  @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
  ############
  @current_user = user
  @company = user.employed_by
  @date = Date.current
  @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)

  @my_logger.info "########## start_date: #{@start_date.inspect}"
  @my_logger.info "########## end_date: #{@end_date.inspect}"
  @my_logger.info "initializtion done, prepare report now"
  prepare_report    
end

def prepare_report
  @record_array = []    
  conditions = " system_request_type = ? and ready_for_pickup_at BETWEEN ? AND ?"
  values = ["VEHICLE",@start_date.beginning_of_day,@end_date.end_of_day]

  if @shipper_id.present?
    shipper_ids = @shipper_id
  else
    if @current_user.has_privilege?(:search_consignment_across_facilities) 
      shipper_ids = @company.primary_customers.where(state: [Company::CREATED_STATE,Company::ACTIVE_STATE]).pluck('companies.id')
       # shipper_ids = @company.primary_customer_name_list.map(&:last)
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
  query = Quote.where(requestable_id: nil).where(*cond_array).where(requester_id: shipper_ids).joins(:quote_service_provider_responses)
  if @company.is_a?(Shipper)
   query =  query.where("origin_facility_id in (?) or destination_facility_id in (?)", facility_ids, facility_ids)
  else
   query = query.where('responses.service_provider_id = ? AND responses.serving_facility_id IN (?)', @current_user.company, facility_ids)
  end
  @indent_count = query.group(:request_id)

  if @indent_count.present?
  @indent_count = @indent_count.group_by{|q| q.ready_for_pickup_at.to_date}
  end
  lists.each do |f, ps|
    record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      counts = ps
      if counts.compact.sum != 0
          record_obj[SHIPPER]                           = f[0]
          record_obj[PAST_REQUESTED]                    = counts[0]
          record_obj[PAST_CANCELED]                     = counts[1]
          record_obj[PAST_PLACED]                       = counts[2]
          record_obj[PAST_PENDING_TO_PLACE]             = counts[3]
          record_obj[PAST_DISPATCHED]                   = counts[4]
          record_obj[YESTERDAY_REQUESTED]               = counts[5]
          record_obj[YESTERDAY_CANCELED]                = counts[6]
          record_obj[YESTERDAY_PLACED]                  = counts[7]
          record_obj[YESTERDAY_PENDING_TO_PLACE]        = counts[8]
          record_obj[YESTERDAY_DISPATCHED]              = counts[9]
          record_obj[TODAY_REQUESTED]                   = counts[10]
          record_obj[TODAY_CANCELED]                    = counts[11]
          record_obj[TODAY_PLACED]                      = counts[12]
          record_obj[TODAY_PENDING_TO_PLACE]            = counts[13]
          record_obj[TODAY_DISPATCHED]                  = counts[14]
          record_obj[TOMMORROW_REQUESTED]               = counts[15]
          record_obj[TOMMORROW_CANCELED]                = counts[16]
          record_obj[TOMMORROW_PLACED]                  = counts[17]
          record_obj[TOMMORROW_PENDING_TO_PLACE]        = counts[18]
          record_obj[TOMMORROW_DISPATCHED]              = counts[19]
          record_obj[FUTURE_REQUESTED]                  = counts[20]
          record_obj[FUTURE_CANCELED]                   = counts[21]
          record_obj[FUTURE_PLACED]                     = counts[22]
          record_obj[FUTURE_PENDING_TO_PLACE]           = counts[23]
          record_obj[FUTURE_DISPATCHED]                 = counts[24]
          record_obj[TOTAL_REQUESTED]                   = counts[25]
          record_obj[TOTAL_CANCELED]                    = counts[26]
          record_obj[TOTAL_PLACED]                      = counts[27]
          record_obj[TOTAL_PENDING_TO_PLACE]            = counts[28]
          record_obj[TOTAL_DISPATCHED]                  = counts[29]
        add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
      end
    end
end

def lists
  if @lists.blank?
     if @company.is_a?(Shipper)
        Hash[[[[@company.code.present? ? "#{@company.name}(#{@company.code})" : @company.name , @company.id], count_list(@company.id)]]]
     elsif @current_user.has_privilege?(:search_consignment_across_facilities) 
        Hash[@company.primary_customer_name_list.map {|f| [f, count_list(f[1])]} ]
     else
        Hash[Company.where(id: @current_user.subscribed_customer_ids).map { |c| [c.code.present? ? "#{c.name}(#{c.code})" : c.name , c.id]}.sort_by(&:first).map {|f| [f, count_list(f[1])]} ]
     end
  end
end

def count_list(company)
  company = company
  counts,indent_total,indent_canceled_total,indent_placement_total,indent_pending_to_place_total ,indent_status_total= [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0], 0, 0, 0 ,0 ,0
  summary = @summary == 'true' ? true : false
    if @indent_count.present?
    @indent_count.each do |data, count|
    count = count.select{|q|  q.requester_id == company}
      if data < Date.yesterday
        counts[0] += count.sum{|q| q.number_of_trucks_required.to_i }
        counts[1] += count.sum{|q| q.is_canceled? ? q.number_of_trucks_required.to_i : 0 } 
        counts[2] += count.sum{|q| q.indent_placement.size.to_i  }  
        counts[3] += count.sum{|q| q.number_of_trucks_required.to_i - ( q.indent_placement.size.to_i + (q.is_canceled? ? q.number_of_trucks_required.to_i : 0) ) } 
        counts[4] += count.sum{|q| q.pending_vehicle_arrival.size.to_i}
        counts[5] += count.sum{|q| q.indent_status.size.to_i }  
      elsif data == Date.yesterday
        counts[6] += count.sum{|q| q.number_of_trucks_required.to_i }
        counts[7] += count.sum{|q| q.is_canceled? ? q.number_of_trucks_required.to_i : 0}
        counts[8] += count.sum{|q| q.indent_placement.size.to_i}
        counts[9] += count.sum{|q| q.number_of_trucks_required.to_i - ( q.indent_placement.size.to_i + (q.is_canceled? ? q.number_of_trucks_required.to_i : 0) )}
        counts[10] += count.sum{|q| q.pending_vehicle_arrival.size.to_i}
        counts[11] += count.sum{|q| q.indent_status.size.to_i}
      elsif data == Date.current
        counts[12] += count.sum{|q| q.number_of_trucks_required.to_i }
        counts[13] += count.sum{|q| q.is_canceled? ? q.number_of_trucks_required.to_i : 0}
        counts[14] += count.sum{|q| q.indent_placement.size.to_i} 
        counts[15] += count.sum{|q| q.number_of_trucks_required.to_i - ( q.indent_placement.size.to_i + (q.is_canceled? ? q.number_of_trucks_required.to_i : 0) )} 
        counts[16] += count.sum{|q| q.pending_vehicle_arrival.size.to_i}
        counts[17] += count.sum{|q| q.indent_status.size.to_i} 
      elsif data == Date.tomorrow
        counts[18]  += count.sum{|q| q.number_of_trucks_required.to_i }
        counts[19] += count.sum{|q| q.is_canceled? ? q.number_of_trucks_required.to_i : 0} 
        counts[20] += count.sum{|q| q.indent_placement.size.to_i }
        counts[21] += count.sum{|q| q.number_of_trucks_required.to_i - ( q.indent_placement.size.to_i + (q.is_canceled? ? q.number_of_trucks_required.to_i : 0) ) }
        counts[22] += count.sum{|q| q.pending_vehicle_arrival.size.to_i}
        counts[23] += count.sum{|q| q.indent_status.size.to_i }
      elsif data > Date.tomorrow
        counts[24] += count.sum{|q| q.number_of_trucks_required.to_i }
        counts[25] += count.sum{|q| q.is_canceled? ? q.number_of_trucks_required.to_i : 0} 
        counts[26] += count.sum{|q| q.indent_placement.size.to_i } 
        counts[27] += count.sum{|q| q.number_of_trucks_required.to_i - ( q.indent_placement.size.to_i + (q.is_canceled? ? q.number_of_trucks_required.to_i : 0) ) }
        counts[28] += count.sum{|q| q.pending_vehicle_arrival.size.to_i}
        counts[29] += count.sum{|q| q.indent_status.size.to_i }

      end
    end
  counts[30] = counts[0]+counts[6]+counts[12]+counts[18]+counts[24]
  counts[31] = counts[1]+counts[7]+counts[13]+counts[19]+counts[25]
  counts[32] = counts[2]+counts[8]+counts[14]+counts[20]+counts[26]
  counts[33] = counts[3]+counts[9]+counts[15]+counts[21]+counts[27]
  counts[34] = counts[4]+counts[10]+counts[16]+counts[22]+counts[28]
  counts[35] = counts[5]+counts[11]+counts[17]+counts[23]+counts[29]
end
  return counts
end

def generate_report # for html view
  @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  return @record_array
end

def generate_header
  @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
end

end
