class PlusOneDayWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(event_id)
    event = Event.find(id: event_id)
    Rails.logger.info "PlusOneDayWorker >>>> #{event.inspect}"
    return unless event

    EtaExtension.new.plus_one_day(event)
  end
end
