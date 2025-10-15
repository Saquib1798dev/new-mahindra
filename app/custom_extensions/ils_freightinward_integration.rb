require 'uri'
require 'json'
require 'net/http'
require 'open-uri'
require 'base64'

class IlsFreightinwardIntegration
  attr_accessor :sap_params

  def sap_params
    return @sap_params if @sap_params

    begin
      _params = YAML.load_file('app/custom_extensions/ils_integration_params.yml')
    rescue
      Rails.logger.info("##########IlsFreightinwardIntegration: Unable to load IlsFreightinwardIntegration sap integration (SAP-PARAMS) config")
      _params = {}
    end

    @sap_params = _params
  end
  
	def submit_invoice_to_ils(event)
		Rails.logger.info("IlsFreightinwardIntegration: Inside submit_invoice_to_ils")
    begin
      Rails.logger.info "IlsFreightinwardIntegration: event: #{event&.inspect}"
      Rails.logger.info "IlsFreightinwardIntegration: event_type: #{event&.event_type}"
      event = event&.presence
      invoice = event&.eventable
      request_json = generate_invoice_json(invoice)
      Rails.logger.info "IlsFreightinwardIntegration: request_json: #{request_json || "{}"}"
      sap_response = send_request_to_sap(request_json || "{}")
      Rails.logger.info "IlsFreightinwardIntegration: sap_response: #{sap_response || "{}"}"
      handle_sap_response(sap_response)
    end
	end

