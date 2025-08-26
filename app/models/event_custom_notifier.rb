class EventCustomNotifier
  include EventBaseNotifier

  def notify(event, company_role_type)
    if event.is_notifiable
      eventable   = event.eventable
      facilities  = facilities_to_notify(event, company_role_type, CUSTOM_NOTIFY) || []
      company_ids   = facilities.map(&:company_id).compact.uniq

      if company_ids.present?
        #testcase1
        #sidekiq
        if SidekiqWorker.is_worker_active?(InvokeCustomNotifierWorker)
          Rails.logger.info("after the if statement-InvokeCustomNotifierWorker-xxxx-here the worker running InvokeCustomNotifierWorker")
          InvokeCustomNotifierWorker.perform_in(20.seconds, company_ids, company_role_type, event.id)
        else
          Rails.logger.info("after the if statement-delayed job for mail send -xxxx-here the delayed job is running")
          send(:invoke_custom_notifier, company_ids, company_role_type, event)
        end
      end
    end
  end

  def invoke_custom_notifier(company_ids, company_role_type, event)
    extension_point_name = event.template_base_name(company_role_type) if event.present?
    ExtensionManager.call_extension(extension_point_name.to_sym, participants(company_ids, company_role_type), event) if extension_point_name.present?
    EventBaseNotifier.create_notification_audit(event, company_ids, CUSTOM_NOTIFY)
  end

  def participants(company_ids, company_role_type)
    Array.new.tap do |array|
      company_ids.each do |cid|
        array << { role: company_role_type.to_sym, company_id: cid }
      end
    end
  end
end
