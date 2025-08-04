class FetchAndSetActualArrivalTimeFromEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(event_id)
    event = Event.find_by(id: event_id)
    return unless event

    event.fetch_and_set_actual_arrival_time_from_event
  end
end
