module NotificationSubscriptionsHelper
  def email_users_count(company)
    users = company.users
    t = users.size
    e = users.select { |u| u.notify_by_email == true }.size
    "#{e}/#{t}"
  end

  def sms_users_count(company)
    users = company.users
    t = users.size
    s = users.select { |u| u.notify_by_sms == true }.size
    "#{s}/#{t}"
  end

   def get_the_audit_type_for_privilege_group(type)
    if type == 'SubscribedPrivilege'
      "Subscribed Privilege"
    elsif type == 'NotifiableEventsPrivilegeGroup'
      "Notifiable Events Privilege"
    elsif type == 'EventTypesPrivilegeGroup'
      "Viewable Events Privilege"
    else
      "Privilege Group"
    end
  end
end
