class InvokeCustomNotifierWorker
  include Sidekiq::Worker 
  sidekiq_options queue: 'default'

  def perform(company_ids, company_role_type, event_id)
    # Find the event by ID
    event = Event.find(event_id)
    EventCustomNotifier.new.invoke_custom_notifier(company_ids, company_role_type, event)
  rescue ActiveRecord::RecordNotFound => e 
    Rails.logger.error "InvokeCustomNotifierWorker: Event with ID #{event_id} not found. (#{e.class}: #{e.message})"  
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  rescue StandardError => e
    Rails.logger.error "InvokeCustomNotifierWorker: Error occurred while invoking custom notifier for Event ID #{event_id}. (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  end
end
  