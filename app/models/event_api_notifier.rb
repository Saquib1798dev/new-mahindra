class EventApiNotifier
  require 'net/http'
  require 'net/https'
  require 'open-uri'
  require 'cgi'

  include EventBaseNotifier

  DATA_FIELDS = { "Quote"    => {:root => 'request',  :methods => [:id, :invoice_number]},
                  "Lr"       => {:root => 'lr',       :methods => [:id,:request_id]},
                  "Manifest" => {:root => 'trip',     :methods => [:id, :number]},
                }

  def notify(event, company_role_type)
    if event.is_notifiable
      eventable   = event.eventable
      facilities  = facilities_to_notify(event, company_role_type, OUTBOUND_API)
      companies   = facilities.map{|f| f.company if f.company.outbound_api_url.present?}.compact.uniq if facilities.present?
      if companies.present?
        companies.each do |company|
          if SidekiqWorker.is_worker_active?(InvokeApiWorker)
            Rails.logger.info("▶ Queuing InvokeApiWorker for #{self.class}(#{self.id}) and Company(#{company.id})")
            InvokeApiWorker.perform_async(self.class.name, self.id, company.id, event)
          else
            Rails.logger.info("🔁 Falling back to Delayed Job for invoke_api on #{self.class}(#{self.id}) Company(#{company.id})")
            self.send_later(:invoke_api, company.id, event)
          end
        end
      end
    end
  end

  def invoke_api(c_id, event)
    company = Company.find_by_id(c_id)
    return if company.blank? || company.outbound_api_url.blank?

    Rails.logger.info("Callback: invoke api start for #{company.name} for event #{event.notification_master_record.name} eventable #{event.eventable_type} #{event.eventable_id}")
    http_sender = HttpSender.new(company.outbound_api_url)
    res = http_sender.send(post_method(company), self.send(data_extractor(company), event))
    Rails.logger.info("Callback: invoke api start for #{company.name} for event #{event.notification_master_record.name} eventable #{event.eventable_type} #{event.eventable_id} #{res.try(:code)} #{res.try(:body)}")

    raise ShipxException.new("Callback code: #{res.code} body: #{res.body}", self) if res.present? && raise_exception?(res)
    EventBaseNotifier.create_notification_audit(event, [c_id], OUTBOUND_API)
  end

  def build_xml_data(event)
    eventable = event.eventable
    eventable_class_name = eventable.try(:class).try(:name)
    builder = Nokogiri::XML::Builder.new do |xml|
      xml.event do
        xml.notification_type(event.notification_master_record.try(:name))
        xml.entity do
          xml << eventable.to_xml(:indent => 0, :skip_instruct => true, :only=>{}, :methods=>get_methods(eventable_class_name), :root=>get_root(eventable_class_name))
        end
      end
    end
    builder.to_xml(save_with: Nokogiri::XML::Node::SaveOptions::AS_XML)
  end

  def build_json_data(event)
    xml = build_xml_data(event)
    TranstechHelper.convert_xml_to_json(xml)
  end

  def get_root(class_name)
    DATA_FIELDS[class_name].try(:[], :root) || class_name.try(:underscore) || 'entity_element'
  end

  def get_methods(class_name)
    DATA_FIELDS[class_name].try(:[], :methods).presence || [:id]
  end

  def data_extractor(company)
    json?(company) ? :build_json_data : :build_xml_data
  end

  def post_method(company)
    json?(company) ? :post_json : :post_xml
  end

  def json?(company)
    true
  end

  def raise_exception?(res)
    code = res.try(:code).try(:to_s).try(:strip)
    allowed_codes = ["200"]
    !allowed_codes.include?(code)
  end
end
