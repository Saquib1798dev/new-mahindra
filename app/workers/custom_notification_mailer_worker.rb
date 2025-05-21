# app/workers/custom_notification_worker.rb
class CustomNotificationMailerWorker
    include Sidekiq::Worker
  
    sidekiq_options queue: 'custom_mail'
  
    def perform(company_id, email_ids, subject, html_content)
      company = Company.find(company_id)
  
      # Call the mailer method
      CustomNotificationMailer
        .mail_with_attachments(company, email_ids, subject, html_content.html_safe, [])
        .deliver_now
    end
  end
  