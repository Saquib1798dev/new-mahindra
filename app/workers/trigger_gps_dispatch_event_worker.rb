class TriggerGpsDispatchEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(challan_id, event_id, event_class)
    challan = Challan.find(challan_id)
    event = event_class.constantize.find(event_id)
    challan.trigger_gps_dispatch_event(event)
  rescue ActiveRecord::RecordNotFound => e                                                                            
    Rails.logger.error "TriggerGpsDispatchEventWorker: Not found ID=#{challan_id} or Event ID=#{event_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  end
end
