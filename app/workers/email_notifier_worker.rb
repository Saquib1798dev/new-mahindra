# app/workers/email_notifier_worker.rb
class EmailNotifierWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(event, service_user, grouped_emails)
    EmailNotifier.deliver_email(event, service_user, grouped_emails)
  end
end
