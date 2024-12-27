class CustomNotificationMailer < NotificationMailer
  SMTP_SETTINGS = {:user_name=>"mllintgr@emailmahindralogistics.com", :password=>"excellent&019"}
  def mail_with_attachments(attachable, emails, subject, email_content="", _attachments=nil)
    current_settings = ActionMailer::Base.smtp_settings.deep_dup
    ActionMailer::Base.smtp_settings = ActionMailer::Base.smtp_settings.merge(SMTP_SETTINGS)
    Rails.logger.info("smtp 2 setting : #{ActionMailer::Base.smtp_settings}")
    ret = super
    ret&.from = [SMTP_SETTINGS[:user_name]]
    ActionMailer::Base.smtp_settings = current_settings
    ret
  end
end
