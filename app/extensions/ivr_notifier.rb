class IVRNotifier

  def ivr_params
    @ivr_params ||= defined?(GPS_INTEGRATION_PARAMS) && GPS_INTEGRATION_PARAMS.try(:[], :ivr) || {}
  end

  def get_post_url
    post_url = ivr_params[:post_url]
    Rails.logger.warn("IVR: No url specified for dispatch") unless post_url.present?
    post_url
  end

  def get_details_and_post_on_dispatch(ch)
    Challan.transaction do
      c = ch
      trip_details = {"id" => c.id, "number" => c.requestable.number,
                      "origin" => c.get_origin_city_state, "destination" => c.get_destination_city_state,
                      "service_provider_name" => c.service_provider_name, "driver_name" => c.driver1.try(:name) || c.driver2.try(:name),
                      "driver_phone_number" => c.driver_mobile_number, "status" => c.status}

      trip_details['lrs'] = lr_details(c)

      trip_details_xml = trip_details.to_xml(:root => 'trip', :dasherize => false)
      trip_details_xml
    end
  end

  def lr_details(c)
    challan = c
    return [] if challan.blank?
    lr_details = []
    c.fetch_lrs.compact.each do |lr|
      lr_details << { "id" => lr.id, "number" => lr.number, "summary" => lr.summary,
           "consignor_company_name" => lr.consignor_company_name, "consignor_address_line_1" => lr.consignor_address_line1,
           "consignor_address_line_2" => lr.consignor_address_line2,
           "consignor_city" => lr.consignor_city, "consignor_state" => lr.consignor_state, "consignor_pin" => lr.consignor_pin, 
           "consignor_phone" => lr.consignor_phone.blank? ? lr.consignor_phone : '9999999999',
           "consignee_company_name" => lr.consignee_company_name, "consignee_address_line_1" => lr.consignee_address_line1,
           "consignee_address_line_2" => lr.consignee_address_line2,
           "consignee_city" => lr.consignee_city, "consignee_state" => lr.consignee_state, "consignee_pin" => lr.consignee_pin, 
           "consignee_phone" => lr.consignee_phone.present? ? lr.consignee_phone : '9999999999',
           "number_of_packages" => lr.number_of_packages, "is_delivered" => lr.delivered?, "eta" => lr.current_eta, "follow_up" => true }
    end
    lr_details
  end

  def notify_dispatch(event)
    ch = event.eventable
    lr_or_manifest = ch.requestable
    if !lr_or_manifest.is_a?(Manifest) || (lr_or_manifest.is_a?(Manifest) && lr_or_manifest.delivery?)
      op_xml = get_details_and_post_on_dispatch(ch) if ch.present? && ch.is_a?(Challan)
      transmit_data(op_xml, ch)
    else
      Rails.logger.info "IVR: Notify Dispatch failed since trip number - #{lr_or_manifest.try(:number)} - NOT DELIVERY TRIP!"
    end
  end

  def transmit_data(xml=nil, ch)
    # post_url = 'http://mahindra:MahIndRa%23123@cloud-voice.solutionsinfini.com/mahindra/logistic/receive.php'
    post_url = get_post_url
    return if post_url.blank?

    Rails.logger.info "IVR: Sending Challan Dispatch: #{Time.current}, ChallanID - #{ch.try(:id)}"
    res = HttpSender.new(post_url, true).post_xml(xml)
    Rails.logger.info "IVR: Input: #{Time.current} #{res.try(:code)} #{res.try(:body)}"

    raise ShipxException.new("IVR: Post failed", self) if res.present? && raise_exception?(res)
  end

  def raise_exception?(res)
    code = res.try(:code).try(:to_s).try(:strip)
    allowed_codes = ["200", "201"]
    !allowed_codes.include?(code)
  end

end
