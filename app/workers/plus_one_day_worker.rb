class PlusOneDayWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(event_id)
    event = Event.find_by(id: event_id)
    return unless event

    event.plus_one_day
  end
end
