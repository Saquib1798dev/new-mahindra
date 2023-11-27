class CleartaxEInvoiceIntegration < ServiceProviderEInvoiceIntegration
  attr_reader :invoice
  class << self
    def e_invoice_params
      @e_invoice_params ||= defined?(E_INVOICE_INTEGRATION_PARAMS) && E_INVOICE_INTEGRATION_PARAMS.try(:[], :cleartax) || {}
    end

    def e_invoice_params_for(company_id)
      company_id.present? && e_invoice_params[company_id.to_s.to_sym] || e_invoice_params
    end

    def submit_url(company_id)
      submit_url = e_invoice_params_for(company_id)[:submit_url]
      Rails.logger.warn("No url specified for vtrans submit") unless submit_url.present?
      submit_url
    end

    def submit_b2c_url(company_id)
      submit_b2c_url = e_invoice_params_for(company_id)[:submit_b2c_url]
      Rails.logger.warn("No url specified for vtrans submit") unless submit_b2c_url.present?
      submit_b2c_url
    end

    def cancel_url(company_id)
      cancel_url = e_invoice_params_for(company_id)[:cancel_url]
      Rails.logger.warn("No url specified for vtrans cancel") unless cancel_url.present?
      cancel_url
    end

    def login_for(company_id)
      login = e_invoice_params_for(company_id)[:login]
      Rails.logger.warn("No login user specified") unless login.present?
      login
    end

    def user_for(company_id)
      _login = login_for(company_id)
      User.where(company_id: company_id, login: _login).first if _login.present?
    end

    def headers_for(company_id, type, gstin=nil, owner_id=nil)
      _headers = e_invoice_params_for(company_id)[:headers]
      Rails.logger.warn("No headers specified for cleartax submit") unless _headers.present?

      headers = {
        "x-cleartax-auth-token" => _headers[:x_cleartax_auth_token],
      }

      headers["gstin"]              = gstin.presence || _headers[:gstin]
      headers["x-cleartax-product"] = _headers[:x_cleartax_product]

      headers
    end

    def upi(company_id)
      upi_val = e_invoice_params_for(company_id)[:upi]
      Rails.logger.warn("No upi specified for cleartax B2C submit") unless upi_val.present?

      upi_val
    end
  end

  def initialize(invoice)
    @invoice = invoice
  end

  def user_mandatory?
    false
  end

  def user
    @user ||= CleartaxEInvoiceIntegration.user_for(invoice.shipx_customer_id)
  end

  # cancel_e_invoice (CleartaxEInvoiceIntegration::Cancel) is not yet implemented for cleartax. 
  # Hence, can't show Cancel E-Invoice icon
  def cancel_allowed?
    false
  end

end

