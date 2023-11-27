class Integration::Analytics::ConsignmentsController < Integration::IntegrationsController
  before_filter :authenticate_api_user
  before_filter :only => [:list] {|c| c.api_authorize_filter(:execute_analytics_apis) }

  def list
    ids= params[:lr].present? && params[:lr][:id].present? && [params[:lr][:id]].flatten || nil 
    size = params[:size].presence || AnalyticsJob::DEFAULT
    _batch_id = params[:batch_id]

    if !ids.present?
      batch_id, jobs = AnalyticsJob.mark(current_company, 'Lr', size, _batch_id)
      ids = jobs.keys
    end

    # Above code has broken previous functionality where records can be pulled based on ids. Need to write new mark that can do based on ids and returns batch_id and jobs. Nobody using that, so skipping for now.  

    if ids.present? 
      raise APIError.new(message: "Too many Ids requested. Please request for less or equal to " + AnalyticsJob::LIMIT.to_s, status: APIError::RecordInvalid, code: "API00052") if ids.uniq.size > AnalyticsJob::LIMIT
      lrs = Lr.where(id: ids.uniq).
               where("service_provider_id = ? OR shipper_id = ?", current_company_id, current_company_id)
      if lrs.present?
        parent_attributes = get_template
        render json: get_json_for_list(lrs, parent_attributes,  batch_id, jobs) 
      else 
       render json: {lrs: [] }.as_json
      end
    else 
      render json: {lrs: [] }.as_json 
    end
  end

  def get_json_for_list(lrs, parent_attributes, batch_id, jobs)
    Hash.new.tap do |hash|
      hash[:batch_id] = batch_id if batch_id.present?
      hash[:lrs] = lrs.map do |lr|
        lr_hash = lr.as_json(only: {}, methods: parent_attributes, root: :lr)
        #lr_hash[:lr][:shipx_customer_id] = lr.shipx_customer.id
        #lr_hash[:lr][:shipx_customer_name] = lr.shipx_customer.name
        lr_hash[:lr][:analytics_id] = jobs[lr.id].id if jobs.present? && jobs[lr.id].present?
        lr_hash[:lr][:confirmed] = lr.confirmed?
        replace_hash_keys_array.each do |h| 
          lr_hash[:lr][h[1]] = lr_hash[:lr].delete h[0].to_sym
        end
        lr_hash
      end
    end
  end

  def replace_hash_keys_array
    replace_hash_keys_array = [ ["ops_lr_current_location_facility_id", "current_location_facility_id"] ]
    replace_hash_keys_array  += [ ["ops_lr_current_location_facility_name", "current_location_facility_name"]]
    replace_hash_keys_array  += [ ["ops_lr_current_location_facility_code", "current_location_facility_code"]]
    replace_hash_keys_array  += [ ["ops_lr_previous_location_facility_id", "previous_location_facility_id"]]
    replace_hash_keys_array  += [ ["ops_lr_previous_location_facility_name", "previous_location_facility_name"]]
    replace_hash_keys_array  += [ ["ops_lr_previous_location_facility_code", "previous_location_facility_code"]]
    replace_hash_keys_array  += [ ["ops_lr_serving_facility_at_origin_id", "serving_facility_at_origin_id"]]
    replace_hash_keys_array  += [ ["ops_lr_serving_facility_at_origin_name", "serving_facility_at_origin_name"]]
    replace_hash_keys_array  += [ ["ops_lr_serving_facility_at_origin_code", "serving_facility_at_origin_code"]]
    replace_hash_keys_array  += [ ["ops_lr_serving_facility_at_destination_id", "serving_facility_at_destination_id"]]
    replace_hash_keys_array  += [ ["ops_lr_serving_facility_at_destination_name", "serving_facility_at_destination_name"]]
    replace_hash_keys_array  += [ ["ops_lr_serving_facility_at_destination_code", "serving_facility_at_destination_code"]]
    replace_hash_keys_array  += [ ["ops_lr_delivery_challan_id", "delivery_challan_id"]]
    replace_hash_keys_array  += [ ["ops_lr_a_delivery_vehicle_number", "vehicle_number"]]
    replace_hash_keys_array  += [ ["ops_lr_delivery_vehicle_type", "vehicle_type"]]
    replace_hash_keys_array  += [ ["ops_lr_delivery_driver_name", "delivery_driver_name"]]
    replace_hash_keys_array  += [ ["ops_lr_delivery_driver_mobile_number", "delivery_driver_mobile_number"]]
    replace_hash_keys_array  += [ ["ops_lr_delivery_trip_number", "delivery_trip_number"]]
    replace_hash_keys_array  += [ ["ops_lr_delivery_trip_reference", "delivery_trip_reference"]]
    replace_hash_keys_array  += [ ["ops_lr_delivery_ba_name", "delivery_ba_name"]]
    replace_hash_keys_array  += [ ["ops_lr_pickup_trip_id", "pickup_trip_id"]]
    replace_hash_keys_array  += [ ["ops_lr_line_haul_1_trip_id", "line_haul_1_trip_id"]]
    replace_hash_keys_array  += [ ["ops_lr_line_haul_2_trip_id", "line_haul_2_trip_id"]]
    replace_hash_keys_array  += [ ["ops_lr_line_haul_3_trip_id", "line_haul_3_trip_id"]]
    replace_hash_keys_array  += [ ["ops_lr_delivery_trip_id", "delivery_trip_id"]]
    replace_hash_keys_array  += [ ["ops_lr_active_manifest_lane_type", "active_manifest_lane_type"]]
    replace_hash_keys_array  += [ ["ops_lr_active_manifest_number", "active_manifest_number"]]
    replace_hash_keys_array += (1..20).map{|i| ["analytics_ref#{i}", "ref#{i}"]}
    replace_hash_keys_array += [["analytics_custom_data_json","custom_json_data"]]
    replace_hash_keys_array  += [ ["analytics_attached_vehicle_order_id", "attached_vehicle_order_id" ]] 
    replace_hash_keys_array += [ ["display_pickedup_through", "pickedup_through"]]
    replace_hash_keys_array += [ ["display_delivery_appointment_slot", "delivery_appointment_slot"]]
    replace_hash_keys_array += [["master_lr_serving_facility_at_origin_id", "primary_serving_facility_at_origin_id"]]
    replace_hash_keys_array += [["master_lr_serving_facility_at_origin_code", "primary_serving_facility_at_origin_code"]]
    replace_hash_keys_array += [["master_lr_serving_facility_at_origin_name", "primary_serving_facility_at_origin_name"]]
    replace_hash_keys_array += [["master_lr_serving_facility_at_destination_id", "primary_serving_facility_at_destination_id"]]
    replace_hash_keys_array += [["master_lr_serving_facility_at_destination_code", "primary_serving_facility_at_destination_code"]]
    replace_hash_keys_array += [["master_lr_serving_facility_at_destination_name", "primary_serving_facility_at_destination_name"]]
  end

  def get_template(options={})
    parent_attributes =  [:number, :id, :readable_status, :is_full_load, :request_id, :provided_service_name, :service_provider_id, :service_provider_name, :seal_number]
    parent_attributes += [:consignor_company_id, :consignor_company_name]
    parent_attributes += [:consignor_facility_name, :consignor_facility_code, :consignor_address_line1, :consignor_address_line2]
    parent_attributes += [:consignor_city, :consignor_state, :consignor_pin, :consignor_phone]
    parent_attributes += [:consignor_name, :consignor_email]
    parent_attributes += [:consignee_company_id, :consignee_company_name]
    parent_attributes += [:consignee_facility_name, :consignee_facility_code, :consignee_address_line1, :consignee_address_line2,]
    parent_attributes += [:consignee_city, :consignee_state, :consignee_pin, :consignee_phone]
    parent_attributes += [:consignee_name, :consignee_email]
    parent_attributes += [:payment_mode, :consignment_value, :total_charge]
    parent_attributes += [:weight, :weight_measure, :weight_per_cft, :volume, :volume_measure, :chargable_weight, :volumetric_weight, :number_of_items, :volumetric_weight_input_measure]
    parent_attributes += [:on_permit_hold, :permit_hold_added_at, :permit_hold_removed_at]
    parent_attributes += [:on_material_hold, :material_hold_added_at, :material_hold_removed_at]
    parent_attributes += [:on_consignee_hold, :consignee_hold_added_at, :consignee_hold_removed_at]
    parent_attributes += [:on_discrepancy_hold, :discrepancy_hold_added_at, :discrepancy_hold_removed_at, :current_holds]
    parent_attributes += [:product_name, :created_by, :notes, :created_at, :pickup_expected_at]
    parent_attributes += [:delivered_at, :delivered_at_location, :delivered_to_contact_name, :last_event_at, :invoice_number]
    parent_attributes += [:eway_bill, :consolidate_eway_bill, :eway_bill_expiry_date]
    parent_attributes += [:dispatch_date, :original_eta, :ready_for_pickup_at, :tracking_status, :current_eta]
    parent_attributes += [:dispatch_hold_status, :dispatch_hold_release_date]
    parent_attributes += [:to_pay_amount, :balance_to_pay_amount, :cod_amount, :cod_payment_mode, :cod_ref1, :cod_ref2, :cod_ref1_name, :cod_ref2_name]
    parent_attributes += [:shipper_name, :shipper_id, :original_shipper_name, :shipper_code ]
    parent_attributes += [:lr_issued_service_provider_id, :lr_issued_service_provider_name, :service_name, :provided_service_name] 
    parent_attributes += [:outsourced_lr_service_provider_id, :outsourced_lr_service_provider_name,  :outsourced_service_option, :invoice_number]
    parent_attributes += [:shipx_customer_id, :shipx_customer_name]
    parent_attributes += [:origin_coordinate_lat, :origin_coordinate_lng, :actual_pickup_lat, :actual_pickup_lng, :outsourced_original_eta]
    parent_attributes += [:pickup_attempt_count, :last_event_type ]
    parent_attributes += [:last_event_description, :ops_lr_current_location_facility_name, :ops_lr_current_location_facility_id, :ops_lr_current_location_facility_code, :latest_event_description]
    parent_attributes += [:ops_lr_serving_facility_at_origin_id, :ops_lr_serving_facility_at_origin_name, :ops_lr_serving_facility_at_origin_code]
    parent_attributes += [:ops_lr_serving_facility_at_destination_id, :ops_lr_serving_facility_at_destination_name, :ops_lr_serving_facility_at_destination_code]
    parent_attributes += [:ops_lr_delivery_challan_id, :ops_lr_a_delivery_vehicle_number, :ops_lr_delivery_vehicle_type]
    parent_attributes += [:ops_lr_delivery_driver_name, :ops_lr_delivery_driver_mobile_number]
    parent_attributes += [:ops_lr_delivery_trip_number, :ops_lr_delivery_trip_reference]
    parent_attributes += [:number_of_items_delivered, :number_of_items_damaged, :ops_lr_delivery_ba_name, :delivery_recorded_through, :display_pickedup_through]
    parent_attributes += [:delivery_recorded_by_name, :delivery_attempt_count, :reached_delivery_location_at]
    parent_attributes += [:delivery_event_occurred_at, :reason_for_delay, :delivery_notes, :delivery_feedback]
    parent_attributes += [:epod_status, :epod_received_at, :physical_pod_status, :physical_pod_received_at, :pod_location_facility_code, :pod_location_facility_name,:epod_verified, :epod_verified_by]
    parent_attributes += [:expected_delivery_location_lat, :expected_delivery_location_lng, :pod_verified, :pod_verified_by] 
    parent_attributes += [:delivery_lat, :delivery_lng, :distance_btwn_expected_and_actual_locations]
    parent_attributes += [:products_desc, :inventory_references, :lr_date]
    parent_attributes += [:ops_lr_pickup_trip_id, :ops_lr_line_haul_1_trip_id, :ops_lr_line_haul_2_trip_id, :ops_lr_line_haul_3_trip_id, :ops_lr_delivery_trip_id]
    parent_attributes += [:ops_lr_active_manifest_lane_type, :ops_lr_active_manifest_number]
    parent_attributes += [:delivery_ref1, :delivery_ref1_type, :delivery_ref2, :delivery_ref2_type]
    parent_attributes += [:delivery_deviation_distance, :pickup_deviation_distance]
    parent_attributes += [:ops_lr_previous_location_facility_id, :ops_lr_previous_location_facility_name, :ops_lr_previous_location_facility_code]
    parent_attributes += [:delivery_status, :delivery_delay_responsible]
    parent_attributes += [:hub_1_facility_code, :hub_1_facility_name, :hub_1_unloaded_datetime, :hub_1_dispatched_datetime]
    parent_attributes += [:hub_2_facility_code, :hub_2_facility_name, :hub_2_unloaded_datetime, :hub_2_dispatched_datetime]
    parent_attributes += [:hub_3_facility_code, :hub_3_facility_name, :hub_3_unloaded_datetime, :hub_3_dispatched_datetime]
    parent_attributes += [:hub_4_facility_code, :hub_4_facility_name, :hub_4_unloaded_datetime, :hub_4_dispatched_datetime]
    parent_attributes += [:hub_5_facility_code, :hub_5_facility_name, :hub_5_unloaded_datetime, :hub_5_dispatched_datetime]
    parent_attributes += [:dispatch_event_created_at, :dispatch_recorded_by]
    parent_attributes += [:pickup_date, :pickup_event_created_at, :pickup_recorded_by]
    parent_attributes += [:pickup_attempt_reason_text, :delivery_attempt_reason_text]
    parent_attributes += [:destination_facility_category_id, :origin_facility_category_id, :publish_original_eta, :po_number, :po_order_date_time]
    parent_attributes += (1..20).map{|i| "analytics_ref#{i}".to_sym }
    parent_attributes += [:analytics_custom_data_json]
    parent_attributes += [:additional_ref_json, :analytics_attached_vehicle_order_id]
    parent_attributes += [:invoice_from_facility_code, :invoice_to_facility_code]
    parent_attributes += [:display_delivery_appointment_slot]
    parent_attributes += [:master_lr_serving_facility_at_origin_id, :master_lr_serving_facility_at_origin_name, :master_lr_serving_facility_at_origin_code]
    parent_attributes += [:master_lr_serving_facility_at_destination_id, :master_lr_serving_facility_at_destination_name, :master_lr_serving_facility_at_destination_code]
    parent_attributes += [:indent_number, :indent_created_at]
    parent_attributes += (1..5).map{|i| "hub_#{i}_vehicle_reached_for_loading_datetime".to_sym}
    parent_attributes += (1..5).map{|i| "hub_#{i}_vehicle_reached_for_unloading_datetime".to_sym}
    parent_attributes += [:destination_facility_category_name, :origin_facility_category_name]
    parent_attributes += [:epod_event_reported_by, :epod_event_occurred_at, :epod_attachment_verified, :epod_attachment_created_by]
    return parent_attributes
  end

end 
