class FTLabsInvoiceNotifier

  def ftlabs_params
    @ftlabs_params ||= defined?(GPS_INTEGRATION_PARAMS) && GPS_INTEGRATION_PARAMS.try(:[], :ftlabs) || {}
  end

  def post_url
    post_url = ftlabs_params[:invoice_create_url]
    Rails.logger.warn("FTLABS: No url specified for invoice submit") unless post_url.present?
    post_url
  end

  def get_details_and_post_on_invoice_submit(inv)
    Challan.transaction do
      invoice_details =  {"invoice" => 
                          {"invoice-number" => inv.number, "shipper-id" => inv.customer_id, "shipper-code" => inv.customer.try(:code), "shipper-name" => inv.customer.try(:name), 
                           "transporter-id" => inv.vendor_id, "transporter-code" => inv.vendor.try(:code), "transporter-name" => inv.vendor.try(:code)}}

      invoice_details["lrs"] = lr_details(inv)
      # invoice_details_json = invoice_details.to_json
      # invoice_details_json
      invoice_details
    end
  end

  def lr_details(inv)
    return if inv.blank?
    lr_details = []
    inv.transport_orders.compact.each do |lr|
      lr_details << {"lr" => { "id" => lr.id, "number" => lr.number, "total-lr-charges" => lr.total_charge}}
    end
    lr_details
  end

  def notify_invoice_submit(event)
   inv = event.eventable
   op_json = get_details_and_post_on_invoice_submit(inv) if inv.present? && inv.is_a?(Invoice)
   transmit_data(op_json, inv)
  end

  def transmit_data(json=nil, inv)
  	dispatch_url = 'http://secure.traansport.com/traansportRest/createInvoice'
  	return if dispatch_url.blank?

  	Rails.logger.info "FTLabs: Sending Invoice details on submit: #{Time.current}, InvoiceID - #{inv.try(:id)}"
  	res = HttpSender.new(dispatch_url, nil).post_json(json)
  	Rails.logger.info "FTLabs: Input: #{Time.current} #{res.try(:code)} #{res.try(:body)}"

  	raise ShipxException.new("FTLabs: Cannot login to error message: #{res.message}", self) if !res.present? || res.try(:code).to_s.strip != '200'
  end

  def raise_exception?
    @http_status != "200" || !success?
  end
end