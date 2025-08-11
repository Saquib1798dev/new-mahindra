class NotifyRequestBookedWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(quote_id, event_id, retry_flag)
    quote = Quote.find_by(id: quote_id)
    event = Event.find_by(id: event_id)

    return unless quote.present? && event.present?

    quote.notify_request_booked(event, retry_flag)
  rescue => e
    Rails.logger.error("NotifyRequestBookedWorker Error: #{e.message}")
    raise e
  end
end
