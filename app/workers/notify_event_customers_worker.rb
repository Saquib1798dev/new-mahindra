require './lib/shipx/event_base_notifier'
class NotifyEventCustomersWorker
  include Sidekiq::Worker
  include EventBaseNotifier

  def perform(event_id)
    event = Event.find_by(id: event_id)
    return unless event
    notify_customers(event)
  end
end