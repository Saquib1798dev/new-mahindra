require './lib/shipx/event_base_notifier'
class NotifyEventCustomersWorker
  include Sidekiq::Worker
  include EventBaseNotifier
  sidekiq_options queue: 'default'

  def perform(class_name, event_id)
    event = Event.find_by(id: event_id)
    return unless event
    class_name.constantize.new.notify(event,  EventNotificationSubscription::SERVICE_USER)
  end
end
