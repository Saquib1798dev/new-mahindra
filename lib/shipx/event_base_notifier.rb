require 'sidekiq'  # Ensures the Sidekiq module is loaded
require_relative '../../app/workers/notify_event_customers_worker'
require_relative '../../app/workers/notify_event_service_providers_worker'





module EventBaseNotifier
  def schedule_notify(event)
    if event.is_notifiable
      #here another delayed  called for test case 1
      #send_later(:notify_customers, event) if notify?(event, EventNotificationSubscription::SERVICE_USER)
      #here another job was called
      #send_later(:notify_service_providers, event) if notify?(event, EventNotificationSubscription::SERVICE_PROVIDER)
      #testcase1
      if notify?(event, EventNotificationSubscription::SERVICE_USER)
        if SidekiqWorker.is_worker_active?(NotifyEventCustomersWorker)
          Rails.logger.info("EventBaseNotifier---schedule_notify---NotifyEventCustomersWorker---")
          Rails.logger.info("EventBaseNotifier---schedule_notify---self_class---#{self.class}---event_id---#{event&.id}---")
          NotifyEventCustomersWorker.perform_in(7.seconds, self.class, event.id)
        else
          Rails.logger.info("EventBaseNotifier---schedule_notify---DelayedJob---")
          send_later(:notify_customers, event)
        end
      end
      #sidekiq
      #NotifyCustomersWorker.perform_async(event.id) if notify?(event, EventNotificationSubscription::SERVICE_USER)
      if notify?(event, EventNotificationSubscription::SERVICE_PROVIDER)
        Rails.logger.info("EventBaseNotifier---inside notfy before worker---NotifyEventServiceProvidersWorker---")
        if SidekiqWorker.is_worker_active?(NotifyEventServiceProvidersWorker)
          Rails.logger.info("EventBaseNotifier---schedule_notify-- inside true-NotifyEventServiceProvidersWorker---")
          NotifyEventServiceProvidersWorker.perform_in(7.seconds, self.class, event.id)
        else
          Rails.logger.info("EventBaseNotifier---schedule_notify---DelayedJob---")
          send_later(:notify_service_providers, event)
        end
      end
      #sidekiq
      #NotifyServiceProvidersWorker.perform_async(event.id) if notify?(event, EventNotificationSubscription::SERVICE_PROVIDER)
    end
  end

  def notify?(event, company_role_type)
    type_attr = case self
                when EventApiNotifier then {by_api: true}
                when EventEmailNotifier then {by_email: true}
                when EventCustomNotifier then {by_custom: true}
                when EventShipxMessageNotifier then {by_shipx_message: true}
                when EventSmsNotifier then {by_sms: true}
                else nil
                end
    query = event.notification_master_record.event_notification_subscriptions.where(company_role_type: company_role_type)
    query = query.where(type_attr) if type_attr.present?
    query.exists?
  end

  # class which includes this module must implement notify method.
  def notify_customers(event)
    notify(event, EventNotificationSubscription::SERVICE_USER)
  end

  def notify_service_providers(event)
    notify(event, EventNotificationSubscription::SERVICE_PROVIDER)
  end



  def users_to_notify(event, company_role_type, channel)
    _notification_master_record = event.try(:notification_master_record)
    facilities = facilities_to_notify(event, company_role_type, channel)
    users = []
    facilities.each do |facility|
      if event.eventable_type == "Ct::Task"
        users_to_notify = *facility.users_to_notify(channel)
        users_to_notify = User.where(:id => users_to_notify.map(&:id)).includes(:task_assignments).select{|a| a.task_assignments.map(&:task_type_id).include? event.eventable.task_type_id }
        users.push(users_to_notify) 
      else
        users.push(*facility.users_to_notify(channel))
      end
    end
    users.push(*special_users(event, company_role_type, channel))
    users.flatten.compact.uniq.select { |u| u.id.blank? || u.can_be_notified_for?(_notification_master_record) }
  end

  def facilities_to_notify(event, company_role_type, channel)
    return [] unless event.present? && event.is_notifiable? && event.eventable.present?
    selected_facilities = notifiable_facilities_for_eventable(event, company_role_type, channel, event.eventable)
    if company_role_type == EventNotificationSubscription::SERVICE_USER && Lr::EXTERNAL_TRACKING_EVENT_TYPES.include?(event.event_type)
      alternate_eventable =  event.eventable.outsourced_from_lr if event.eventable.respond_to?(:outsourced_from_lr)
      selected_facilities.push(*notifiable_facilities_for_eventable(event, company_role_type, channel, alternate_eventable)) if alternate_eventable.present?
    end

    selected_facilities.uniq
  end

  def notifiable_facilities_for_eventable(event, company_role_type, channel, eventable)
    return [] unless eventable.present?
    selected_facilities = []
    notification_master_record = event.notification_master_record
    primary_customer = eventable.shipper if company_role_type == EventNotificationSubscription::SERVICE_USER && eventable.respond_to?(:shipper)
    pickup_facilities, delivery_facilities, corporate_facilities, event_facilities = all_facilities(event, company_role_type, eventable)
    [[pickup_facilities, EventNotificationSubscription::PICKUP], [delivery_facilities, EventNotificationSubscription::DELIVERY], [corporate_facilities, EventNotificationSubscription::CORPORATE], [event_facilities, EventNotificationSubscription::EVENT_LOCATION]].each do |element|
      facilities = [element.first].flatten.compact
      role_type  = element.last
      facilities.each do |facility|
        next if company_role_type == EventNotificationSubscription::SERVICE_USER &&
                 eventable.is_a?(TransportOrder) &&
                 eventable.respond_to?(:service_provider_id) &&
                 facility.company_id.to_i == eventable.service_provider_id.to_i # let service_provider be notified as SERVICE_PROVIDER and not as SERVICE_USER
        if !skip_notification_for_outsourced_lr?(company_role_type, role_type, eventable) &&
           should_notify_facility?(facility, notification_master_record, role_type, company_role_type, channel, primary_customer)
          selected_facilities << facility
        end
      end
    end
    selected_facilities
  end

  def should_notify_facility?(facility, notification_master_record, role_type, company_role_type, channel, primary_customer=nil)
    return false unless facility.present?
    companies = [facility.company]
    companies << primary_customer if [EventNotificationSubscription::PICKUP, EventNotificationSubscription::DELIVERY].include?(role_type)
    should_notify_company?(companies, notification_master_record, role_type, company_role_type, channel)
  end

  def should_notify_company?(companies, notification_master_record, role_type, company_role_type, channel)
    return false unless companies.present?
    companies.compact.uniq.detect { |company| company.should_notify_on_event?(notification_master_record, role_type, company_role_type, channel) }.present?
  end

  def all_facilities(event, company_role_type, eventable=nil)
    eventable = event.try(:eventable) if eventable.blank?
    if event.present? && event.is_notifiable && eventable.present?
      if company_role_type == EventNotificationSubscription::SERVICE_USER
        eventable.is_a?(Company) || eventable.is_a?(Facility) || eventable.is_a?(User) ? eventable.service_user_facilities(event) : eventable.customer_facilities(event)
      else
        eventable.service_provider_facilities(event)
      end
    else
      [[], [], [], []]
    end
  end

  def self.create_notification_audit(event, sent_to_array, channel)
    sent_to = sent_to_array.sort.join(", ") if sent_to_array.present?
    sent_to = sent_to[0..244] + " ..more.." if sent_to.present? && sent_to.size >= 254
    event.event_notification_audits.create(:channel_type => channel,
                                           :sent_to      => sent_to,
                                           :is_processed => true)
  end

  def special_users(event, company_role_type, channel)
    users = []

    unless skip_notification_for_outsourced_lr?(company_role_type, EventNotificationSubscription::PICKUP, event.try(:eventable))
      users.push(*special_users_for_eventable(event, company_role_type, channel, event.eventable))
    end

    if company_role_type == EventNotificationSubscription::SERVICE_USER && Lr::EXTERNAL_TRACKING_EVENT_TYPES.include?(event.event_type)
      alternate_eventable =  event.eventable.outsourced_from_lr if event.eventable.respond_to?(:outsourced_from_lr)
      users.push(*special_users_for_eventable(event, company_role_type, channel, alternate_eventable)) if alternate_eventable.present?
    end

    users.uniq
  end

  def special_users_for_eventable(event, company_role_type, channel, eventable=nil)
    users = []
    eventable = event.try(:eventable) if eventable.blank?
    if company_role_type == EventNotificationSubscription::SERVICE_USER && eventable.is_a?(TransportOrder)
      consignor = eventable.consignor_company
      consignee = eventable.consignee_company
      shipper = eventable.shipper
      notification_master_record = event.notification_master_record
      if consignor.present? && should_notify_company?([consignor, shipper], event.notification_master_record, EventNotificationSubscription::PICKUP, company_role_type, channel)
        users << User.new(company_id: consignor.id, email: eventable.consignor_email.presence, mobile_number: eventable.consignor_phone.presence)
      end

      if consignee.present? && should_notify_company?([consignee, shipper], event.notification_master_record, EventNotificationSubscription::DELIVERY, company_role_type, channel)
        users << User.new(company_id: consignee.id, email: eventable.consignee_email.presence, mobile_number: eventable.consignee_phone.presence)
      end
    end
    users.select { |user| User.can_notify_temp_user?(user, channel) }
  end

  def skip_notification_for_outsourced_lr?(company_role_type, role_type, eventable)
    company_role_type == EventNotificationSubscription::SERVICE_USER &&
      [EventNotificationSubscription::PICKUP, EventNotificationSubscription::DELIVERY].include?(role_type) &&
      eventable.respond_to?(:outsourced_from_lr_id) &&
      eventable.outsourced_from_lr_id.present?
  end
end
