class MailWithAttachmentsWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(company_id, emails, subject, content, attachments)
    company = Company.find_by(id: company_id)
    return unless company

    NotificationMailer.mail_with_attachments(company, emails, subject, content, attachments).deliver_now
  end
end
