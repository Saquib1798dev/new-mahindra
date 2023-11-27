class EventShipxMessageNotifier
  include EventBaseNotifier

  def notify(event, company_role_type)
    if event.is_notifiable
      facilities   = facilities_to_notify(event, company_role_type, SHIPX_MESSAGE)
      if facilities.present?
        facility_ids = facilities.map(&:id)
        send_later(:deliver_message, facility_ids, event, company_role_type)
      end
    end
  end

  def deliver_message(facility_ids, event, company_role_type)
    message = event.shipx_message_content(company_role_type)
    if message.present?
      message_detail= event.eventable.message_details.build(
        :subject   => event.shipx_message_subject(company_role_type),
        :body      => message,
        :sender    => User.shipx_admin)
      message_detail.recipients = facility_ids
      message_detail.save
    end
    EventBaseNotifier.create_notification_audit(event, facility_ids, SHIPX_MESSAGE)
  end
end
