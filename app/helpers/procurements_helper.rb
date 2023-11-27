module ProcurementsHelper
  def manifest?
    requestable_type(@requestable) == 'Manifest'
  end

  def lr?
    req_type = requestable_type(@requestable)
    req_type == 'Consignment' || req_type == 'TransportOrder'
  end

  def quote?
    req_type = requestable_type(@requestable)
    req_type == 'Quote' || req_type == 'Request'
  end

  def requestable_type(requestable)
    if requestable.present?
      return 'Vehicle Order' if requestable.is_a?(VehicleOrder)
      type = requestable.class.base_class.name
      type == 'TransportOrder' ? 'Consignment' : type
    end
  end

  def requestable_type_for_events
    type = @requestable.class.base_class.name
    type == 'TransportOrder' ? (@requestable.type == 'Challan' ? 'challan' : 'lr') : 'manifest'
  end

  def requestable_path
    if service_provider?
      manifest? ? manifests_path : consignments_path
    elsif shipper? && permitted_to?(:manage, :shipper_procurements)
      shipper_procurements_path
    end
  end

  def show_requestable_path
    if service_provider?
      manifest? ? manifest_path(@requestable) : consignment_path(@requestable)
    elsif shipper? && permitted_to?(:manage, :shipper_procurements)
      shipper_procurements_path
    end
  end

  def trip_distance
    lr? ? @requestable.distance : @requestable.trip_distance
  end

  def response_breakup_toggle(id)
    "$('#response_breakup_" + id.to_s + "').toggle();$('#response_total_" + id.to_s + "').toggle();$('#show_link_" + id.to_s + "').toggle();"
  end

end
