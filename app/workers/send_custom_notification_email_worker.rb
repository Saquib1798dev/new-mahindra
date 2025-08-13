class SendCustomNotificationEmailWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'addnl', retry: 1

  def perform(obj_class, obj_id, email_ids, subject, body, attachments = [])
    obj = obj_class.constantize.find_by(id: obj_id)
    return unless obj

    CustomNotificationMailer.mail_with_attachments(
      obj,
      email_ids,
      subject,
      body,
      attachments
    ).deliver_now
  end
end
