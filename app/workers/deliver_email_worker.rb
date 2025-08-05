class DeliverEmailWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'
  
  def perform(event_id, company_role_type, grouped_emails)
    event = Event.find_by(id: event_id)
    return unless event

    EmailNotifier.send(:deliver_email, event, company_role_type, grouped_emails)
  end
end
