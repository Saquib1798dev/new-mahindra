class MailReportForUserWorker
  include Sidekiq::Worker

  sidekiq_options queue: 'reports'

  def perform(user_id, referer, attrs)
    current_user = User.find_by(id: user_id)
    sanitized_referer = referer.gsub('_form', '')
    NotificationMailer.mail_report_for_user(current_user, sanitized_referer, attrs, emails).deliver_later
  end 
end