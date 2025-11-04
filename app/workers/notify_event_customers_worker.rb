require './lib/shipx/event_base_notifier'
class NotifyEventCustomersWorker
  include Sidekiq::Worker
  include EventBaseNotifier
  sidekiq_options queue: 'default'

  def perform(class_name, event_id)
    event = Event.find(event_id)
    return unless event
    Rails.logger.info "NotifyEventCustomersWorker: Notifying customers for event ID=#{event_id}, class=#{class_name}"
    class_name.constantize.new.notify(event,  EventNotificationSubscription::SERVICE_USER)
  end
end
