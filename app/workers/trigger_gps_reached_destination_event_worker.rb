class TriggerGpsReachedDestinationEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_id, record_class)
    return unless record_id && record_class

    eventable = record_class.constantize.find_by(id: record_id)
    return unless eventable

    eventable.trigger_gps_reached_destination_event
  end
end
