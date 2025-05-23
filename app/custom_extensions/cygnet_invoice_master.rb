class CygnetInvoiceMaster
  attr_accessor :invoice, :cygnet_params, :user, :contract

  def cygnet_params
    return @cygnet_params if @cygnet_params
      begin
        _params = YAML.load_file('app/custom_extensions/cygnet_attributes.yml')
      rescue
        puts("########## Unable to load cygnet_params integration config (Cygnet PARAMS)")
        Rails.logger.info("########## Unable to load cygnet integration (cygnet-PARAMS) config")
        _params = Hash.new
      end
    @cygnet_params = _params
  end

  def sap_params
    return @sap_params if @sap_params
      begin
        _params = YAML.load_file('app/custom_extensions/sap_attributes.yml')
      rescue
        puts("########## Unable to load sap integration config (SAP PARAMS)")
        Rails.logger.info("########## Unable to load sap integration (SAP-PARAMS) config")
        _params = Hash.new
      end
    @sap_params = _params
  end

  def location_names
    return @location_names if @location_names
      begin
        _params = YAML.load_file('app/custom_extensions/cygnet_location_attributes.yml')
      rescue
        puts("########## Unable to load Cygnet integration config (Location PARAMS)")
        Rails.logger.info("########## Unable to load cygnet integration (Location-PARAMS) config")
        _params = Hash.new
      end
    @location_names = _params.try(:[], :location_names)
  end

  def user
    @user ||= User.find_by_login("cygnet_api")
  end

  def authenticate_url
    @authenticate_url ||=cygnet_params["authenticate_url"]
    Rails.logger.warn("cygnet | No URL specified for Authenticate Customer Invoice") unless @authenticate_url.present?
    @authenticate_url.presence || ""
  end

  def submit_url
    @submit_url ||= cygnet_params["submit_url"]
    Rails.logger.warn("cygnet | No URL specified for Customer Invoice") unless @submit_url.present?
    @submit_url.presence || ""
  end

  def cancel_url
    @cancel_url ||= cygnet_params["revise_url"]
    Rails.logger.warn("cygnet | No URL specified for Customer Revise Invoice") unless @cancel_url.present?
    @cancel_url.presence || ""
  end

  def status_url
    @status_url ||= cygnet_params["status_url"]
    Rails.logger.warn("cygnet | No URL specified for Status") unless @status_url.present?
    @status_url.presence || ""
  end

  def user_name
    @user_name ||= cygnet_params["user_name"]
    Rails.logger.warn("cygnet | No User Specified") unless @user_name.present?
    @user_name.presence || ""
  end

  def password
    @password ||= cygnet_params["password"]
    Rails.logger.warn("cygnet | No password Specified") unless @password.present?
    @password.presence || ""
  end

  def auth_header
    @auth_header ||= cygnet_params["auth_header"]
    Rails.logger.warn("cygnet | No auth_header Specified") unless @password.present?
    @auth_header.presence || {}
  end

  def get_auth_token
    Rails.logger.info("cygnet Customer Invoice Authenticate Request: #{authenticate_json} header: #{auth_header}")
    res = HttpSender.new(authenticate_url).post_json(authenticate_json, auth_header)
    response_hash = JSON.parse(res.body).to_h.presence || {}
    _access_token = response_hash["token"]
    token_expiry_in_seconds = response_hash["expiryTimeInMinutes"].try(:to_i) * 60
    ActiveRecord::Base.cache_write(token_expiry_in_seconds, 'cygnet_invoice_access_token', 2, _access_token)
    _access_token
  end

  def authenticate_json
    {
      forceRefresh: false,
      username: user_name,
      password: password
    }.to_json
  end

  def auth_token
    auth_token = ActiveRecord::Base.cache_read('cygnet_invoice_access_token', 2)
    auth_token ||= get_auth_token
  end

  def cygnet_header
    {"auth-token": auth_token}
  end

  def post_invoice(invoice)
    Rails.logger.info("cygnet Customer Invoice #{invoice}")
    @invoice = invoice
    @contract = invoice.contract
    return true if  invoice.blank? ||  invoice.number.blank? || ! invoice.customer.try(:revenue_provision_required?) || Time.parse("15-08-2020").beginning_of_day >=  invoice.invoice_date
    if invoice.e_invoice_status == Invoice::SUBMITTED 
      post_cancel
    elsif invoice.e_invoice_status == Invoice::REQUESTED
      get_status(invoice)
    else
      post_submit
    end
    true
  end

  def get_status(invoice, reference=nil)
    return if  invoice.blank?
    @invoice = invoice
    reference ||= ActiveRecord::Base.cache_read('cygnet_invoice_reference', "2 - #{invoice.id} - #{invoice.number}")
    Rails.logger.info("cygnet Customer Invoice status Request: #{reference}")
    _status_url = status_url + "?referenceId=#{reference}"
    # res = Net::HTTP.start(url.host, url.port, :read_timeout => 500) {|http| http.request(request)}
    res = HttpSender.new(_status_url).get(cygnet_header)
    response_hash = JSON.parse(res.body).to_h.presence || {}
    Rails.logger.info("cygnet Customer Invoice status Response: #{response_hash}")
    if response_hash["status"] == "P"
      number = response_hash["dataReport"].first["eInv"]["ackNumber"]
      qr_code = response_hash["dataReport"].first["eInv"]["qrCode"]
      invoice.update_attributes(e_invoice_status: Invoice::SUBMITTED, e_invoice_number: number, e_invoice_code: qr_code, e_invoice_cancel_expire_date: (Time.now + 24.hours))
      generate_general_event("E-Invoice Submitted with Number: #{number}, Code: #{qr_code}")
      invoice.generate_e_invoice_barcode
      ActiveRecord::Base.cache_delete('cygnet_invoice_reference',  "2 - #{invoice.id} - #{invoice.number}")
    else
      generate_general_event("E-Invoice status request failed")
      invoice.update_attributes(e_invoice_status: Invoice::REJECTED)
    end
  end

  def post_submit
    Rails.logger.info("cygnet Customer Invoice Submit Request: #{submit_json}")
    a = Time.now
    res = HttpSender.new(submit_url).post_json(submit_json, cygnet_header)
    b = Time.at(Time.now - a).utc.strftime "%M:%S"
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    reference = response_hash.try(:[], "referenceId")
    if reference.blank?
      generate_general_event("E-Invoice Post Request Failed")
      invoice.update_attributes(e_invoice_status: Invoice::REJECTED)
      return
    end
    ActiveRecord::Base.cache_write(24.hours.to_i, 'cygnet_invoice_reference', "2 - #{ invoice.id} - #{ invoice.number}", reference)
    invoice.update_attributes(e_invoice_status: "requested")
    if SidekiqWorker.is_worker_active?(CygnetInvoiceMasterGetStatusWorker)
      Rails.logger.info("CygnetInvoiceMaster---post_submit---CygnetInvoiceMasterGetStatusWorker---")
      CygnetInvoiceMasterGetStatusWorker.set(wait: 10.minutes).perform_async(@invoice.id, reference)
    else
      Rails.logger.info("CygnetInvoiceMaster---post_submit---CygnetInvoiceMasterGetStatusWorker---")
      send_later_with_options({run_at: 10.minutes.since}, :get_status, @invoice, reference)
    end
  end

  def post_cancel
    Rails.logger.info("cygnet Customer Invoice Cancel Request: #{cancel_json}")
    a = Time.now
    res = HttpSender.new(cancel_url).post_json(cancel_json, cygnet_header)
    b = Time.at(Time.now - a).utc.strftime "%M:%S"
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    reference = response_hash.try(:[], "referenceId")
    if reference.blank?
      generate_general_event("E-Invoice Cancel Request Failed")
      #invoice.update_attributes(e_invoice_status: Invoice::REJECTED)
      return
    end
    generate_general_event("E-Invoice Cancel Requested with Reference: #{reference}")
    ActiveRecord::Base.cache_write(24.hours.to_i, 'cygnet_invoice_reference', "2 - #{invoice.id} - #{invoice.number}", reference)
    invoice.update_attributes(e_invoice_status: "requested")
    if SidekiqWorker.is_worker_active?(CygnetInvoiceMasterGetStatusWorker)
      Rails.logger.info("CygnetInvoiceMaster---post_cancel---CygnetInvoiceMasterGetStatusWorker---")
      CygnetInvoiceMasterGetStatusWorker.set(wait: 10.minutes).perform_async(@invoice.id, reference)
    else
      Rails.logger.info("CygnetInvoiceMaster---post_cancel---CygnetInvoiceMasterGetStatusWorker---")
      send_later_with_options({run_at: 10.minutes.since}, :get_status, @invoice, reference)
    end
  end

  def generate_general_event(message = "") 
      invoice.events.create!(:creator_id => user&.id,
                            :reported_by => user.try(:name),
                            :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(invoice.class.name, Event::GENERAL).try(:id),
                            :occurred_at => Time.current,
                            :description => message
                            )
  end


  def submit_json
    {
      generateEInvoiceOnly: "Y",
      data: [
        {
          locationGstin: location_gst,
          locationName: location_name,
          returnPeriod: return_period,
          documentNumber: doc_number,
          documentDate: doc_date,    
          billFromGstin: location_gst,
          billFromLegalName: "Mahindra Logistic Limited",
          billFromAddress1: from_address_line1,
          billFromAddress2: from_address_line2,
          billFromCity: bill_from_city,
          billFromStateCode: invoice_from_state,
          billFromPincode: bill_from_pincode,
          dispatchFromGstin: location_gst,
          billToGstin: bill_to_gstin,
          billToLegalme: bill_to_legalme,
          billToAddress1: to_address_line1,
          billToAddress2: to_address_line2,
          billToCity: bill_to_city,
          billToStateCode: invoice_to_state,
          billToPincode: bill_to_pincode,
          shipToGstin: bill_to_gstin,
          shipToLegalName: bill_to_legalme,
          shipToAddress1: to_address_line1,
          shipToAddress2: to_address_line2,
          shipToCity: bill_to_city,
          shipToStateCode: invoice_to_state,
          shipToPincode: bill_to_pincode,
          pos: invoice_from_state,
          documentValue: total_charge,
          reverseCharge: "N",
          claimRefund: "N",
          underIgstAct: "N",
          refundEligibility: "N",
          availProvisionalItc: "N",
          hsn: hsn_code,        
          purpose: "EINV",
          autoPushOrGenerate: "EINV",
          documentType: "INV",
          supplyType: "S",
          transactionType: "B2B",
          taxpayerType: "REG",
          portCode: "",
          items: items,
        }
      ]
    }.to_json
  end

  def items
     invoice.transport_orders.map{ |tr|
      { 
        serialNumber: 1, 
        isService: "Y", 
        hsn: hsn_code, 
        itemDescription: item_name(tr), 
        uqc: "OTH", 
        quantity: "1", 
        rate: tax_rate(tr), 
        pricePerQuantity: without_tax(tr), 
        grossAmount: without_tax(tr), 
        taxableValue: without_tax(tr), 
        igstAmount: igst_amount(tr),
        cgstAmount: cgst_amount(tr), 
        sgstAmount: sgst_amount(tr),
        itemTotal: item_total(tr), 
        taxType: "Taxable"
      }
    }
  end

  def cancel_json
    {
      reason: "DataEntryMistake",
      remarks: "",
      criterias: [
        {
          locationGstin: location_gst,
          locationName: location_name,
          documentNumber: doc_number,
          documentDate: doc_date,
          supplyType: "S",
          billFromGstin: location_gst,
          portCode: ""
        }
      ]
    }.to_json
  end

  def invoice_to
    @invoice_to ||= invoice.try(:customer_address).presence || @contract.try(:invoice_to)
  end

  def invoice_from
    @invoice_from ||= invoice.try(:vendor_address).presence || @contract.try(:invoice_from)
  end

  def invoice_from_state
    @invoice_from_state ||= sap_params[:region_master].try(:values).try(:to_a).detect{ |l| l[:state] == invoice_from.try(:state)}.try(:[], :code).try(:to_s) || "27"
  end

  def invoice_to_state
    @invoice_to_state ||= sap_params[:region_master].detect{ |l, v| v[:state] == invoice_to.try(:state)}.try(:first).try(:to_s) || "27"
  end

  def location_gst
    invoice_from.tin.presence || "27AAFCM2530H1ZO"
  end

  def location_name
    location_names.detect{|l, v| l.to_s == invoice_from.try(:state).try(:upcase)}.try(:last).try(:[], :location_name).presence || location_names[:DEFAULT][:location_name].presence || "MAHINDRA LOGISTICS MAHARASHTRA"
  end

  def return_period
    invoice.invoice_date.try(:strftime, '%m%Y')
  end

  def doc_number
    invoice.number
  end

  def doc_date
    invoice.invoice_date.try(:strftime, '%d-%m-%Y')
  end

  def from_address_line1
    invoice_from.address_line1.presence || ""
  end

  def from_address_line2
    invoice_from.address_line2.presence || ""
  end

  def bill_from_city
    invoice_from.city || "Nagpur"
  end

  def bill_from_pincode
    invoice_from.pin || "440016"
  end

  def bill_to_gstin
    invoice_to.tin || "27AAACM3025E1ZZ" 
  end

  def bill_to_legalme
    invoice_to.name
  end

  def to_address_line1
    invoice_to.address_line1
  end

  def to_address_line2
    invoice_to.address_line2
  end

  def bill_to_city
    invoice_to.city || "Nagpur"
  end

  def bill_to_pincode
    invoice_to.pin || "440016" 
  end

  def total_charge
    invoice.total_charge
  end

  def hsn_code
    @hsn_code ||= invoice.try(:hsn_code).presence || ""
  end

  def item_name(lr)
    return lr.number if lr.is_a?(Lr)
    lr.try(:transport_order_reference)
  end

  def tax_rate(tr)
    tr.tax_rate('freight_charge')
  end

  def without_tax(tr)
    tr.total_charge.to_f - tr.service_tax.to_f
  end

  def igst_amount(tr)
    tr.igst_amount
  end

  def cgst_amount(tr)
    tr.cgst_amount
  end

  def sgst_amount(tr)
    tr.sgst_amount
  end

  def item_total(tr)
    tr.total_charge
  end

end
