class PlusOneDayWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default
 
  def perform(event_id)
    Rails.logger.info "inside PlusOneDayWorker #{event_id}"
    event = Event.find_by(id: event_id)
    if event
      Rails.logger.info "PlusOneDayWorker: Found event with ID: #{event&.id}"
      EtaExtension.new.plus_one_day(event)
    else
      Rails.logger.error "PlusOneDayWorker: Failed to find event with ID: #{event_id}"
    end
  rescue StandardError => e
    Rails.logger.error "PlusOneDayWorker: Error - #{e.message}"
  end
end