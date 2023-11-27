class ChallanDwh
  def self.list(jobs, chunk_size=200)
    output = []
    jobs.keys.each_slice(chunk_size) do |ids|
      challans = Challan.preload(:service_provider, :consignor_address, :consignee_address, :consignor_company,
                                 :consignee_company, :shipper, :truck_category, :events).where(id: ids).all
      if challans.present?
        challans.each do |challan|
          challan_hash = challan.as_json(only: {}, methods: get_template, root: false)
          challan_hash[:analytics_id] = jobs[challan.id].id if jobs.present? && jobs[challan.id].present?
          (1..5).each  do |i|
            n = i - 1
            challan_hash["stop_#{i}_company_code"] =  challan.nth_stop_company_code(n)
            challan_hash["stop_#{i}_company_name"] = challan.nth_stop_company_name(n)
            challan_hash["stop_#{i}_facility_code"] = challan.nth_stop_facility_code(n)
            challan_hash["stop_#{i}_facility_name"] = challan.nth_stop_facility_name(n)
            challan_hash["stop_#{i}_exp_departure_time"] = challan.nth_stop_exp_departure_time(n)
            challan_hash["stop_#{i}_curr_departure_time"] = challan.nth_stop_curr_departure_time(n)
            challan_hash["stop_#{i}_act_departure_time"] = challan.nth_stop_act_departure_time(n)
            challan_hash["stop_#{i}_exp_arrival_time"] = challan.nth_stop_exp_arrival_time(n)
            challan_hash["stop_#{i}_curr_arrival_time"] = challan.nth_stop_curr_arrival_time(n)
            challan_hash["stop_#{i}_act_arrival_time"] = challan.nth_stop_act_arrival_time(n)
            challan_hash["stop_#{i}_weight_at_dispatch"] = challan.nth_stop_weight_at_dispatch(n)
            challan_hash["stop_#{i}_billable_weight_at_dispatch"] = challan.nth_stop_billable_weight_at_dispatch(n)
            challan_hash["stop_#{i}_volume_at_dispatch"] = challan.nth_stop_volume_at_dispatch(n)
            challan_hash["stop_#{i}_act_gate_in_time"]  = challan.nth_stop_act_gate_in_time(n)
            challan_hash["stop_#{i}_act_dock_time"]     = challan.nth_stop_act_dock_in_time(n)
            challan_hash["stop_#{i}_act_dock_out_time"] = challan.nth_stop_act_dock_out_time(n)
            challan_hash["stop_#{i}_act_gate_out_time"] = challan.nth_stop_act_gate_out_time(n)
          end
          replace_hash_keys_array.each do |h|
            challan_hash[h[1]] = challan_hash.delete h[0].to_sym
          end
          output << challan_hash
        end
      end
    end
    output
  end

  def self.get_template
    parent_attributes = [:id, :shipx_customer_id, :procured_for_type, :consignment_id, :trip_number, :trip_reference]
    parent_attributes += [:primary_requestable_id, :primary_requestable_type]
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
    parent_attributes += [:weight_at_origin_dispatch, :billable_weight_at_origin_dispatch, :volume_at_origin_dispatch, :loaded_weight, :lrs_weight]
    parent_attributes += [:exp_destination_arrival_time, :curr_destination_arrival_time, :act_destination_arrival_time, :act_destination_unload_time, :act_destination_departure_time, :curr_destination_departure_time, :exp_destination_departure_time]
    parent_attributes += [:delivered_at, :notes, :attached_vehicle_order_id]
    parent_attributes += [:dispatch_date]
    parent_attributes += [:managed_by_branch_id, :managed_by_branch_name, :managed_by_branch_code]
    parent_attributes += [:consignor_address_line1, :consignor_address_line2]
    parent_attributes += [:consignee_address_line1, :consignee_address_line2]
    parent_attributes += [:actual_chargeable_weight_in_kgs, :actual_weight, :actual_weight_measure]
    parent_attributes += [:invoice_from_facility_code, :invoice_to_facility_code]
    parent_attributes += [:act_origin_gate_in_time, :act_origin_dock_in_time, :act_origin_dock_out_time, :act_origin_gate_out_time]
    parent_attributes += [:act_destination_gate_in_time, :act_destination_dock_in_time, :act_destination_dock_out_time, :act_destination_gate_out_time]
    parent_attributes += (1..20).map{|i| "analytics_ref#{i}".to_sym }
    return parent_attributes
  end

  def self.replace_hash_keys_array
    replace_hash_keys_array = []
    replace_hash_keys_array += (1..20).map{|i| ["analytics_ref#{i}", "ref#{i}"]}
    replace_hash_keys_array += [["actual_weight", "weight"], ["actual_weight_measure", "weight_measure"]]
    replace_hash_keys_array += [["primary_requestable_id","requestable_id"],["primary_requestable_type","requestable_type"]]
  end




end
