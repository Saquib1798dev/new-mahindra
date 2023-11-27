require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class TripSchedulePerformanceReport
  attr_accessor *TripSchedulePerformanceReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  MANIFEST_NUMBER                 = 'trip_number'
  MANIFEST_DATE                   = 'trip_date'
  SERVICE_PROVIDER                = 'service_provider'
  MANIFEST_LANE                   = 'trip_route'
  ROUTE_TYPE                      = 'route_type'
  TRIP_TYPE                       = 'trip_type'
  ORIGIN_FACILITY                 = 'origin_facility'
  STOP_FACILITY                   = 'stop_facility'
  VEHICLE_TYPE                    = 'vehicle_type'
  VEHICLE_NUMBER                  = 'vehicle_number'
  VEHICLE_WEIGHT_CAPACITY         = 'vehicle_weight_capacity_in_tonnes'
  VEHICLE_VOLUME_CAPACITY         = 'vehicle_volume_capacity_in_cft'
  
  SCHEDULE_ARRIVAL_DATE_AND_TIME  = 'schedule_arrival_date_and_time'
  SCHEDULE_DEPATURE_DATE_AND_TIME = 'schedule_departure_date_and_time'
  ACTUAL_ARRIVAL_DATE_AND_TIME    = 'actual_arrival_date_and_time'
  ACTUAL_DISPATCH_DATE_AND_TIME   = 'actual_dispatch_date_and_time'
  ACTUAL_DEPATURE_DATE_AND_TIME   = 'actual_departure_date_and_time'
  SCHEDULED_DOCK_DATE_AND_TIME    = 'scheduled_dock_date_and_time'
  ACTUAL_DOCK_DATE_AND_TIME       = 'actual_dock_date_and_time'
  UNLOAD_DATE_AND_TIME            = 'unload_date_and_time'
  WEIGHT                                = 'weight_loaded_in_tonnes'
  WEIGHT_UNLOADED                       = 'weight_unloaded'
  WEIGHT_CARRIED_FURTHER                = 'weight_carried_further'
  WEIGHT_UTILIZED_PERCENTAGE            = 'weight_utilized_percentage'
  CHARGABLE_WEIGHT                      = 'chargable_weight_loaded_in_tonnes'
  CHARGABLE_WEIGHT_UNLOADED             = 'chargable_weight_unloaded'
  CHARGABLE_WEIGHT_CARRIED_FURTHER      = 'chargable_weight_carried_further'
  CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE  = 'chargable_weight_utilized_percentage'
  VOLUME                                = 'volume_in_cft'
  VOLUME_UTILIZED_PERCENTAGE            = 'volume_utilized_percentage'

  ARRIVAL_DELAY_REASON           = 'delay_reason_for_arrival'
  DOCK_DELAY_REASON              = 'delay_reason_for_docking'
  DEPARTURE_DELAY_REASON         = 'delay_reason_for_departure'

  SELECTED_ATTRIBUTES           = [MANIFEST_NUMBER, SERVICE_PROVIDER, MANIFEST_LANE, ORIGIN_FACILITY, STOP_FACILITY, VEHICLE_TYPE, VEHICLE_NUMBER, MANIFEST_DATE]

  ALL_ATTRIBUTES                = [MANIFEST_NUMBER, SERVICE_PROVIDER, MANIFEST_LANE, TRIP_TYPE, ROUTE_TYPE, ORIGIN_FACILITY, VEHICLE_TYPE,
                                   VEHICLE_NUMBER, STOP_FACILITY, MANIFEST_DATE, WEIGHT, VOLUME, CHARGABLE_WEIGHT, WEIGHT_UTILIZED_PERCENTAGE,
                                   VOLUME_UTILIZED_PERCENTAGE, CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE, SCHEDULE_ARRIVAL_DATE_AND_TIME,
                                   SCHEDULE_DEPATURE_DATE_AND_TIME, ACTUAL_ARRIVAL_DATE_AND_TIME, ACTUAL_DISPATCH_DATE_AND_TIME,
                                   ACTUAL_DEPATURE_DATE_AND_TIME, UNLOAD_DATE_AND_TIME,WEIGHT_CARRIED_FURTHER,WEIGHT_UNLOADED,
                                   CHARGABLE_WEIGHT_CARRIED_FURTHER, VEHICLE_WEIGHT_CAPACITY, VEHICLE_VOLUME_CAPACITY, 
                                   CHARGABLE_WEIGHT_UNLOADED, SCHEDULED_DOCK_DATE_AND_TIME, ACTUAL_DOCK_DATE_AND_TIME, ARRIVAL_DELAY_REASON,
                                   DOCK_DELAY_REASON, DEPARTURE_DELAY_REASON]

  DATE_ATTRIBUTES               = [MANIFEST_DATE]                                   

  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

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

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report(@user_location)
    @my_logger.info "REPORT Preparation complete"
  end

  def prepare_report(user_location)
    @record_array = []

    conditions = "manifest_date BETWEEN ? AND ? AND service_provider_id = ?"
    values = [@start_date.midnight, @end_date_plus_one.midnight, @current_company_id]

    if @manifest_route.present?
      conditions << " AND lane_id = ?"
      values << @manifest_route
    end

    if @origin_is_user_location == 'yes'
      conditions << " AND origin_facility_id = ?"
      values << user_location.id
    elsif @origin.present?
      conditions << " AND origin_facility_id = ?"
      values << @origin
    end

    if @vehicle_type.present?
      conditions << " AND truck_category_id = ?"
      values << @vehicle_type
    end

    if @vehicle_no.present?
      conditions << "AND vehicle_number = ?"
      values << @vehicle_no
    end

    if @service_provider.present?
      conditions << " and exists (select '1' from responses res, requests req where res.request_id = req.id and res.is_booked = 1 and req.requestable_type = 'Manifest' and res.service_provider_id = ? and manifests.id = req.requestable_id)"
      values << @service_provider
    end
    
    if @stop.present?
      conditions << "AND facility_id = ?"
      values << @stop
    end

    cond_array = [] << conditions 
    cond_array = cond_array + values

    manifest_ids = Manifest.where(*cond_array).select(:id).map(&:id).sort
  
    @my_logger.info "############ Manifest size: #{manifest_ids.size}"

    @record_array = []
    carried_weight = ''
    chargable_carried_weight = ''
    pre_manifest = ''
    sub_manifests_array = []
    manifest_lrs_array = []
    last_facility_dispatch_date = ''
    type_check = ''
    last_facility_id = ''
    iterate_count = 0
    round_trip_check = 0
    entry_hash = Hash.new
    manifest_ids.each_slice(500) do |m_ids|
      planned_stops = PlannedStop.where(manifest_id: m_ids).order('manifest_id ASC, sequence ASC').all
      planned_stops.each do |ps|
        record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
        m = ps.manifest
  
        if pre_manifest != m
          carried_weight = ''
          chargable_carried_weight = ''
          type_check = (m.delivery? || m.pickup?) ? true : false
          planned_stops_array = m.planned_stops
          sub_manifests_array = m.sub_manifests
          manifest_lrs_array = m.manifest_lrs
          last_facility_dispatch_date = nil
          last_facility_id = nil
          iterate_count = 0
          round_trip_check = 0
          if !type_check 
            last_facility_id = planned_stops_array.map(&:facility_id).uniq.last
            last_facility_dispatch = planned_stops_array.select{|ps| ps.facility_id == last_facility_id && ps.dispatch_pending == false }  
            last_facility_entry_date = sub_manifests_array.select{ |sb| sb.entry_facility_id == last_facility_id }.first.try(:created_at)
            last_facility_dispatch_date = last_facility_entry_date if last_facility_entry_date.present?
            last_facility_dispatch_date = m.events.where(event_type: "DISPATCHED",event_location_facility_id: last_facility_id).last.try(:created_at) if last_facility_dispatch.present? && last_facility_dispatch_date.blank?
          end
        end
  
        iterate_count+=1
        if type_check
          if m.planned_stops.map(&:facility_id).uniq.size == 1 && iterate_count == 2
            next
          end
        end
        pre_manifest = m
          record_obj[MANIFEST_NUMBER]   = m.number
          record_obj[MANIFEST_DATE]     = get_date(m.manifest_date)
          if m.challan.present?
            record_obj[SERVICE_PROVIDER]= m.challan.service_provider.try(:name)
          else
            record_obj[SERVICE_PROVIDER]= m.service_provider.try(:name)
          end
          record_obj[MANIFEST_LANE]     = m.lane.try(:name)
          record_obj[ORIGIN_FACILITY]   = m.origin_facility.try(:name)
          record_obj[VEHICLE_NUMBER]    = m.vehicle_number if m.vehicle_number.present?
          record_obj[VEHICLE_TYPE]      = m.truck_category.try(:name)
          record_obj[STOP_FACILITY]     = ps.facility.try(:name)
  
  
        if @should_print_detailed_report
          record_obj[TRIP_TYPE]                          = m.procurement_type.try(:humanize)
          record_obj[ROUTE_TYPE]                         = m.lane_type
          record_obj[VEHICLE_VOLUME_CAPACITY]            = m.volume_capacity
          record_obj[VEHICLE_WEIGHT_CAPACITY]            = m.weight_capacity
          record_obj[SCHEDULE_ARRIVAL_DATE_AND_TIME]     = get_datetime(ps.exp_arrival_time)
          record_obj[ACTUAL_ARRIVAL_DATE_AND_TIME]       = get_datetime(ps.act_arrival_time)
          record_obj[SCHEDULED_DOCK_DATE_AND_TIME]       = get_datetime(ps.exp_dock_time)
          record_obj[ACTUAL_DOCK_DATE_AND_TIME]          = get_datetime(ps.act_dock_time)
          record_obj[SCHEDULE_DEPATURE_DATE_AND_TIME]    = get_datetime(ps.exp_departure_time)
          record_obj[ACTUAL_DEPATURE_DATE_AND_TIME]      = get_datetime(ps.act_departure_time)
          record_obj[ACTUAL_DISPATCH_DATE_AND_TIME]      = get_datetime(m.dispatch_events.detect { |e| e.event_location_facility_id == ps.facility_id}.try(:occurred_at))
          record_obj[UNLOAD_DATE_AND_TIME]               = get_datetime(m.manifest_lrs.detect { |mlr| mlr.unloaded_at_facility_id == ps.facility_id}.try(:unloaded_at))
          record_obj[ARRIVAL_DELAY_REASON]               = ps.arrival_delay_reason_text
          record_obj[DOCK_DELAY_REASON]                  = ps.dock_delay_reason_text
          record_obj[DEPARTURE_DELAY_REASON]             = ps.departure_delay_reason_text
          uloaded_weight = 0.0
          if (selected_columns & [WEIGHT,WEIGHT_CARRIED_FURTHER,WEIGHT_UNLOADED, VOLUME, CHARGABLE_WEIGHT, WEIGHT_UTILIZED_PERCENTAGE, VOLUME_UTILIZED_PERCENTAGE, CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE]).present?
            if type_check
              ps_sm = sub_manifests_array.select{ |sb| sb.entry_facility_id == ps.facility_id }
              ps_unload_sms = sub_manifests_array.select{ |sb| sb.exit_facility_id == ps.facility_id || sb.exit_facility_id == nil }
            else
              if last_facility_dispatch_date.present? && round_trip_check == 0
                ps_sm = sub_manifests_array.select{ |sb| sb.entry_facility_id == ps.facility_id && sb.created_at <= last_facility_dispatch_date }
                if m.closed?
                  unloaded_lrs = manifest_lrs_array.select{ |mlr| mlr.unloaded_at_facility_id == ps.facility_id && mlr.unloaded_at <= last_facility_dispatch_date }
                  uloaded_weight = unloaded_lrs.present? ? unloaded_lrs.map(&:lr).map(&:weight_in_tonnes).sum.to_f.round(2) : 0.0
                else
                  ps_unload_sms = sub_manifests_array.select{ |sb| sb.exit_facility_id == ps.facility_id && sb.created_at <= last_facility_dispatch_date }
                end
              elsif last_facility_dispatch_date.present? && round_trip_check == 1
                ps_sm = sub_manifests_array.select{ |sb| sb.entry_facility_id == ps.facility_id  && sb.created_at >= last_facility_dispatch_date }
                if m.closed?
                  unloaded_lrs = manifest_lrs_array.select{ |mlr| mlr.unloaded_at_facility_id == ps.facility_id && mlr.unloaded_at >= last_facility_dispatch_date }
                  uloaded_weight = unloaded_lrs.present? ? unloaded_lrs.map(&:lr).map(&:weight_in_tonnes).sum.to_f.round(2) : 0.0
                else
                  ps_unload_sms = sub_manifests_array.select{ |sb| sb.exit_facility_id == ps.facility_id && sb.created_at >= last_facility_dispatch_date }
                end
              else
                if round_trip_check == 0
                  ps_sm = sub_manifests_array.select{ |sb| sb.entry_facility_id == ps.facility_id }
                  ps_unload_sms = sub_manifests_array.select{ |sb| sb.exit_facility_id == ps.facility_id }
                end
              end
  
              if last_facility_id == ps.facility_id
                round_trip_check += 1
              end
            end
            uloaded_weight = ps_unload_sms.present? ? ps_unload_sms.map(&:lrs_total_weight).sum.to_f.round(2) : uloaded_weight 
            loaded = ps_sm.present? ? ps_sm.map(&:lrs_total_weight).sum.to_f.round(2) : 0.0
            carried_weight = carried_weight.present? ? (carried_weight-uloaded_weight+loaded) : loaded
            c_uloaded_weight = ps_unload_sms.present? ? ps_unload_sms.map(&:lrs_total_chargable_weight).sum.to_f.round(2) : 0.0 
            c_loaded = ps_sm.present? ? ps_sm.map(&:lrs_total_chargable_weight).sum.to_f.round(2) : 0.0
            chargable_carried_weight = chargable_carried_weight.present? ? (chargable_carried_weight-c_uloaded_weight+c_loaded) : c_loaded
            record_obj[WEIGHT]                                = loaded
            record_obj[WEIGHT_UNLOADED]                       = uloaded_weight
            record_obj[WEIGHT_CARRIED_FURTHER]                = carried_weight.to_f.round(2)
            record_obj[WEIGHT_UTILIZED_PERCENTAGE]            = percentage_for(m.weight_capacity, record_obj[WEIGHT_CARRIED_FURTHER].to_f)
            record_obj[CHARGABLE_WEIGHT]                      = c_loaded
            record_obj[CHARGABLE_WEIGHT_UNLOADED]             = c_uloaded_weight
            record_obj[CHARGABLE_WEIGHT_CARRIED_FURTHER]      = chargable_carried_weight
            record_obj[CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE]  = percentage_for(m.weight_capacity, record_obj[CHARGABLE_WEIGHT_CARRIED_FURTHER].to_f)
            record_obj[VOLUME]                                = ps_sm.present? ? ps_sm.map(&:lrs_total_volume_in_cft).sum.to_f.round(2) : 0.0
            record_obj[VOLUME_UTILIZED_PERCENTAGE]            = percentage_for(m.volume_capacity, record_obj[VOLUME].to_f)
          end
        end
        add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
      end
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

end
