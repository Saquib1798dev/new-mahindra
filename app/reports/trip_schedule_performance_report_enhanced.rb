require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class TripSchedulePerformanceReportEnhanced
  attr_accessor *TripSchedulePerformanceReportEnhancedForm::ATTRIBUTES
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
  FIRST_DISPATCH_DATE             = 'first_dispatch_date'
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
  EFFECTIVE_WEIGHT_UTILIZED_PERCENTAGE            = 'effective_weight_utilized_percentage'
  EFFECTIVE_VOLUME_UTILIZED_PERCENTAGE            = 'effective_volume_utilized_percentage'
  EFFECTIVE_CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE  = 'effective_chargable_weight_utilized_percentage'
  VOLUME                                = 'volume_in_cft'
  VOLUME_CARRIED_FURTHER                = 'volume_carried_further'
  VOLUME_UNLOADED                       = 'volume_unloaded'
  VOLUME_UTILIZED_PERCENTAGE            = 'volume_utilized_percentage'
  GPS_SERVICE_PROVIDER_NAME             = 'GPS_service_provider_name'

  ARRIVAL_DELAY_REASON                  = 'delay_reason_for_arrival'
  DOCK_DELAY_REASON                     = 'delay_reason_for_docking'
  DEPARTURE_DELAY_REASON                = 'delay_reason_for_departure'

  LOADED_BY_MOBILE_PERCENT              = 'lrs_loaded_through_mobile_%'
  UNLOADED_BY_MOBILE_PERCENT            = 'lrs_unloaded_through_mobile_%'
  TOTAL_LRS_LOADED                      = 'total_lrs_loaded'
  TOTAL_LRS_UNLOADED                    = 'total_lrs_unloaded'
  LRS_LOADED_THROUGH_M                  = 'lrs_loaded_through_mobile'
  LRS_UNLOADED_THROUGH_M                = 'lrs_unloaded_through_mobile'
  TRIP_DISTANCE                         = 'trip_distance'
  TRIP_WEIGHT_UTILIZATION               = 'trip_weight_utilization'
  TRIP_CHARGABLE_WEIGHT_UTILIZATION     = 'trip_chargable_weight_utilization'

  CURRENT_ARRIVAL_DATE_TIME             = 'current_expected_arrival_date_and_time'
  CURRENT_DOCK_DATE_TIME                = 'current_expected_dock_date_and_time'
  CURRENT_DEPARTURE_DATE_TIME           = 'current_expected_departure_date_and_time'

  ARRIVAL_DELAY_HOURS                   = 'arrival_delayed_hours'
  DEPARTURE_DELAY_HOURS                 = 'departure_delayed_hours'
  ARRIVAL_DELAY_STATUS                  = 'arrival_delay_status'
  DEPARTURE_DELAY_STATUS                = 'departure_delay_status'
  HALTING_HOURS                         = 'halting_hours'
  SCHEDULE_CODE                         = 'schedule_code'
  STOP_SEQUENCE                         = 'stop_sequence'
  TRANSIT_HOURS                         = 'transit_hours'
  TOTAL_RUNNING_HOURS                   = 'total_running_hours'

  TOTAL_HALTING_HOURS                   = 'total_halting_hours'
  TOTAL_ARRIVAL_DELAY_HOURS             = 'total_arrival_delay_hours'
  TOTAL_DEPARTURE_DELAY_HOURS           = 'total_departure_delayed_hours'
  PERF_EXC_HALT                         = 'performance (excluding halt hours)'
  ALL_DELAY_REASONS                     = 'all_delay_reasons'


  SELECTED_ATTRIBUTES           = [MANIFEST_NUMBER, SERVICE_PROVIDER, MANIFEST_LANE, ORIGIN_FACILITY, STOP_FACILITY, VEHICLE_TYPE,
                                   VEHICLE_NUMBER, MANIFEST_DATE]

  DELAY_COMPUTATION_ATTRIBUTES  = [SCHEDULE_CODE, CURRENT_ARRIVAL_DATE_TIME, CURRENT_DOCK_DATE_TIME, CURRENT_DEPARTURE_DATE_TIME,
                                   ARRIVAL_DELAY_HOURS, DEPARTURE_DELAY_HOURS, ARRIVAL_DELAY_STATUS, DEPARTURE_DELAY_STATUS, HALTING_HOURS,
                                   STOP_SEQUENCE, TRANSIT_HOURS, TOTAL_RUNNING_HOURS]

  TOTALLABLE_ATTRIBUTES         = [TOTAL_HALTING_HOURS, TOTAL_ARRIVAL_DELAY_HOURS, TOTAL_DEPARTURE_DELAY_HOURS, PERF_EXC_HALT]

  ALL_ATTRIBUTES                = [MANIFEST_NUMBER, SERVICE_PROVIDER, MANIFEST_LANE, ORIGIN_FACILITY, VEHICLE_TYPE, VEHICLE_NUMBER,
                                   STOP_FACILITY, MANIFEST_DATE, WEIGHT, VOLUME, CHARGABLE_WEIGHT, EFFECTIVE_WEIGHT_UTILIZED_PERCENTAGE,
                                   EFFECTIVE_VOLUME_UTILIZED_PERCENTAGE, EFFECTIVE_CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE,
                                   SCHEDULE_ARRIVAL_DATE_AND_TIME, SCHEDULE_DEPATURE_DATE_AND_TIME, ACTUAL_ARRIVAL_DATE_AND_TIME,
                                   ACTUAL_DISPATCH_DATE_AND_TIME, FIRST_DISPATCH_DATE, UNLOAD_DATE_AND_TIME, WEIGHT_CARRIED_FURTHER,
                                   WEIGHT_UNLOADED, CHARGABLE_WEIGHT_CARRIED_FURTHER, VOLUME_CARRIED_FURTHER, CHARGABLE_WEIGHT_UNLOADED,
                                   VOLUME_UNLOADED, WEIGHT_UTILIZED_PERCENTAGE, VOLUME_UTILIZED_PERCENTAGE, GPS_SERVICE_PROVIDER_NAME,
                                   CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE, ROUTE_TYPE, TRIP_TYPE, VEHICLE_WEIGHT_CAPACITY,
                                   VEHICLE_VOLUME_CAPACITY, SCHEDULED_DOCK_DATE_AND_TIME, ACTUAL_DOCK_DATE_AND_TIME,
                                   ARRIVAL_DELAY_REASON, DOCK_DELAY_REASON, DEPARTURE_DELAY_REASON, LOADED_BY_MOBILE_PERCENT,
                                   UNLOADED_BY_MOBILE_PERCENT, TOTAL_LRS_LOADED, TOTAL_LRS_UNLOADED, LRS_LOADED_THROUGH_M,
                                   LRS_UNLOADED_THROUGH_M, TRIP_DISTANCE, TRIP_WEIGHT_UTILIZATION, ALL_DELAY_REASONS,
                                   TRIP_CHARGABLE_WEIGHT_UTILIZATION] + DELAY_COMPUTATION_ATTRIBUTES + TOTALLABLE_ATTRIBUTES

  COMPUTABLE_ATTRIBUTES         = [WEIGHT, WEIGHT_CARRIED_FURTHER, WEIGHT_UNLOADED, VOLUME, CHARGABLE_WEIGHT,
                                   EFFECTIVE_WEIGHT_UTILIZED_PERCENTAGE, EFFECTIVE_VOLUME_UTILIZED_PERCENTAGE,
                                   EFFECTIVE_CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE, VOLUME_CARRIED_FURTHER, CHARGABLE_WEIGHT_UNLOADED,
                                   VOLUME_UNLOADED, WEIGHT_UTILIZED_PERCENTAGE, VOLUME_UTILIZED_PERCENTAGE,
                                   CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE, LOADED_BY_MOBILE_PERCENT, UNLOADED_BY_MOBILE_PERCENT,
                                   TRIP_DISTANCE, TRIP_WEIGHT_UTILIZATION,TRIP_CHARGABLE_WEIGHT_UTILIZATION] + DELAY_COMPUTATION_ATTRIBUTES + TOTALLABLE_ATTRIBUTES

  DATE_ATTRIBUTES               = [MANIFEST_DATE]

  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end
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
    query = Manifest
    if @date_type == TripSchedulePerformanceReportEnhancedForm::FIRST_DISPATCH_DATE
      conditions = "manifests.first_dispatch_date BETWEEN ? AND ? AND manifests.service_provider_id = ?"
    else
      conditions = "manifests.manifest_date BETWEEN ? AND ? AND manifests.service_provider_id = ?"
    end
    values = [@start_date.midnight, @end_date_plus_one.midnight, @current_company_id]

    if @pickup_lane_type == 'true' || @line_haul_lane_type == 'true' || @feeder_lane_type == 'true' || @delivery_lane_type == 'true'
      query = query.joins("LEFT JOIN coordinate_pairs AS cp ON cp.id = manifests.lane_id")
      lane_type = []
      lane_type << "cp.is_pickup_lane = 1" if @pickup_lane_type == 'true'
      lane_type << "cp.is_delivery_lane = 1" if @delivery_lane_type == 'true'
      if @line_haul_lane_type == 'true'
        if @feeder_lane_type != 'true'
          lane_type << "(cp.is_line_haul_lane = 1 AND (cp.is_feeder_lane = 0 OR cp.is_feeder_lane is null))"
        else
          lane_type << "cp.is_line_haul_lane = 1"
        end
      end
      lane_type << "cp.is_feeder_lane = 1" if @feeder_lane_type == 'true'
      conditions << " AND (" + lane_type.join(" OR ") + ")"
    end

    if @manifest_route.present?
      conditions << " AND manifests.lane_id = ?"
      values << @manifest_route
    end

    if @origin_is_user_location == 'yes'
      conditions << " AND manifests.origin_facility_id = ?"
      values << user_location.id
    elsif @origin.present?
      conditions << " AND manifests.origin_facility_id = ?"
      values << @origin
    end

    if @vehicle_type.present?
      conditions << " AND manifests.truck_category_id = ?"
      values << @vehicle_type
    end

    if @vehicle_no.present?
      conditions << "AND manifests.vehicle_number = ?"
      values << @vehicle_no
    end

    if @trip_status == 'closed'
      conditions << " AND manifests.status = ?"
      values << "closed"
    elsif @trip_status == 'active'
      conditions << " AND manifests.status = ?"
      values << "active"
    end

    if @service_provider.present?
      conditions << " and exists (select '1' from responses res, requests req where res.request_id = req.id and res.is_booked = 1 and req.requestable_type = 'Manifest' and res.service_provider_id = ? and manifests.id = req.requestable_id)"
      values << @service_provider
    end

    cond_array = [] << conditions
    cond_array = cond_array + values

    @record_array = []

    pre_manifest = ''
    sub_manifests_array = []
    iterate_count = 0

    manifest_ids = query.where(*cond_array).pluck(:id).uniq.sort
    challan_relations = [:service_provider, {consignor_address: :coordinate}, {consignee_address: :coordinate}, 
												 {transport_order_extension: {gps_device: :service_provider}}]
    manifest_relations = [:manifest_lrs, :sub_manifests, :service_provider, :truck_category, :origin_facility]
    manifest_relations << {from_challan: challan_relations}
    manifest_relations << {lane: {lane_services: :provided_service_option}}
    manifest_relations << { procurement_request: {transport_orders: challan_relations} }
    relations_to_preload = [{ manifest: manifest_relations }, :facility]
    manifest_ids.each_slice(500) do |m_ids|
      planned_stops = PlannedStop.preload(relations_to_preload).where(manifest_id: m_ids)
      planned_stops = planned_stops.where(facility_id: @stop.to_i) if @stop.present?
      planned_stops = planned_stops.order('manifest_id ASC, sequence ASC')
      planned_stops_hash = planned_stops.group_by(&:manifest_id)
      planned_stops.each do |ps|

        @my_logger.info "############ Planned Stops size: #{planned_stops.size}"
        @my_logger.info "############ Selected Planned Stops: #{planned_stops.map { |t| t.id}.inspect}"

        record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

        m = ps.manifest unless defined?(m) && pre_manifest == m
        if pre_manifest != m
          iterate_count = 0
          sub_manifests_array = m.sub_manifests
          pre_manifest = m
        end

        iterate_count+=1
        ps_array = planned_stops_hash[m.id].sort_by(&:sequence)
        next if (m.delivery? || m.pickup?) && iterate_count > 1 && ps_array.map(&:facility_id).uniq.size == 1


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
          record_obj[GPS_SERVICE_PROVIDER_NAME]       = m.gps_service_provider_name if selected_columns & [GPS_SERVICE_PROVIDER_NAME]
          record_obj[TRIP_TYPE]                       = m.procurement_type.try(:humanize)
          record_obj[SCHEDULE_CODE]                   = m.schedule_code
          record_obj[ROUTE_TYPE]                      = m.lane_type
          record_obj[VEHICLE_VOLUME_CAPACITY]         = m.volume_capacity
          record_obj[VEHICLE_WEIGHT_CAPACITY]         = m.weight_capacity

          record_obj[SCHEDULE_ARRIVAL_DATE_AND_TIME]  = get_datetime(ps.exp_arrival_time)
          record_obj[ACTUAL_ARRIVAL_DATE_AND_TIME]    = get_datetime(ps.act_arrival_time)
          record_obj[SCHEDULED_DOCK_DATE_AND_TIME]    = get_datetime(ps.exp_dock_time)
          record_obj[ACTUAL_DOCK_DATE_AND_TIME]       = get_datetime(ps.act_dock_time)
          record_obj[SCHEDULE_DEPATURE_DATE_AND_TIME] = get_datetime(ps.exp_departure_time)
          record_obj[ACTUAL_DISPATCH_DATE_AND_TIME]   = get_datetime(ps.act_departure_time)
          record_obj[FIRST_DISPATCH_DATE]             = get_datetime(m.first_dispatch_date)
          record_obj[UNLOAD_DATE_AND_TIME]            = get_datetime(m.manifest_lrs.detect { |mlr| mlr.unloaded_at_facility_id == ps.facility_id}.try(:unloaded_at))
          record_obj[ARRIVAL_DELAY_REASON]            = ps.arrival_delay_reason_text
          record_obj[DOCK_DELAY_REASON]               = ps.dock_delay_reason_text
          record_obj[DEPARTURE_DELAY_REASON]          = ps.departure_delay_reason_text

          record_obj[CURRENT_ARRIVAL_DATE_TIME]       = get_datetime(ps.curr_arrival_time)
          record_obj[CURRENT_DOCK_DATE_TIME]          = get_datetime(ps.curr_dock_time)
          record_obj[CURRENT_DEPARTURE_DATE_TIME]     = get_datetime(ps.curr_departure_time)

          record_obj[ALL_DELAY_REASONS]               = ps_array.map{|_p| [_p.arrival_delay_reason_text, _p.departure_delay_reason_text, _p.dock_delay_reason_text].
                                                                     compact.join(", ")}.compact.uniq.flatten.join(", ")

          if (selected_columns & COMPUTABLE_ATTRIBUTES)

            entry_sub_manifests  = sub_manifests_array.select{|sm| sm.entry_planned_stop_id == ps.try(:id)}.flatten
            exit_sub_manifests   = sub_manifests_array.select{|sm| sm.exit_planned_stop_id == ps.try(:id)}.flatten

            if (selected_columns & [LOADED_BY_MOBILE_PERCENT, UNLOADED_BY_MOBILE_PERCENT, TOTAL_LRS_LOADED, TOTAL_LRS_UNLOADED,
                                    LRS_LOADED_THROUGH_M, LRS_UNLOADED_THROUGH_M]).present?
              entry_lrs = m.manifest_lrs.select{ |mlr| entry_sub_manifests.map(&:id).include?(mlr.sub_manifest_id) }
              exit_lrs  = m.manifest_lrs.select{ |mlr| exit_sub_manifests.map(&:id).include?(mlr.sub_manifest_id) && mlr.status == ManifestLr::STATUS_UNLOADED }

              total_loaded_lrs   = entry_lrs.size
              total_unloaded_lrs = exit_lrs.size

              loaded_through_m_count   = entry_lrs.select(&:loaded_by_mobile).size
              unloaded_through_m_count = exit_lrs.select(&:unloaded_by_mobile).size

              record_obj[TOTAL_LRS_LOADED]           = total_loaded_lrs
              record_obj[TOTAL_LRS_UNLOADED]         = total_unloaded_lrs
              record_obj[LRS_LOADED_THROUGH_M]       = loaded_through_m_count
              record_obj[LRS_UNLOADED_THROUGH_M]     = unloaded_through_m_count
              record_obj[LOADED_BY_MOBILE_PERCENT]   = percentage_for(total_loaded_lrs.to_f, loaded_through_m_count.to_f)
              record_obj[UNLOADED_BY_MOBILE_PERCENT] = percentage_for(total_unloaded_lrs.to_f, unloaded_through_m_count.to_f)
            end

            loaded_wt      = entry_sub_manifests.map{|sm| sm.loaded_wt.to_f }.compact.sum
            unloaded_wt    = exit_sub_manifests.map{|sm| sm.unloaded_wt.to_f }.compact.sum
            loaded_vol     = entry_sub_manifests.map{|sm| sm.loaded_vol.to_f }.compact.sum
            unloaded_vol   = exit_sub_manifests.map{|sm| sm.unloaded_vol.to_f }.compact.sum
            loaded_ch_wt   = entry_sub_manifests.map{|sm| sm.loaded_ch_wt.to_f }.compact.sum
            unloaded_ch_wt = exit_sub_manifests.map{|sm| sm.unloaded_ch_wt.to_f }.compact.sum

            record_obj[WEIGHT]                                = TranstechHelper.convert_weight('kgs', loaded_wt.to_f, 'Tonnes').round(2)
            record_obj[WEIGHT_CARRIED_FURTHER]                = TranstechHelper.convert_weight('kgs', ps.d_weight.to_f, 'Tonnes').round(2)
            record_obj[WEIGHT_UNLOADED]                       = TranstechHelper.convert_weight('kgs', unloaded_wt.to_f, 'Tonnes').round(2)
            record_obj[WEIGHT_UTILIZED_PERCENTAGE]            = percentage_for(m.weight_capacity, TranstechHelper.convert_weight('kgs', ps.d_weight.to_f,'Tonnes'))
            if iterate_count == 1
		          manifest_dist = m.distance.to_f.round(2)
	            sec_dist = case
												 #challan distance same as requestable dist if requestable dist > 0
												 when m.challan.is_a?(Challan) && manifest_dist <= 0 then m.challan.arc&.distance&.to_f.round(2) 
												 when m.challan.is_a?(Lr) then m.challan.distance.to_f.round(2)
												 else 0.0
												 end
							record_obj[TRIP_DISTANCE]                     = [manifest_dist, sec_dist].max
              record_obj[TRIP_WEIGHT_UTILIZATION]           = percentage_for(m.weight_capacity, m.sub_manifests.map(&:weight_utilized).compact.sum)
              record_obj[TRIP_CHARGABLE_WEIGHT_UTILIZATION] = percentage_for(m.weight_capacity, m.sub_manifests.map(&:chargable_weight_utilized).compact.sum)
            end
            record_obj[EFFECTIVE_WEIGHT_UTILIZED_PERCENTAGE]  = percentage_for(m.weight_capacity, ps.weight_utilized)

            record_obj[VOLUME]                                = loaded_vol.to_f.round(2)
            record_obj[VOLUME_CARRIED_FURTHER]                = ps.d_volume.to_f.round(2)
            record_obj[VOLUME_UNLOADED]                       = unloaded_vol.to_f.round(2)
            record_obj[VOLUME_UTILIZED_PERCENTAGE]            = percentage_for(m.volume_capacity.to_f, ps.d_volume.to_f)
            record_obj[EFFECTIVE_VOLUME_UTILIZED_PERCENTAGE]  = percentage_for(m.volume_capacity, ps.volume_utilized)

            record_obj[CHARGABLE_WEIGHT]                      = TranstechHelper.convert_weight('kgs', loaded_ch_wt.to_f, 'Tonnes').round(2)
            record_obj[CHARGABLE_WEIGHT_CARRIED_FURTHER]      = TranstechHelper.convert_weight('kgs', ps.d_chargeable_weight.to_f, 'Tonnes').round(2)
            record_obj[CHARGABLE_WEIGHT_UNLOADED]             = TranstechHelper.convert_weight('kgs', unloaded_ch_wt.to_f, 'Tonnes').round(2)
            record_obj[CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE]  = percentage_for(m.weight_capacity.to_f, TranstechHelper.convert_weight('kgs', ps.d_chargeable_weight.to_f,'Tonnes'))
            record_obj[EFFECTIVE_CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE]  = percentage_for(m.weight_capacity, ps.chargable_weight_utilized)

            if (selected_columns & DELAY_COMPUTATION_ATTRIBUTES)
              lane_service  = m.lane.lane_services.detect{|ls| ls.provided_service_option&.service_option_id == m.service_option_id }
              transit_days, transit_hours = lane_service.transit_time_for(nil, m) if lane_service.present?
              transit_hours = transit_days.to_i * 24 + transit_hours.to_i

              arr_delay_hours     = calc_hour_diff(ps.curr_arrival_time, ps.act_arrival_time)
              dept_delay_hours    = calc_hour_diff(ps.curr_departure_time, ps.act_departure_time)
              arrival_status      = get_delay_status(ps.act_arrival_time, ps.curr_arrival_time)
              departure_status    = get_delay_status(ps.act_departure_time, ps.curr_departure_time)
              halting_hours       = calc_hour_diff(ps.act_arrival_time, ps.act_departure_time)
              total_running_hours = calc_hour_diff(ps_array[0].act_departure_time, ps_array[-1].act_arrival_time.presence || ps_array[-1].act_departure_time.presence)


              record_obj[TRANSIT_HOURS]            = transit_hours
              record_obj[ARRIVAL_DELAY_HOURS]      = arr_delay_hours
              record_obj[DEPARTURE_DELAY_HOURS]    = dept_delay_hours
              record_obj[ARRIVAL_DELAY_STATUS]     = arrival_status
              record_obj[DEPARTURE_DELAY_STATUS]   = departure_status
              record_obj[HALTING_HOURS]            = halting_hours
              record_obj[STOP_SEQUENCE]            = ps_array.find_index(ps).to_i
              record_obj[TOTAL_RUNNING_HOURS]      = total_running_hours
            end

            if (selected_columns & TOTALLABLE_ATTRIBUTES)
              total_halting_hours    = 0
              total_arr_delay_hours  = 0
              total_dept_delay_hours = 0
              ps_array.each do |_stop|
                total_arr_delay_hours  += calc_hour_diff(_stop.curr_arrival_time, _stop.act_arrival_time).to_f
                total_dept_delay_hours += calc_hour_diff(_stop.curr_departure_time, _stop.act_departure_time).to_f
                total_halting_hours    += calc_hour_diff(_stop.act_arrival_time, _stop.act_departure_time).to_f
              end
              record_obj[TOTAL_ARRIVAL_DELAY_HOURS]      = total_arr_delay_hours
              record_obj[TOTAL_DEPARTURE_DELAY_HOURS]    = total_dept_delay_hours
              record_obj[TOTAL_HALTING_HOURS]            = total_halting_hours
              record_obj[PERF_EXC_HALT]                  = total_running_hours.to_f - total_halting_hours.to_f
            end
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

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end

 #To generate header row for excel
  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end

  def calc_hour_diff(date1, date2)
    return nil if date1.blank? || date2.blank?
    ((date2.to_time - date1.to_time)/1.hours).round(3)
  end

  def get_delay_status(arg1, arg2)
    return nil if arg1.blank? || arg2.blank?
    arg1.to_time < arg2.to_time ? "Early" : (arg1.to_time > arg2.to_time ? "Delayed" : "On-Time")
  end

end
