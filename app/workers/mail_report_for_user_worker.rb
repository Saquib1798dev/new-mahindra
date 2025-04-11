class MailReportForUserWorker
  include Sidekiq::Worker

  sidekiq_options queue: 'reports'

  def perform(user_id, referer, attrs, emails)
    debugger
    user = User.find_by(id: user_id)
    return unless user.present? && emails.present?

    sanitized_referer = referer.to_s.gsub('_form', '')
    debugger
    NotificationMailer
      .mail_report_for_user(user, sanitized_referer, attrs, emails)
      .deliver_now
  end 
end
