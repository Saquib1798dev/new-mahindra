class MailReportForUserWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'reports'

  def perform(user_id, referer, attrs, emails)
    user = User.find_by(id: user_id)

    unless user.present? && emails.present?
      Rails.logger.warn("MailReportForUserWorker: User or emails missing. Skipping.")
      return
    end

    begin
      sanitized_referer = referer.to_s.gsub('_form', '')
      NotificationMailer.mail_report_for_user(user, sanitized_referer, attrs, emails).deliver_later(queue: :reports)
    rescue => e
      Rails.logger.error("MailReportForUserWorker failed: #{e.class} - #{e.message}")
      raise e  # Let Sidekiq handle retry
    end
  end
end
