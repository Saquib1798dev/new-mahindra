require './lib/shipx/event_base_notifier'
class NotifyEventCustomersWorker
  include Sidekiq::Worker
  include EventBaseNotifier

  def perform(class_name, event_id)
    event = Event.find_by(id: event_id)
    return unless event
    class_name.constantize.new.notify_customers(event)
  end
end