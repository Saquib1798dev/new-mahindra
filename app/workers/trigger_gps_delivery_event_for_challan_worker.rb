class TriggerGpsDeliveryEventForChallanWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(challan_id)
    challan = Challan.find(challan_id)
    challan.trigger_gps_delivery_event
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "TriggerGpsDeliveryEventForChallanWorker: Not found ID=#{chall   an_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)                                                  
  end
end
