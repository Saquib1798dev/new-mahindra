class TriggerGpsDispatchEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'
  EVENT_CLASSES = { "Challan" => Challan, "Manifest" => Manifest }.freeze

  def perform(challan_id, event_id, event_class)
    challan = Challan.find(challan_id)
    event = EVENT_CLASSES[event_class].find(event_id)
    challan.trigger_gps_dispatch_event(event)
  rescue ActiveRecord::RecordNotFound => e                                                                            
    Rails.logger.error "TriggerGpsDispatchEventWorker: Not found ID=#{challan_id} or Event ID=#{event_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  end
end
