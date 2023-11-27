module Notifiable
  def default_host
    TranstechHelper.default_host(self)
  end

  def line_items
    [] if self.is_a?(Manifest)
    lines = self.is_a?(TransportOrder) ? lr_contents : consignment_contents
    lines.map do |content|
      Hash.new.tap do |h|
        h[:product_name] = content.product_name
        h[:units] = content.units
        h[:unit_type] = content.unit_type
        h[:units_delivered] = (content.units_delivered if content.respond_to?(:units_delivered)) || 0
      end
    end
  end

  def sms_xml(event=nil)
    self.to_xml
  end

  def email_xml(event=nil)
    self.to_xml
  end

  def shipx_message_xml(event=nil)
    self.to_xml
  end

  def event_template_priority_order(company_role_type)
    Array.new.tap do |arr|
      if company_role_type == EventNotificationSubscription::SERVICE_USER
        arr << shipper_id if respond_to?(:shipper_id)
        arr << service_provider_id if respond_to?(:service_provider_id)
        arr << request_creator.employed_by_id if respond_to?(:request_creator) && request_creator.respond_to?(:employed_by_id)
      else
        arr << service_provider_id if respond_to?(:service_provider_id)
        arr << request_creator.employed_by_id if respond_to?(:request_creator) && request_creator.respond_to?(:employed_by_id)
        arr << shipper_id if respond_to?(:shipper_id)
      end
    end.compact.uniq
  end

end