class CleartaxEInvoiceIntegration::Post
  attr_reader :invoice

  def initialize(invoice)
    @invoice = invoice
  end

  def submit
    Rails.logger.info "CleartaxEInvoice #{invoice.try(:id)}: #{display_invoice_type} - submit entry"
    invoice.b2c_invoice? ? b2c_submit : b2b_submit
  end

  def b2b_submit
    _url = CleartaxEInvoiceIntegration.submit_url(shipx_customer_id)
    return unless _url.present?

    seller_details = get_seller_details
    vendor_gst_number = seller_details["vendor_gst_number"]

    headers_val = CleartaxEInvoiceIntegration.headers_for(shipx_customer_id, "b2b", vendor_gst_number)
    
    json = submit_json
    
    Rails.logger.info "CleartaxEInvoice #{invoice.try(:id)}: #{display_invoice_type} - header: #{headers_val}"
    Rails.logger.info "CleartaxEInvoice #{invoice.try(:id)}: #{display_invoice_type} - request: #{json}"

    Rails.logger.info "CleartaxEInvoice #{invoice.try(:id)}: #{display_invoice_type} - Submitting Invoice: #{Time.current}"
    res = HttpSender.new(_url, skip_ssl_verify=false, read_timeout: 300).put_json(json, headers_val)
    Rails.logger.info "CleartaxEInvoice #{invoice.try(:id)}: #{display_invoice_type} - Submitting Invoice response: #{Time.current} #{invoice.try(:id)} #{res.try(:code)} #{res.try(:body)}"

    parse_response(res, "b2b")
  end

  def b2c_submit
    _url = CleartaxEInvoiceIntegration.submit_b2c_url(shipx_customer_id)
    return unless _url.present?

    seller_details = get_seller_details
    vendor_gst_number = seller_details["vendor_gst_number"]

    headers_val = CleartaxEInvoiceIntegration.headers_for(shipx_customer_id, "b2c", vendor_gst_number)

    json = submit_b2c_json

    Rails.logger.info "CleartaxEInvoice #{invoice.try(:id)}: #{display_invoice_type} - header: #{headers_val}"
    Rails.logger.info "CleartaxEInvoice #{invoice.try(:id)}: #{display_invoice_type} - request: #{json}"

    Rails.logger.info "CleartaxEInvoice #{invoice.try(:id)}: #{display_invoice_type} - submitting B2C Invoice: #{Time.current} #{invoice.try(:id)}"
    
    # Possible errors
    # 1. Some exception in the HTTP Post call
    # 2. HTTP Post returned response
    #   - response structure issues (code missing etc)
    #   - response http code is not 200 
    # 3. Valid response
    #   - API error
    #   - API success 
    res = HttpSender.new(_url, skip_ssl_verify=false, read_timeout: 300).post_json(submit_b2c_json, headers_val)
    Rails.logger.info "CleartaxEInvoice #{invoice.try(:id)}: #{display_invoice_type} - submitting B2C Invoice resposne: #{Time.current} #{invoice.try(:id)} #{res.try(:code)} #{res.try(:body)}"

    parse_response(res, "b2c")
  end

  def submit_hash
    seller_details = get_seller_details
    addrs = get_address_lines
    tot_ch = 0.0
    tot_ch = tot_ch + invoice_amount if invoice_amount.present?
    tot_ch = tot_ch + cgst_amount if cgst_amount.present?
    tot_ch = tot_ch + sgst_amount if sgst_amount.present?
    tot_ch = tot_ch + igst_amount if igst_amount.present?
    {
      "transaction": {
        "Version": "1.1",
        "TranDtls": {
          "TaxSch": "GST",
          "SupTyp": invoice_type_code,
          "RegRev": (invoice.gst_reverse_charge? ? "Y" : "N"),
          "EcmGstin": nil,
          "IgstOnIntra": "N"
        },
        "DocDtls": {
          "Typ": doc_type,
          "No": invoice.number.to_s[0..15],
          "Dt": format_date(invoice.invoice_date)
        },
        "SellerDtls": {
          "Gstin": seller_details["vendor_gst_number"],
          "LglNm": invoice.vendor_name.to_s[0..99],
          "TrdNm": invoice.vendor_name.to_s[0..99],
          "Addr1": addrs["SellerDtlsAddr1"],
          "Addr2": addrs["SellerDtlsAddr2"],
          "Loc": invoice.vendor_city.to_s[0..49],
          "Pin": seller_details["vendor_pin"],
          "Stcd": seller_details["vendor_state_code"],
          "Ph": invoice.vendor_address&.phone_number.to_s[0..11],
          "Em": invoice.vendor_address&.primary_user&.email.to_s[0..99]
        },
        "BuyerDtls": {
          "Gstin": billing_gstin,
          "LglNm": invoice.customer_name.to_s[0..99],
          "TrdNm": invoice.customer_name.to_s[0..99],
          "Pos": invoice.customer_state_code,
          "Addr1": addrs["BuyerDtlsAddr1"],
          "Addr2": addrs["BuyerDtlsAddr2"],
          "Loc": invoice.customer_city.to_s[0..99],
          "Pin": invoice.customer_pin.to_s[0..5],
          "Stcd": invoice.customer_state_code,
          "Ph": invoice.customer_address&.phone_number.to_s[0..11],
          "Em": invoice.customer_address&.primary_user&.email.to_s[0..99]
        },
        "ItemList": items,
        "ValDtls": {
          "AssVal": invoice_amount,
          "CgstVal": cgst_amount,
          "SgstVal": sgst_amount,
          "IgstVal": igst_amount,
          "TotInvVal": tot_ch
        }
      }
    }
  end

  def items
    igst_rt = igst_amount > 0 ? invoice.igst_percentage.to_f.round(3) : 0
    cgst_rt = cgst_amount > 0 ? invoice.cgst_percentage.to_f.round(3) : 0
    sgst_rt = sgst_amount > 0 ? (invoice.sgst_percentage.to_f.round(3) + invoice.utgst_percentage.to_f.round(3)) : 0
    gst_rate_per = igst_rt + cgst_rt + sgst_rt

    tot_ch = 0.0
    tot_ch = tot_ch + invoice_amount if invoice_amount.present?
    tot_ch = tot_ch + cgst_amount if cgst_amount.present?
    tot_ch = tot_ch + sgst_amount if sgst_amount.present?
    tot_ch = tot_ch + igst_amount if igst_amount.present?


    entry = { 
      "SlNo": 1, 
      "PrdDesc": get_prod_desc,
      "IsServc": "Y",
      "HsnCd": invoice.invoice_service_code.to_s[0..7],
      "Barcde": nil,
      "Qty": 1,
      "UnitPrice": invoice_amount,
      "TotAmt": invoice_amount,
      "AssAmt": invoice_amount,
      "GstRt": gst_rate_per,
      "IgstAmt": igst_amount,
      "CgstAmt": cgst_amount,
      "SgstAmt": sgst_amount,
      "TotItemVal": tot_ch
    }

    ret_arr = [entry]
  end

  def submit_json
    [submit_hash].to_json
  end

  def submit_b2c_json
    submit_b2c_hash = submit_hash
    submit_b2c_hash[:transaction][:TranDtls][:SupTyp] = "B2C"
    submit_b2c_hash[:transaction][:TranDtls][:RegRev] = "Y"
    submit_b2c_hash[:transaction][:PayDtls] = {}
    submit_b2c_hash[:transaction][:PayDtls][:PayeeUPI] = CleartaxEInvoiceIntegration.upi shipx_customer_id
    submit_b2c_hash.to_json
  end

  def parse_response(res, type = nil)
    message = check_for_exceptions(res)
    return error_response(nil, nil, message) if message.present?
    res_hash = JSON.parse(res.body)
    errors?(res_hash, type) ? error_response(res_hash, type, nil) : success_response(res_hash)
  end

  def check_for_exceptions(res)
    message = ""
    if res.blank? || res.code.blank? || res.body.blank? || res.code.to_s.starts_with?('5')
      message = "Clearatax: E-Invoice upload failed: unable to get response"
      CleartaxEInvoiceIntegration.new(@invoice).create_event(message)
      raise ShipxException.new(message, self)
    end

    if res.code.to_s != "200"
      err_msg = JSON.parse(res&.body)["error_message"]  
      message = "Cleartax: E-Invoice upload failed (#{display_invoice_type}): error - #{err_msg} - #{res&.code}"
      Rails.logger.info "CleartaxEInvoice #{invoice.try(:id)}: #{display_invoice_type} - error: #{message}"
    end
    message

  end

  def errors?(res, type)
    if type == "b2b"
      res[0]['govt_response']['Success'] != "Y"
    else
      res["qr_code"].present? ? false : true
    end
  end

  def error_response(res, type, message = '')

    unless message.present?
      res = type == "b2b" ? res[0]['govt_response']['ErrorDetails'] || {} : res["error"]["errors"] || {}
      err_dtls = res || []
      
      if err_dtls.present?
        err_code = err_dtls.map{|h| h["error_code"] }.join(",")
        err_msg = err_dtls.map{|h| h["error_message"] }.join(",")
      end
        
      irn, qr_code, ack_time = nil, nil, nil

      message = "E-Invoice upload failed - #{err_msg} - #{err_code}"

      if know_errors.any? { |e| message.include?(e) }
        Rails.logger.info "CleartaxEInvoice #{invoice.try(:id)}: #{display_invoice_type} - error: #{message}"
        CleartaxEInvoiceIntegration.new(@invoice).create_event(message)
        raise ShipxException.new(message, self)
      end

    end
    OpenStruct.new(status: Invoice::REJECTED, message: message)
  end

  def know_errors
    ["NIC servers are running slow", "NIC servers are not responding"]
  end

  def success_response(res)
    irn, qr_code, ack_time = invoice.b2c_invoice? ? extract_qr_code_for_b2c(res) : extract_irn_details(res[0]['govt_response'])
    message = "E-Invoice (#{display_invoice_type}) successfully generated"
    OpenStruct.new(status: Invoice::SUBMITTED, message: message, number: irn, qr_code: qr_code, cancel_expire_date: ack_time.present? ? ack_time + 24.hours : Time.now)
  end

  def extract_irn_details(res)
    irn = res['Irn']
    qr_code_str = res["SignedQRCode"]
    qr_code = TranstechHelper.generate_qr_base64(qr_code_str, size=35)
    ack_time_str = res["AckDt"]
    ack_time = ack_time_str.present? && Time.zone.parse(ack_time_str) || Time.current
    [irn, qr_code, ack_time]
  end

  def extract_qr_code_for_b2c(res)
    qr_code = res["qr_code"]
    qr_code.to_s.gsub!(/data:image\/[a-z]{2,4};base64,/, "") if qr_code.to_s.starts_with?("data")
    [nil, qr_code, nil]
  end

  def shipx_customer_id
    invoice.try(:shipx_customer_id)
  end

  def invoice_type_code
    invoice.invoice_transaction_type
  end

  def billing_gstin
    (invoice.b2c_invoice? ? "" :  invoice.customer_gst_number).upcase
  end

  def format_date(date)
    date.present? && date.strftime("%d/%m/%Y") || ""
  end

  def igst_amount
    (invoice.igst_amount.to_f.round(2)).abs
  end

  def cgst_amount
    (invoice.cgst_amount.to_f.round(2)).abs
  end

  def sgst_amount
    (invoice.sgst_amount.to_f.round(2) + invoice.utgst_amount.to_f.round(2)).abs
  end

  def non_gst_tax_amount
    return @non_gst_tax_amount if @non_gst_tax_amount.present?
    @non_gst_tax_amount = invoice.service_tax.to_f.round(2) - (igst_amount + cgst_amount + sgst_amount)
    @non_gst_tax_amount = 0.0 if @non_gst_tax_amount < 1.0
    @non_gst_tax_amount
  end

  def non_gst_tax_percentage
    return 0.0 if non_gst_tax_amount <= 0 || invoice_amount <= 0
    (non_gst_tax_amount / invoice_amount).round(2)
  end

  def total_charge
    (invoice.total_charge.to_f.round(2)).abs
  end


  def invoice_amount
    # (invoice.total_invoice_amount.to_f.round(2)).abs
    (invoice_amount_from_txos).abs
  end


  # We are sending invoices to Oracle broken down by TransportOrder.
  # To keep the invoice amounts consistent, we are submitting eInvoice also for same amount. (ie, summed up by TransportOrder)
  def invoice_amount_from_txos
    total = 0.0
    return total if !invoice.transport_orders.present?
    invoice.transport_orders.each do |txo|
      total = total + txo.total_charge_minus_tax.round(2)
    end
    total
  end


  def service_name
    desc = invoice.invoice_service_description
    desc = [invoice.invoice_service_name, invoice.invoice_service_option].select(&:present?).join("-") if desc.blank?
    desc
  end

  def is_production?
    Rails.env.production?
  end

  def get_address_lines
    vendor_address_line1 = (invoice.vendor_address_line1.presence || invoice.vendor_city).to_s.ljust(3, "-")
    vendor_address_line2 = invoice.vendor_address_line2.to_s.ljust(3, '-')
    customer_address_line1 = (invoice.customer_address_line1 || invoice.customer_city).to_s.ljust(3, '-')
    customer_address_line2 = invoice.customer_address_line2.to_s.ljust(3, '-')

    vendor_address_line1 = limit_bytesize(vendor_address_line1,99)
    vendor_address_line2 = limit_bytesize(vendor_address_line2,99)
    customer_address_line1 = limit_bytesize(customer_address_line1,99)
    customer_address_line2 = limit_bytesize(customer_address_line2,99)

    {
      "SellerDtlsAddr1" => vendor_address_line1,
      "SellerDtlsAddr2" => vendor_address_line2,
      "BuyerDtlsAddr1" => customer_address_line1,
      "BuyerDtlsAddr2" => customer_address_line2
    }
  end

 
  # Truncates the input string to the specified # of bytes. 
  # This method is needed to handle special chars in the input string - in such cases, str.bytesize>str.size 
  def limit_bytesize(str, max_bytesize)
    return str unless str.bytesize > max_bytesize

    # find the minimum index that exceeds the bytesize, then subtract 1
    just_over = (0...str.size).bsearch { |l| str[0..l].bytesize > max_bytesize }
    str[0..(just_over - 1)]
  end


  def get_seller_details
    vendor_state_code = @invoice.vendor_state_code
    if is_production?
      get_seller_details_production 
    else 
      get_seller_details_testing[vendor_state_code].presence || get_seller_details_production
    end
  end

  def get_seller_details_production
    {
      "vendor_gst_number" => invoice.vendor_gst_number,
      "vendor_pin" => invoice.vendor_pin.to_s[0..5],
      "vendor_state_code" => invoice.vendor_state_code
    }
  end

  def get_seller_details_testing
    {
      "29" => { "vendor_gst_number" => "29AAFCD5862R000", "vendor_pin" => "577526", "vendor_state_code" => "29", "vendor_state_name" =>  "Karnataka" },
      "35" => { "vendor_gst_number" => "35AAFCD5862R010", "vendor_pin" => "744101", "vendor_state_code" => "35", "vendor_state_name" => "ANDAMAN AND NICOBAR ISLANDS" },
      "37" => { "vendor_gst_number" => "37AAFCD5862R011", "vendor_pin" => "515001", "vendor_state_code" => "37", "vendor_state_name" => "ANDHRA PRADESH" },
      "18" => { "vendor_gst_number" => "18AAFCD5862R020", "vendor_pin" => "788701", "vendor_state_code" => "18", "vendor_state_name" => "ASSAM" },
      "10" => { "vendor_gst_number" => "10AAFCD5862R019", "vendor_pin" => "851216", "vendor_state_code" => "10", "vendor_state_name" => "BIHAR" },
      "07" => { "vendor_gst_number" => "07AAFCD5862R007", "vendor_pin" => "110000", "vendor_state_code" => "07", "vendor_state_name" => "DELHI" },
      "24" => { "vendor_gst_number" => "24AAFCD5862R005", "vendor_pin" => "380058", "vendor_state_code" => "24", "vendor_state_name" => "GUJARAT" },
      "06" => { "vendor_gst_number" => "06AAFCD5862R017", "vendor_pin" => "133202", "vendor_state_code" => "06", "vendor_state_name" => "HARYANA" },
      "01" => { "vendor_gst_number" => "01AAFCD5862R015", "vendor_pin" => "193502", "vendor_state_code" => "01", "vendor_state_name" => "JAMMU AND KASHMIR" },
      "27" => { "vendor_gst_number" => "27AAFCD5862R013", "vendor_pin" => "431202", "vendor_state_code" => "27", "vendor_state_name" => "MAHARASHTRA" },
      "03" => { "vendor_gst_number" => "03AAFCD5862R016", "vendor_pin" => "147203", "vendor_state_code" => "03", "vendor_state_name" => "PUNJAB" },
      "33" => { "vendor_gst_number" => "33AAFCD5862R009", "vendor_pin" => "600002", "vendor_state_code" => "33", "vendor_state_name" => "TAMIL NADU" },
      "36" => { "vendor_gst_number" => "36AAFCD5862R014", "vendor_pin" => "500012", "vendor_state_code" => "36", "vendor_state_name" => "TELANGANA" },
      "09" => { "vendor_gst_number" => "09AAFCD5862R006", "vendor_pin" => "282001", "vendor_state_code" => "09", "vendor_state_name" => "UTTAR PRADESH" },
      "13" => { "vendor_gst_number" => "13AAFCD5862R008", "vendor_pin" => "798614", "vendor_state_code" => "13", "vendor_state_name" => "Nagaland" },
      "08" => { "vendor_gst_number" => "08AAFCD5862R018", "vendor_pin" => "305001", "vendor_state_code" => "08", "vendor_state_name" => "Rajasthan" },
      "05" => { "vendor_gst_number" => "05AAFCD5862R012", "vendor_pin" => "263601", "vendor_state_code" => "05", "vendor_state_name" => "Uttarakhand" },
      "04" => { "vendor_gst_number" => "04AAFCD5862R021", "vendor_pin" => "140119", "vendor_state_code" => "04", "vendor_state_name" => "Chandigarh" },    
    }
  end

  def is_credit_note?
    invoice.invoice_type == Invoice::INVOICE_TYPE_NEGATIVE_NOTE
  end

  def get_prod_desc
    (service_name.presence || invoice.transport_orders.map(&:number).compact.join(" ")).to_s[0..299] 
  end

  def display_invoice_type
    is_credit_note? ? "Credit Note" : invoice.invoice_transaction_type
  end

  def doc_type
     is_credit_note? ? "CRN" : "INV"
  end

end

class CleartaxEInvoiceIntegration::Cancel
  attr_reader :invoice
  CANCEL_REASON_DUPLICATE = 'Duplicate'
  CANCEL_REASON_DATA_ENTRY = 'Data Entry Mistake'
  CANCEL_REASON_MAP = { CANCEL_REASON_DUPLICATE: 1, CANCEL_REASON_DATA_ENTRY: 2 }

  def initialize(invoice)
    @invoice = invoice
  end

  def cancel
    raise ShipxException.new("ClearTax eInvoice: Invoice cancel option not available")
  end
end

