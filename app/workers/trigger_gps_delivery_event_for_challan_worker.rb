class TriggerGpsDeliveryEventForChallanWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(challan_id)
    challan = Challan.find_by(id: challan_id)
    return unless challan

    challan.trigger_gps_delivery_event
  end
end