private

  def generate_invoice_json(invoice)
    if invoice&.transport_orders.select { |order| order.is_a?(TripOrder) }.present?
      manifest = invoice&.transport_orders.select { |order| order.is_a?(TripOrder) }&.last
      Rails.logger.info("IlsFreightinwardIntegration: Inside TripOrder")
      @lrs = manifest&.lrs
    elsif  invoice&.transport_orders.select { |order| order.is_a?(Lr) }.present?
      Rails.logger.info("IlsFreightinwardIntegration: Inside Lr")
      @lrs = invoice&.transport_orders.select { |order| order.is_a?(Lr) }
    elsif invoice&.transport_orders.select { |order| order.is_a?(Manifest) }.present?
      Rails.logger.info("IlsFreightinwardIntegration: Inside Manifest")
      manifest = invoice&.transport_orders.select { |order| order.is_a?(Manifest) }&.last
      @lrs = manifest&.lrs
    elsif invoice&.transport_orders.select { |order| order.is_a?(Challan) }.present?
      Rails.logger.info("IlsFreightinwardIntegration: Inside Challan")
      manifest = invoice&.transport_orders.select { |order| order.is_a?(Challan) }&.last&.requestable
      @lrs = manifest&.lrs
    end
    customer_ref_number = invoice.transport_orders.map { |t| t.invoice&.customer_ref_number }.reject { |v| v.blank? }.uniq
    @lrs = customer_ref_number.present? && customer_ref_number&.count == 1 ? [@lrs.first].compact : @lrs
    
    Rails.logger.info("IlsFreightinwardIntegration: inside generate_invoice_json method lrs:  #{@lrs&.inspect}")

    records = @lrs.map do |lr|
      {
        "LR_Number" => fetch_lr_number(invoice,lr),
        # "Dispatch_Consignment_No" => lr&.manifests&.last&.number,
        "Dispatch_Consignment_No" => invoice&.customer_ref_number,
        "Consignee_Code" => lr&.consignee_company&.code,
        "Vendor_Invoice_Number" => lr&.invoice&.number || "" , ###cust_invoice_number
        "Invoice_Date" => lr&.invoice&.invoice_date&.strftime("%Y-%m-%d") || "" ,

        "Total_Recievable" => lr&.invoice&.total_invoice_amount.to_s || "", ##cust_invoice_number
        "Freight_Charge" => lr&.invoice&.freight_charge  || "",
        "Tax_Amount" => lr&.service_tax&.to_f  || "",
        #### Charges
        "Misellaneous_Charge" => lr&.invoice&.charges&.dig("miscellaneous_charge", :amount) || "",## Collection charge in excel
        "GDS_charges_Veh" => lr&.invoice&.charges&.dig("miscellaneous_charge", :amount) || "",
        "Delayed_del_chrg_day" => lr&.invoice&.charges&.dig("miscellaneous_charge", :amount) || "",
        "Delivery_charges" => lr&.invoice&.charges&.dig("delivery_charge", :amount) || "", ##done
        "Detention_Charge" => lr&.invoice&.charges&.dig("detention_charge", :amount) || "", ##done
        "Storage_Godwn_charge" => lr&.invoice&.charges&.dig("storage_charge", :amount) || "", ##done
        "Loading_charge" => lr&.invoice&.charges&.dig("loading_charge", :amount) || "", ##done
        "Statistical_LR_charg" => lr&.invoice&.charges&.dig("statistical_charge", :amount) || "", ##STATISTICAL_CHARGE in excel
        "Unloading_Charge" => lr&.invoice&.charges&.dig("unloading_charge", :amount) || "", ## done

        #### Attachments
        "Attachment1" => convert_pdf_to_base64(invoice_attachment(lr)) || "",
        "Attachment2" => convert_pdf_to_base64(pod_attachment(lr))  || ""
      }
    end
    Rails.logger.info("IlsFreightinwardIntegration: generate_invoice_json #{records}")
    Rails.logger.info("IlsFreightinwardIntegration: invoice_attachment1 path: #{invoice_attachment(lr)}")
    Rails.logger.info("IlsFreightinwardIntegration: invoice_attachment2 path: #{invoice_attachment(lr)}")
    {
      "root" => {
        "records" => records
      }
    }
  end

  def fetch_lr_number(invoice,lr)
    customer_ref_number = invoice.transport_orders.map { |t| t.invoice&.customer_ref_number }.reject { |v| v.blank? }.uniq
    if invoice&.transport_orders.select { |order| order.is_a?(Lr) }&.count == 1
      Rails.logger.info("IlsFreightinwardIntegration: Inside single trip for one invoice :#{invoice&.inspect}, lr :#{lr&.inspect}")
      return lr&.number || ""
    elsif invoice&.transport_orders.select { |order| order.is_a?(Lr) }&.count > 1 && customer_ref_number > 1
      Rails.logger.info("IlsFreightinwardIntfegration: Inside elsif loop multiple trip for one invoice: #{invoice&.inspect}, lr: #{lr&.inspect}")
      return invoice&.transport_orders&.first&.number || ""
    else
      Rails.logger.info("IlsFreightinwardIntegration: Inside else loop invoice :#{invoice&.inspect}, lr :#{lr&.inspect}")
      return lr&.number || ""
    end
    # if invoice&.transport_orders.select { |order| order.is_a?(Lr) }&.count == 1
    #   Rails.logger.info("IlsFreightinwardIntegration: Inside single trip for one invoice")
    #   return ""
    # else
    #   Rails.logger.info("IlsFreightinwardIntegration: Inside multiple trip for one invoice")
    #   return lr&.number
    # end
  end

  def invoice_attachment(lr)
    begin
      attachment = lr&.invoice&.attachments&.where(attachable_type: "Invoice")&.last
      return unless attachment&.document&.path

      actual_file_path = Rails.root.join("public/system", attachment.document.path.gsub(%r{^.*attachments}, "attachments"))
      Rails.logger.info("IlsFreightinwardIntegration: Invoice attachment URL: #{actual_file_path}")

      return actual_file_path if File.exist?(actual_file_path)
    rescue => e
      Rails.logger.error("IlsFreightinwardIntegration: Error fetching invoice attachment: #{e.message}")
      return nil
    end
  end

  def pod_attachment(lr)
    begin
      attachment = lr&.attachments&.where(document_type: "EPOD")&.last
      return unless attachment&.document&.path

      actual_file_path = Rails.root.join("public/system", attachment.document.path.gsub(%r{^.*attachments}, "attachments"))
      Rails.logger.info("IlsFreightinwardIntegration: POD attachment path: #{actual_file_path}")

      return actual_file_path if File.exist?(actual_file_path)
    rescue => e
      Rails.logger.error("IlsFreightinwardIntegration: Error fetching POD attachment: #{e.message}")
      return nil
    end
  end

  def convert_pdf_to_base64(url)
    begin
      return nil if url.blank?
      file_content = open(url).read
      base64_encoded = Base64.strict_encode64(file_content)
      Rails.logger.info("IlsFreightinwardIntegration: Base64 PDF size: #{base64_encoded} bytes")
      return base64_encoded
    rescue OpenURI::HTTPError => e
      Rails.logger.error("IlsFreightinwardIntegration: HTTP error while downloading PDF: #{e.message}")
      return nil
    rescue => e
      Rails.logger.error("IlsFreightinwardIntegration: Error converting PDF to Base64: #{e.message}")
      return nil
    end
  end

  def send_request_to_sap(ils_request_json)
    if Rails.env.development? or Rails.env.testing?
      Rails.logger.info "IlsFreightinwardIntegration: Request ENV testing: #{sap_params&.inspect}"
      @sap_url = URI.parse(sap_params[:ils_freight_inward]["testing"][:sap_url])
      @username = sap_params[:ils_freight_inward]["testing"][:sap_user_name]
      @password = sap_params[:ils_freight_inward]["testing"][:sap_password]
    else
      Rails.logger.info "IlsFreightinwardIntegration: Request ENV production #{sap_params&.inspect}"
      @sap_url = URI.parse(sap_params[:ils_freight_inward]["production"][:sap_url])
      @username = sap_params[:ils_freight_inward]["production"][:sap_user_name]
      @password = sap_params[:ils_freight_inward]["production"][:sap_password]
    end
    http_sap = Net::HTTP.new(@sap_url.host, @sap_url.port)
    http_sap.use_ssl = true
    http_sap.read_timeout = 10
    request_sap = Net::HTTP::Post.new(@sap_url)
    request_sap.basic_auth(@username, @password)
    request_sap["Content-Type"] = "application/json"
    request_sap.body = ils_request_json.to_json
    Rails.logger.info "IlsFreightinwardIntegration: Request body to SAP : #{request_sap&.body}"
    http_sap.request(request_sap)
  end

  def handle_sap_response(response)
    parsed_sap_response = JSON.parse(response&.body || "{}")
    Rails.logger.info "IlsFreightinwardIntegration: SAP API Response: #{parsed_sap_response}"
    if response.is_a?(Net::HTTPSuccess) || response.code == "200"
      Rails.logger.error "IlsFreightinwardIntegration: Success response from SAP: #{response&.body}"
    else
      Rails.logger.error "IlsFreightinwardIntegration: Error making request to SAP: #{response&.body}"
      # send_error_email(parsed_sap_response)
    end
  end

  def send_error_email(response_body)
    users = sap_params[:ils_freight_inward][:email_ids]
    Rails.logger.error "IlsFreightinwardIntegration: email ids: #{users}"
    if SidekiqWorker.is_worker_active?(IlsFreightinwardWorker)
      Rails.logger.info("IlsFreightinwardIntegration: IlsAttachmentsEmailWorker---")
      IlsFreightinwardWorker.perform_async(users, response_body)
    else
      Rails.logger.info("IlsFreightinwardIntegration: -delayed-job---")
      # NotificationMailer.delay.ils_freightinward_email(users, response_body)
      NotificationMailer.ils_freightinward_email(users, response_body).deliver_later(queue: :addnl)
    end
    Rails.logger.error "IlsFreightinwardIntegration: Sending error email with response: #{response_body}"
  end
end