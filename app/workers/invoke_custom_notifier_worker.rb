class InvokeCustomNotifierWorker
  include Sidekiq::Worker 
  sidekiq_options queue: 'default'

  def perform(company_ids, company_role_type, event_id)
    # Find the event by ID
    event = Event.find_by(id: event_id)
    
    # Check if event exists
    if event
      # Call the method that will invoke the custom notifier
      EventCustomNotifier.new.invoke_custom_notifier(company_ids, company_role_type, event)
    else
      Rails.logger.warn "InvokeCustomNotifierWorker: Event with ID #{event_id} not found."
    end
  end
end
  