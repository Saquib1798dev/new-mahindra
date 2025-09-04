class NotifyEventServiceProvidersWorker
  include Sidekiq::Worker
  include EventBaseNotifier
  sidekiq_options queue: 'default'

  def perform(class_name, event_id)
    event = Event.find(event_id)
    class_name.constantize.new.notify(event, EventNotificationSubscription::SERVICE_PROVIDER)
  rescue  ActiveRecord::RecordNotFound => e
    Rails.logger.error("[NotifyEventServiceProvidersWorker] Event with ID #{event_id} not found: #{e.message}")
    raise
  end
end
