class EventSmsNotifier
  include EventBaseNotifier

  def notify(event, company_role_type)
    if event.is_notifiable
      mobile_numbers = users_to_notify(event, company_role_type, SMS).map(&:mobile_number).compact.map { |num| TranstechHelper.normalize_phone(num) }.uniq
      if mobile_numbers.present?
        message, content_id = event.sms_content(company_role_type)
        sender_id    = event.sms_sender_id
        company      = event.shipx_customer
        if message.present?
          mobile_numbers.each do |mobile_number|
            send_later(:send_sms, mobile_number, message, sender_id, company.id, content_id) 
            if mobile_number.present?
              if SidekiqWorker.is_worker_active?(EventSendSmsWorker)
                Rails.logger.info("EventSmsNotifier---notify---EventSendSmsWorker---")
                EventSendSmsWorker.perform_async(self.id, self.class.name, mobile_number, message, sender_id, company.id, content_id)
              else
                Rails.logger.info("EventSmsNotifier---notify---DelayedJob---")
                self.send_later(:send_sms, mobile_number, message, sender_id, company.id, content_id)
              end              
            end
          end
          EventBaseNotifier.create_notification_audit(event, mobile_numbers, SMS)
        end
      end
    end
  end

  # just a wrapper
  def send_sms(mobile_number, message, sender_id, company_id=nil, content_id= nil)
    SMSNotifier.deliver_sms(message, mobile_number, false, sender_id, company_id, content_id)
  end

  def logger
    @logger ||= Rails.logger
  end

end
