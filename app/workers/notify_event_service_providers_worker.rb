class NotifyEventServiceProvidersWorker
  include Sidekiq::Worker
  include EventBaseNotifier
  sidekiq_options queue: 'default'

  def perform(class_name, event_id)
    event = Event.find_by(id: event_id)
    unless event
      Rails.logger.warn("[NotifyEventServiceProvidersWorker] Event not found for ID: #{event_id}")
      return
    end

    begin
      class_name.constantize.new.notify(event, EventNotificationSubscription::SERVICE_PROVIDER)
      Rails.logger.info("[NotifyEventServiceProvidersWorker] Successfully notified with #{class_name}")
    rescue => e
      Rails.logger.error("[NotifyEventServiceProvidersWorker] Error while notifying with #{class_name}: #{e.message}")
      Rails.logger.error(e.backtrace.join("\n"))
    end
  end
end
