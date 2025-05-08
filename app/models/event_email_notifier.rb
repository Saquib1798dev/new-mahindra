class EventEmailNotifier
  include EventBaseNotifier

  def notify(event, company_role_type)
    if event.is_notifiable
      users = users_to_notify(event, company_role_type, EMAIL)
      emails_grouped_by_company(users).each do |grouped_emails|
        if grouped_emails.present?
          if SidekiqWorker.is_worker_active?(DeliverEmailWorker)
            Rails.logger.info("EventEmailNotifier---notify---DeliverEmailWorker---")
            DeliverEmailWorker.perform_async(event.id, company_role_type, grouped_emails)
          else
            Rails.logger.info("EventEmailNotifier---notify---DelayedJob---")
            EmailNotifier.delay.send(:deliver_email, event, company_role_type, grouped_emails)
          end
          EventBaseNotifier.create_notification_audit(event, grouped_emails, EMAIL)
        end
      end
    end
  end

  def emails_grouped_by_company(users)
    users.group_by { |u| u.company_id }.map { |index, grouped_users| grouped_users.map(&:email).select { |email| email.present? }.uniq }
  end
end
