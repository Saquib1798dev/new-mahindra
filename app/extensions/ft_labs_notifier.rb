class FTLabsNotifier

  def ftlabs_params
    @ftlabs_params ||= defined?(GPS_INTEGRATION_PARAMS) && GPS_INTEGRATION_PARAMS.try(:[], :ftlabs) || {}
  end

  def post_url
    post_url = ftlabs_params[:lr_create_url]
    Rails.logger.warn("FTLABS: No url specified for dispatch") unless post_url.present?
    post_url
  end

  def get_details_and_post_on_dispatch(ch)
    Challan.transaction do
      c = ch
      trip_details = {"trip" => {"id" => c.id, "number" => c.requestable.number,
                      "origin" => c.get_origin_city_state, "destination" => c.get_destination_city_state,
                      "service_provider_name" => c.service_provider_name, "driver_name" => c.driver1.try(:name) || c.driver2.try(:name),
                      "driver_phone_number" => c.driver_mobile_number, 
                      "transporter_id" => c.service_provider_id, "transporter_name" => c.service_provider_name, "transporter_code" => c.service_provider_code,
                      "shipper_company_id" => c.shipper_id, "shipper_company_name" => c.shipper_name, "shipper_company_code" => c.shipper.try(:code),
                      "status" => c.status, "total_charge" => c.total_charge, "weight" => c.weight.to_f, "weight_uom" => c.weight_measure,
                      "billable_weight" => c.volumetric_weight_input.to_f, "billable_weight_uom" => c.volumetric_weight_input_measure, "distance" => c.distance}}

      trip_details['lrs'] = lr_details(c)
      trip_details_json = trip_details.to_json
      trip_details_json
    end
  end

  def lr_details(c)
    challan = c
    return if challan.blank?
    lr_details = []
    c.fetch_lrs.compact.each do |lr|
      lr_details << {"trip" => { "id" => lr.id, "number" => lr.number, "summary" => lr.summary,
           "consignor_company_name" => lr.consignor_company_name, "consignor_address_line1" => lr.consignor_address_line1,
           "consignor_address_line2" => lr.consignor_address_line2,
           "consignor_city" => lr.consignor_city, "consignor_state" => lr.consignor_state, "consignor_pin" => lr.consignor_pin, "consignor_phone" => lr.consignor_phone,
           "consignee_company_name" => lr.consignee_company_name, "consignee_address_line1" => lr.consignee_address_line1,
           "consignee_address_line2" => lr.consignee_address_line2,
           "consignee_city" => lr.consignee_city, "consignee_state" => lr.consignee_state, "consignee_pin" => lr.consignee_pin, "consignee_phone" => lr.consignee_phone,
           "number_of_packages" => lr.number_of_packages, "total_package_units" => lr.line_item_unit_type, "is_delivered" => lr.delivered?, "eta" => lr.current_eta, "follow_up" => true,
           "ready_for_pickup_date" => lr.ready_for_pickup_at, "total_charge" => lr.total_charge, "weight" => lr.weight.to_f, "weight_uom" => lr.weight_measure, "billable_weight" => lr.volumetric_weight_input,
           "billable_weight_uom" => lr.volumetric_weight_input_measure, "distance" => lr.total_charge }}
    end
    lr_details
  end

  def notify_dispatch(event)
   ch = event.eventable
   op_json = get_details_and_post_on_dispatch(ch) if ch.present? && ch.is_a?(Challan)
   transmit_data(op_json, ch)
  end

  def transmit_data(json=nil, ch)
  	dispatch_url = 'http://secure.traansport.com/traansportRest/createLRm'
  	return if dispatch_url.blank?

  	Rails.logger.info "FTLabs: Sending Challan Dispatch: #{Time.current}, ChallanID - #{ch.try(:id)}"
  	res = HttpSender.new(dispatch_url, nil).post_json(json)
  	Rails.logger.info "FTLabs: Input: #{Time.current} #{res.try(:code)} #{res.try(:body)}"

  	raise ShipxException.new("FTLabs: Cannot login to error message: #{res.message}", self) if !res.present? || res.try(:code).to_s.strip != '200'
  end

  def raise_exception?
    @http_status != "200" || !success?
  end
end