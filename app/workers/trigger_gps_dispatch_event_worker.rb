class TriggerGpsDispatchEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(challan_id, event_id, event_class)
    challan = Challan.find_by(id: challan_id)
    event = event_class.constantize.find_by(id: event_id)
    return unless challan && event

    challan.trigger_gps_dispatch_event(event)
  end
end
