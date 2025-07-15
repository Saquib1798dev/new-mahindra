require 'httpclient'
module SMSNotifier

  class << self
    def notifier(company=nil)
      company.try(:sms_notifier_class).presence || Company.default_sms_notifier_class
    end

    def deliver_sms(message, mobile_number, mail_on_fail=true, sender_id=nil, company_id=nil, content_id= nil)
      message = message.to_s.strip
      _notifier = notifier(Company.find_by_id(company_id))
      if _notifier.respond_to?(:send_sms)
        message_id, response = _notifier.send_sms(message, mobile_number, sender_id, nil, company_id, content_id)
    
        if (message_id)
          say "######## SMS sent to #{mobile_number}, content = #{response} message id = #{message_id}"
          return message_id
        else
          say "######## SMS sending FAILED (#{mobile_number}, #{message}) #{response}"
          mail_on_exception(message, mobile_number, response) if mail_on_fail
        end
      else
        say "#### Missing SMS configuration. cannot send sms"
      end
    end
  
    def say(message)
      if defined?(logger)
        logger.info message
      elsif defined?(Rails.logger)
        Rails.logger.info message
      else
        puts message
      end
    end
  
    def mail_on_exception(message, mobile_number, error)
      begin
        if SidekiqWorker.is_worker_active?(NotificationSmsFailedWorker)
          Rails.logger.info("SMSNotifier---mail_on_exception---NotificationSmsFailedWorker")
          NotificationSmsFailedWorker.perform_async(message, mobile_number, error)
        else
          Rails.logger.info("SMSNotifier---mail_on_exception------DelayedJob")
          NotificationMailer.delay.sms_failed(message, mobile_number, error)
        end
        # NotificationMailer.delay.sms_failed(message, mobile_number, error)
      rescue Exception => e
        say "could not send mail #{e.message}"
        #ignore the exception
      end
    end
  end
end
