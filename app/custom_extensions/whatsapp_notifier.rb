require 'json'
require 'net/http'
require 'uri'
class WhatsappNotifier
  def dealer_app_params
    begin
      _params = YAML.load_file('app/custom_extensions/dealer_app_attributes.yml')
    rescue
      Rails.logger.info("########## Unable to load DealerApp integration (DealerApp-PARAMS) config")
      _params = Hash.new
    end
    dealer_params = _params[:dealer_app]
    dealer_params
  end

  def api_key
    api_key ||= dealer_app_params[:api_key]
    Rails.logger.info("DealerApp: No Authentication token present.") unless api_key.present?
    api_key
  end

  def api_url
    url ||= dealer_app_params[:url]
    Rails.logger.info("DealerApp: No Url specified.") unless url.present?
    url
  end


  def notify_whatsapp_on_part_b_update(params)
    ci = params[:consignment_invoice]
    Rails.logger.info("WhatsappNotifier :: On part B update =>> ci id : #{ci.try(:id)}")
    return unless ci.eway_bill_expiry_date.present?
    lr = ci&.lr
    eway_bill_expiry_changed = ci.eway_bill_expiry_date_was==nil && ci.eway_bill_expiry_date_changed?
    if eway_bill_expiry_changed
      trip = lr&.manifests&.first
      events = trip.present? ? trip.events : lr.events
      return if events.map(&:description).include?("WhatsApp Notification sent through DealerApp")
      generate_pdf_and_send_to_dealer_app(events.last, true)
    end
  end

  def generate_pdf_and_send_to_dealer_app(event, part_b=false)
    shipment = event.try(:eventable)
    #Rails.logger.info("Whatsapp API :: 1 shipment")
    return if shipment.events.map(&:description).include?("WhatsApp Notification sent through DealerApp")
    return if shipment.shipper.try(:eway_bill_process_requirement)=="Part B" && part_b==false
    Rails.logger.info("WhatsappNotifier :: GENERATE PDF Shipment: #{shipment.try(:id)}, event : #{event.try(:id)}")
    if event.eventable_type == "Manifest"
      content = ''
      shipment.lrs.each do |lr|
        content = pdf_line(lr, content)
        content += ' <p style="page-break-before: always"/> '
      end
      if shipment.shipper.try(:eway_bill_process_requirement)=="Part B"
        shipment.generate_barcode
        print_template_name = shipment.eway_bills_details_print_template(shipment.try(:service_provider))
        companies = [shipment.lrs.map(&:original_shipper_id), shipment.lrs.map(&:shipper_id).compact, shipment.service_provider_id].flatten.uniq
	print_xml = shipment.eway_bills_details_print_xml(shipment.try(:creator), :dispatch , :all)
        print_xml = add_current_user_info_to_xml(print_xml, shipment.try(:creator)) if print_xml.present?
        content = PdfHelper.generate_pdf_string(print_template_name, print_xml, companies, shipment.provided_service_option.try(:name), Date.current, content)
        content += ' <p style="page-break-before: always"/> '
      end
      pdf_content = PdfHelper.prepare_pdf(content)
    elsif event.eventable_type=="TransportOrder"
      return unless shipment.manifests.blank?
      print_template_name = shipment.print_template(shipment.service_provider)
      companies = [shipment.original_shipper_id, shipment.shipper_id, shipment.service_provider_id].compact
      print_format_name = nil
      pdf_content = PdfHelper.generate_pdf(print_template_name, shipment.print_xml, companies, shipment.provided_service_name, Date.current, print_format_name)
    end

    file = Tempfile.new(["tempfile", ".pdf"], binmode: true)
    file.write(pdf_content)
    file.rewind

    attachment_params = get_attachment_params(shipment, file)
    Rails.logger.info("Whatsapp API :: Attachment params :: #{attachment_params}")

    if shipment.attachments.present?
      attachment = shipment.attachments.where(document_type: ["Whatsapp Trip Pdf", "Whatsapp Lr Pdf"])
      attachment.map(&:destroy)
    end
    attachment = shipment.attachments.build(attachment_params)
    attachment.save!
    attachment_uri = attachment&.document_url
    attachment_url = get_attachment_url(attachment_uri)

    if attachment_url.present?
      transmit_data(attachment, shipment)
    else
      Rails.logger.info("Unable to generate attachment URL in WhatsappNotifier.")
    end
    # attachment.save_and_create_pod_event
  end

  def transmit_data(attachment, shipment)
    http_client = HTTPClient.new
    url = URI.parse(api_url)
    #http_client.set_header('Authorization', "Bearer #{api_key}")
    #http_client.set_header('Content-Type', 'application/json')
    http_client.ssl_config.verify_mode = OpenSSL::SSL::VERIFY_NONE
    headers = {"Authorization": "Bearer #{api_key}", "Content-Type": "application/json"}
    # request.body = request_shipment_json(shipment, attachment)
    request_body = request_shipment_json(shipment, attachment)
    Rails.logger.info("### DealerApp Whatsapp Api :: Body => #{request_body}") if request_body.present?
    begin
      response = http_client.post(url, request_body, headers)
    rescue => e
      raise ShipxException.new("### DealerApp Whatsapp Api :: Error while requesting DealerApp API :: error => #{e.backtrace}")
    end
    #result = JSON.parse(response.body)
    if response.code.to_i == 200
      result = JSON.parse(response.body)
      create_general_event_for_lrs(shipment)
      Rails.logger.info("### DealerApp Whatsapp Api :: Response Body => #{result}") if result.present?
    else
      Rails.logger.error("### DealerApp Whatsapp Api :: Error => #{response.try(:body)}") if result.present?
    end
  end


  def create_general_event_for_lrs(shipment)
    if(shipment.try(:class).try(:name) == "Manifest")
      shipment.events.create!(eventable_type: "TransportOrder", eventable_id: shipment.id, description: "WhatsApp Notification sent through DealerApp", event_type: Event::GENERAL, event_master_record_id: 20)
    else
      shipment.events.create!(eventable_type: "Manifest", eventable_id: shipment.id, description: "WhatsApp Notification sent through DealerApp", event_type: Event::GENERAL, event_master_record_id: 9)
    end
  end

  def pdf_line(lr, content='')
    print_xml = lr.print_xml
    print_template_name = lr.print_template(lr.service_provider)
    companies = [lr.original_shipper_id, lr.shipper_id, lr.service_provider_id].compact
    content = PdfHelper.generate_pdf_string(print_template_name, lr.print_xml, companies, lr.provided_service_name, Date.current, content)
  end

  private

  def get_attachment_params(shipment, file)
    {
      "document_type" => shipment.try(:class).try(:name) == "Manifest" ? "Whatsapp Trip Pdf" : "Whatsapp Lr Pdf",
      "document" => ActionDispatch::Http::UploadedFile.new(
        tempfile: file,
        filename: "#{shipment.try(:class).try(:name)}_#{shipment.try(:id)}_#{Time.now.to_i}.pdf",
        type: "application/pdf"
      )
    }
  end

  def add_current_user_info_to_xml(print_xml, current_user)
    doc = Nokogiri::XML.parse print_xml
    current_user_node = Nokogiri::XML::Node.new("current-user-info",doc)
    current_user_node << " <user-name>#{current_user&.name}</user-name> <user-mobile>#{current_user&.mobile_number}</user-mobile> <user-email>#{current_user&.email}</user-email> "
    doc.root << current_user_node
    print_xml = doc.to_xml
  end

  def get_attachment_url(attachment_uri)
    URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, attachment_uri).to_s  if attachment_uri.present? &&  ShipxConfig::CURRENT_HOST_NAME_HTTPS.present?
  end

  def request_shipment_json(shipment, attachment)
    # need to give path end point instead of url
    request_json = {}
    request_json[:notificationType] = "DISPATCH"
    request_json[:referenceNumber] = shipment.try(:number)
    request_json[:referenceType] = shipment.try(:class).try(:name)
    request_json[:attachment] = {}
    request_json[:attachment][:attachmentId] = attachment.try(:id)
    request_json[:attachment][:attachmentType] = shipment.try(:class).try(:name) == "Manifest" ? "Manifest" : "Lr"
    request_json[:attachment][:urlEndpoint] = attachment.try(:document).try(:url)
    request_json[:attachment][:contentType] = attachment.try(:document_content_type)
    request_json[:recipientTypes] = ["DRIVER"]
    request_json.to_json
  end
end

