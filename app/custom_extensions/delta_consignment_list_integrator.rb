class DeltaConsignmentListIntegrator

  def translate_response(param)
    response_param = {}
    response_hash = Hash.from_xml(param[:response_body])
    lr_attr = response_hash["lrs"].try(:first).presence || {}
    res_param = {}
    res_param["StatusType"] = {"Delivered" => "DL", "In transit" => "IT", "Pickup recorded" => "PU", 
                              "Dispatched" => "IT", "Rto" => "RT", "Request rto" => "RS", "Lost goods" => "SE", "Created" => "AF", 
                              nil => "NF"}[lr_attr["readable_status"]]
    if lr_attr.present?
      key_map_params = {"provided_service_name" => "Service", "consignor_city" => "Origin", "consignee_city" => "Destination", 
        "product_name" => "ProductType", "consignor_company_name" => "SenderName", "consignee_company_name" => "ToAttention", "weight" => "Weight", 
        "readable_status" => "Status"}

      key_map_params.each do |key, value|
        res_param[value] = lr_attr[key] if lr_attr[key].present?
      end
      #defaulted values
      res_param = res_param.merge("Instructions": "NA", "OriginAreaCode": "", "DestinationAreaCode": "")      

      res_param["ReceivedBy"] = lr_attr["delivered_to_contact_name"]
      
      res_param["ProductType"] = lr_attr["products"]&.map{|l| l["product_description"]}&.compact&.join(',')
      res_param["Prodcode"] = lr_attr["products"]&.map{|l| code=l["product_name"]; code.slice! (": #{l["product_description"]}"); code}&.join(',')


      last_event = lr_attr["last_event_at"]
      if last_event.present?
        res_param["StatusDate"] = last_event&.in_time_zone.try(:strftime, '%d %b %y')
        res_param["StatusTime"] = last_event&.in_time_zone.try(:strftime, '%H:%M')
      end

      eta_map = (lr_attr["display_eta"].presence || lr_attr["original_eta"].presence || lr_attr["current_eta"]).try(:to_datetime)
      res_param["ExpectedDeliveryDate"] = eta_map&.in_time_zone.try(:strftime, '%d %b %y') if eta_map.present?

      ready_for_pickup_at = lr_attr["ready_for_pickup_at"]
      if ready_for_pickup_at.present?
        res_param["PickUpDate"] = ready_for_pickup_at&.in_time_zone.try(:strftime, '%d %b %y')
        res_param["PickUpTime"] = ready_for_pickup_at&.in_time_zone.try(:strftime, '%H:%M')
      end


      res_param["Scans"] = []
      lr_attr["events"].select{|e| e["event_type"].in?(Event::DELIVERED, Event::DISPATCHED, Event::IN_TRANSIT, Event::DELIVERY_ATTEMPT_FAILED) }.each_with_index do |event, _index|
        val = {}
        val["Scan"] = event["event_type"]
        val["ScanCode"] = 0001
        val["ScanGroupType"] = "T"
        if event["event_type"] == Event::DELIVERY_ATTEMPT_FAILED
          type = case event["description"]
                  when "Consignee refused to accept " then "RT"
                  else "Rebooked"
                end
        else
          type = {Event::DISPATCHED => "IT", Event::DELIVERED => "DL", Event::IN_TRANSIT => "IT"}[event["event_type"]]
        end
        val["ScanType"] = type 
        val["ScanDate"] = (event["occurred_at"].presence || event["recorded_at"])&.in_time_zone.try(:strftime, '%d %b %y')
        val["ScanTime"] = (event["occurred_at"].presence || event["recorded_at"])&.in_time_zone.try(:strftime, '%H:%M')
        val["ScannedLocation"] = event["event_location_display_name"].presence || ""
        res_param["Scans"][_index] = val
      end
    end
    response_param = res_param
    builder = Nokogiri::XML(response_param.to_xml(root: "Shipment", children: "ScanDetail", skip_types: true))
    builder.root["WaybillNo"] = lr_attr["number"].presence || param[:original_params].try(:[], "lr").try(:[], "number")
    param[:response_body] = builder.to_xml
  end
end

