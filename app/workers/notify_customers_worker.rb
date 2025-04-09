class NotifyCustomersWorker
    include Sidekiq::Worker
    include EventBaseNotifier # Include the module directly
    
    def perform(event_id)
      event = Event.find_by(id: event_id)
      if event
        EventCustomNotifier.new.notify(event,  EventNotificationSubscription::SERVICE_USER)  # Directly call the method from the module
      else
        Rails.logger.warn "NotifyServiceProvidersWorker: Event with ID #{event_id} not found."
      end
    end
  end
  