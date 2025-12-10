class TriggerGpsDispatchEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'
  OBJ_CLASSES = { "Challan" => Challan, "Manifest" => Manifest }.freeze

  def perform(obj_id, event_id, obj_class)
    obj = OBJ_CLASSES[obj_class].find(obj_id)
    event = Event.find(event_id)
    obj.trigger_gps_dispatch_event(event)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "TriggerGpsDispatchEventWorker: Not found ID=#{obj_id} or Event ID=#{event_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  end
end
