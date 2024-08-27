class Integration::Analytics::ChallansController < Integration::IntegrationsController
  before_action :authenticate_api_user
  before_action :only => [:list] {|c| c.api_authorize_filter(:execute_analytics_apis) }

  def list
    #company = params[:challan].presence && (params[:challan]['service-provider-id'].presence || params[:challan][:service_provider_id].presence) && ServiceProvider.find_by_id(params[:challan]['service-provider-id'].presence || params[:challan][:service_provider_id]).presence || current_user.company
    company = current_user.company
    ids= params[:challan].present? && params[:challan][:id].present? && [params[:challan][:id]].flatten || nil
    size = params[:size].presence || AnalyticsJob::DEFAULT
    _batch_id = params[:batch_id]

    if !ids.present?
      batch_id, jobs = AnalyticsJob.mark(company, 'Challan', size, _batch_id)
      ids = jobs.keys
    end

    if ids.present?

      raise APIError.new(message: "Too many Ids requested. Please request for less or equal to 100 Ids", status: APIError::RecordInvalid, code: "API00052") if ids.uniq.size > AnalyticsJob::LIMIT
      challans = Challan.where("shipper_id = ? OR service_provider_id = ?", current_company, current_company)
      challans = challans.where(:id => ids.uniq)
      if challans.present?
        parent_attributes = get_template
        render json: get_json_for_list(challans, parent_attributes, batch_id, jobs)
      else
        render json: {challans: [] }.as_json 
      end
    else 
      render json: {challans: []}.as_json
    end


  end

  def get_template
    parent_attributes = [:id, :shipx_customer_id, :procured_for_type, :consignment_id, :trip_number, :trip_reference]
    parent_attributes += [:number, :is_pickup_trip, :is_line_haul_trip, :is_delivery_trip , :is_feeder_trip, :service_option]
    parent_attributes += [:gps_identifier, :gps_service_provider_name]
    parent_attributes += [:latest_gps_event_location_lat, :latest_gps_event_location_lng, :latest_gps_event_time, :gps_events_count]
    parent_attributes += [:trip_duration, :latest_event_desc, :latest_event_at, :shipper_name, :shipper_code]
    parent_attributes += [:service_provider_code, :service_provider_name]
    parent_attributes += [:fleet_owner, :fleet_owner_contact]
    parent_attributes += [:trip_lane_id, :trip_lane_name]
    parent_attributes += [:manifest_date, :schedule_code, :procurement_type]
    parent_attributes += [:consignor_company_name, :consignor_facility_name, :consignor_address_id] 
    parent_attributes += [:consignor_company_code, :consignor_facility_code, :consignor_city, :consignor_state, :consignor_pin]
    parent_attributes += [:consignee_company_name, :consignee_facility_name, :consignee_address_id] 
    parent_attributes += [:consignee_company_code, :consignee_facility_code, :consignee_city, :consignee_state, :consignee_pin]
    parent_attributes += [:is_round_trip, :odometer_start, :odometer_end]
    parent_attributes += [:vehicle_number, :vehicle_type, :vehicle_capacity_weight, :vehicle_capacity_volume]
    parent_attributes += [:driver1_name, :driver1_mobile_number, :driver2_name, :driver2_mobile_number]
    parent_attributes += [:status, :distance_ran, :distance, :expected_distance_lat_lng, :ton_km, :ton_km_utilization ]
    parent_attributes += [:current_vehicle_location, :created_at]
    parent_attributes += [:vehicle_arrived_at_origin_event_lat, :vehicle_arrived_at_origin_event_lng, :vehicle_arrived_at_origin_event_time] 
    parent_attributes += [:exp_origin_placement_time, :curr_origin_placement_time, :act_origin_placement_time]
    parent_attributes += [:exp_origin_dispatch_time, :curr_origin_dispatch_time, :act_origin_dispatch_time]
    parent_attributes += [:weight_at_origin_dispatch, :billable_weight_at_origin_dispatch, :volume_at_origin_dispatch]
    parent_attributes += [:exp_destination_arrival_time, :curr_destination_arrival_time, :act_destination_arrival_time, :act_destination_unload_time, :act_destination_departure_time]
    parent_attributes += [:delivered_at, :notes, :attached_vehicle_order_id]
    parent_attributes += [:dispatch_date]
    parent_attributes += [:managed_by_branch_id, :managed_by_branch_name, :managed_by_branch_code]
    parent_attributes += [:consignor_address_line1, :consignor_address_line2]
    parent_attributes += [:consignee_address_line1, :consignee_address_line2]
    parent_attributes += [:actual_chargeable_weight_in_kgs, :actual_weight, :actual_weight_measure, :loaded_weight, :lrs_weight]
    parent_attributes += [:invoice_from_facility_code, :invoice_to_facility_code]
    parent_attributes += (1..20).map{|i| "analytics_ref#{i}".to_sym }
    return parent_attributes
  end

  def get_json_for_list(challans, parents_attributes, batch_id , jobs)
    Hash.new.tap do |hash|
      hash[:batch_id] = batch_id if batch_id.present?
      hash[:challans] = challans.map do |challan|
        challan_hash = challan.as_json(only: {}, methods: parents_attributes, root: :challan)
        #Adding each stop information 
        (1..5).each  do |i|  
          n = i - 1
          challan_hash[:challan]["stop_#{i}_company_code"] =  challan.nth_stop_company_code(n)
          challan_hash[:challan]["stop_#{i}_company_name"] = challan.nth_stop_company_name(n)
          challan_hash[:challan]["stop_#{i}_facility_code"] = challan.nth_stop_facility_code(n)
          challan_hash[:challan]["stop_#{i}_facility_name"] = challan.nth_stop_facility_name(n)
          challan_hash[:challan]["stop_#{i}_exp_departure_time"] = challan.nth_stop_exp_departure_time(n)
          challan_hash[:challan]["stop_#{i}_curr_departure_time"] = challan.nth_stop_curr_departure_time(n)
          challan_hash[:challan]["stop_#{i}_act_departure_time"] = challan.nth_stop_exp_departure_time(n)
          challan_hash[:challan]["stop_#{i}_exp_arrival_time"] = challan.nth_stop_exp_arrival_time(n)
          challan_hash[:challan]["stop_#{i}_curr_arrival_time"] = challan.nth_stop_curr_arrival_time(n)
          challan_hash[:challan]["stop_#{i}_act_arrival_time"] = challan.nth_stop_exp_arrival_time(n)
          challan_hash[:challan]["stop_#{i}_weight_at_dispatch"] = challan.nth_stop_weight_at_dispatch(n)
          challan_hash[:challan]["stop_#{i}_billable_weight_at_dispatch"] = challan.nth_stop_billable_weight_at_dispatch(n)
          challan_hash[:challan]["stop_#{i}_volume_at_dispatch"] = challan.nth_stop_volume_at_dispatch(n)
        end
        challan_hash[:challan][:analytics_id] = jobs[challan.id].id if jobs.present?
        replace_hash_keys_array.each do |h|
          challan_hash[:challan][h[1]] = challan_hash[:challan].delete h[0].to_sym
        end
        challan_hash
      end
    end
  end

  def replace_hash_keys_array
    replace_hash_keys_array = []
    replace_hash_keys_array += (1..20).map{|i| ["analytics_ref#{i}", "ref#{i}"]}
    replace_hash_keys_array += [["actual_weight", "weight"], ["actual_weight_measure", "weight_measure"]]
  end

end
