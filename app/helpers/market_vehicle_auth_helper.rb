module MarketVehicleAuthHelper
  def is_manifest?
    @pr.requestable_type == 'Manifest'
  end

  def is_lr?
    @pr.requestable_type == 'Consignment' || 'TransportOrder'
  end

  def is_quote?
    @pr.requestable_type == 'Quote' ||  'Request'
  end

  def get_request_type(mva)
    mva.request.requestable_type == "Manifest" ? "Trip" : mva.request.requestable_type
  end

  def other_responses
    return if request.nil? && transporter_id.nil? && responses.nil?

    @mva.request.responses.select { |response| response.service_provider_id != @mva.transporter_id && response.freight_charge != nil}
  end 

  def recent_procurements
   # Need to enhance with the logic discussed- COnsider origin& destination city state & vehicle type & service
  end

  def get_task_id(tasks, mva)
    tasks.where(trackable_id: mva&.id).where("status != ? ", "closed").last&.id
  end
end
