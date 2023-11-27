class VelocisEInvoiceIntegration < ServiceProviderEInvoiceIntegration
  attr_reader :invoice
  class << self
    def e_invoice_params
      @e_invoice_params ||= defined?(E_INVOICE_INTEGRATION_PARAMS) && E_INVOICE_INTEGRATION_PARAMS.try(:[], :velocis) || {}
    end

    def e_invoice_params_for(company_id)
      company_id.present? && e_invoice_params[company_id.to_s.to_sym] || e_invoice_params
    end

    def submit_url(company_id)
      submit_url = e_invoice_params_for(company_id)[:submit_url]
      Rails.logger.warn("No url specified for velocis submit") unless submit_url.present?
      submit_url
    end

    def submit_b2c_url(company_id)
      submit_b2c_url = e_invoice_params_for(company_id)[:submit_b2c_url]
      Rails.logger.warn("No url specified for velocis submit") unless submit_b2c_url.present?
      submit_b2c_url
    end

    def cancel_url(company_id)
      cancel_url = e_invoice_params_for(company_id)[:cancel_url]
      Rails.logger.warn("No url specified for velocis cancel") unless cancel_url.present?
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
  end

  def initialize(invoice)
    @invoice = invoice
  end

  def user_mandatory?
    false
  end

  def user
    @user ||= VelocisEInvoiceIntegration.user_for(invoice.shipx_customer_id)
  end
end

class VelocisEInvoiceIntegration::Post
  attr_reader :invoice

  def initialize(invoice)
    @invoice = invoice
  end

  def submit
    invoice.b2c_invoice? ? b2c_submit : b2b_submit
  end

  def b2b_submit
    _url = VelocisEInvoiceIntegration.submit_url(shipx_customer_id)
    return unless _url.present?

    Rails.logger.info "Velocis eInvoice: submitting Invoice: #{Time.current} #{invoice.try(:id)}"
    res = HttpSender.new(_url, skip_ssl_verify=false, read_timeout: 300).post_json(submit_json)
    Rails.logger.info "Velocis eInvoice: submitting Invoice response: #{Time.current} #{invoice.try(:id)} #{res.try(:code)} #{res.try(:body)}"

    parse_response(res)
  end

  def b2c_submit
    _url = VelocisEInvoiceIntegration.submit_b2c_url(shipx_customer_id)
    return unless _url.present?

    Rails.logger.info "Velocis eInvoice: submitting B2C Invoice: #{Time.current} #{invoice.try(:id)}"
    res = HttpSender.new(_url, skip_ssl_verify=false, read_timeout: 300).post_json(submit_b2c_json)
    Rails.logger.info "Velocis eInvoice: submitting B2C Invoice resposne: #{Time.current} #{invoice.try(:id)} #{res.try(:code)} #{res.try(:body)}"
    parse_response(res)
  end

  def submit_hash
    {
      "supplier_GSTIN": invoice.vendor_gst_number,
      "supplier_Legal_Name": invoice.vendor_name.to_s[0..99],
      "supplier_trading_name": invoice.vendor_name.to_s[0..99],
      "supplier_City": invoice.vendor_city.to_s[0..49],
      "supplier_Address1": invoice.vendor_address_line1.to_s[0..99],
      "supplier_Address2": invoice.vendor_address_line2.to_s[0..99],
      "supplier_State": invoice.vendor_state_code,
      "supplier_Pincode": invoice.vendor_pin.to_s[0..5],
      "supplier_Phone": invoice.vendor_address&.phone_number.to_s[0..11],
      "supplier_Email": invoice.vendor_address&.primary_user&.email.to_s[0..99],
      "inv":[
         {
            "transaction_details":{
               "transactionMode": "REG",
               "invoice_type_code": invoice_type_code,
               "reversecharge": (invoice.gst_reverse_charge? ? "Y" : "N"),
               "ecom_GSTIN": "",
               "IgstOnIntra": "N"
            },
            "document_details":{
               "invoice_subtype_code": "INV",
               "invoiceNum": invoice.number.to_s[0..15],
               "invoiceDate": format_date(invoice.invoice_date),
               "transaction_id": invoice.id.to_s[0..39],
               "plant": plant,
               "custom":""
            },
            "extra_Information":{
              "invoice_Period_Start_Date": format_date(billing_dates[0]),
              "invoice_Period_End_Date": format_date(billing_dates[1])
            },
            "billing_Information":{
              "billing_Name": invoice.customer_name.to_s[0..99],
              "billing_trade_name": invoice.customer_name.to_s[0..99],
              "billing_GSTIN": billing_gstin,
              "billing_POS": invoice.customer_state_code,
              "billing_City": invoice.customer_city.to_s[0..99],
              "billing_State": invoice.customer_state_code,
              "billing_Address1": invoice.customer_address_line1.to_s[0..99],
              "billing_Address2": invoice.customer_address_line2.to_s[0..99],
              "billing_Pincode": invoice.customer_pin.to_s[0..5],
              "billing_Phone": invoice.customer_address&.phone_number.to_s[0..11],
              "billing_Email": invoice.customer_address&.primary_user&.email.to_s[0..99]
            },
            "document_Total":{
              "roundoff": 0.0,
              "total_assVal": invoice_amount,
              "total_Invoice_Value": total_charge,
              "igstvalue": igst_amount,
              "cgstvalue": cgst_amount,
              "sgstvalue": sgst_amount,
              "cessvalue": non_gst_tax_amount,
              "stateCessValue": 0,
              "val_for_cur": 0,
              "Discount": 0,
              "OthChrg": 0
            },
            "items":[
               {
                  "slno": 1,
                  "item_Description": service_name.to_s[0..299],
                  "service": "Y",
                  "hsn_code": invoice.invoice_service_code.to_s[0..7],
                  "rate": invoice_amount,
                  "grossAmount": invoice_amount,
                  "discountAmount": 0,
                  "assesseebleValue": invoice_amount,
                  "igst_rt": igst_amount > 0 ? invoice.igst_percentage.to_f.round(3) : 0,
                  "cgst_rt": cgst_amount > 0 ? invoice.cgst_percentage.to_f.round(3) : 0,
                  "sgst_rt": sgst_amount > 0 ? (invoice.sgst_percentage.to_f.round(3) + invoice.utgst_percentage.to_f.round(3)) : 0,
                  "cess_rt": non_gst_tax_percentage,
                  "iamt": igst_amount,
                  "camt": cgst_amount,
                  "samt": sgst_amount,
                  "csamt": non_gst_tax_amount,
                  "cessnonadval": 0,
                  "state_cess": 0,
                  "stateCessAmt": 0,
                  "otherCharges": 0,
                  "itemTotal": total_charge,
                  "origin_Country": "IN"
               }
            ]
         }
      ]
    }
  end

  def submit_json
    submit_hash.to_json
  end

  def submit_b2c_json
    submit_b2c_hash = submit_hash
    submit_b2c_hash[:inv].each{|i| i.remove!(:extra_Information)}
    submit_b2c_hash.to_json
  end

  def parse_response(res)
    check_for_exceptions(res)
    res_hash = JSON.parse(res.body)
    errors?(res_hash) ? error_response(res_hash) : success_response(res_hash)
  end

  def check_for_exceptions(res)
    raise ShipxException.new("Velocis eInvoice: unable to get response", self) if res.blank? || res.code.blank? || res.body.blank?
    raise ShipxException.new("Velocis eInvoice: system error #{res.code} #{res.body}", self) if res.code.to_s != "200"
  end

  def errors?(res)
    res["STATUS_CODE"] != "1"
  end

  def error_response(res)
    status = res["STATUS"]
    res = res["RESPONSE"] || {}
    err_dtls = [res["ErrorDetails"]].flatten.compact || []
    if err_dtls.present?
      err_code = err_dtls.map{|h| h["ErrorCode"] }.join(",")
      err_msg = err_dtls.map{|h| h["ErrorMessage"] }.join(",")
    elsif res.present?
      # In a particular case, api throw error in response instead of ErrorDetails.
      # "STATUS_CODE"=>0,"RESPONSE"=>{"InfoDtls"=>"", "UPI_QR_code"=>"UPI not define in master for the provided GSTIN 09AAACT5540K2Z4 and plant SL"},
      # Since we don't know how such errors may come. Just stringfying response and setting as err_msg.
      err_msg = res.to_s
    end
      
    irn, qr_code, ack_time = nil, nil, nil

    case err_msg
    when "IRN Already Generated"
      info_desc = res["InfoDtls"].try(:first).try(:[], "Desc") || {}
      irn, qr_code, ack_time = extract_irn_details(info_desc)
    when "Duplicate invoice for a Gstin and Financial Period"
      info_desc = res["InfoDtls"].try(:first).try(:[], "Desc") || {}
      irn, qr_code, ack_time = extract_qr_code_for_b2c(info_desc)
    end

    if irn.present?
      message = "IRN Already generated. Updating invoice"
      OpenStruct.new(status: Invoice::SUBMITTED, message: message, number: irn, qr_code: qr_code, cancel_expire_date: ack_time + 24.hours)
    elsif qr_code.present?
      message = "QR code was already generated. Updating Invoice"
      OpenStruct.new(status: Invoice::SUBMITTED, message: message, number: nil, qr_code: qr_code, cancel_expire_date: nil)
    else
      message = "E-Invoice upload failed - #{err_msg} - #{err_code} - #{status}"
      OpenStruct.new(status: Invoice::REJECTED, message: message)
    end
  end

  def success_response(res)
    res = res["RESPONSE"] || {}
    irn, qr_code, ack_time = invoice.b2c_invoice? ? extract_qr_code_for_b2c(res) : extract_irn_details(res)
    message = "E-Invoice (#{invoice.invoice_transaction_type}) successfully generated"
    OpenStruct.new(status: Invoice::SUBMITTED, message: message, number: irn, qr_code: qr_code, cancel_expire_date: ack_time.present? ? ack_time + 24.hours : Time.now)
  end

  def extract_irn_details(res)
    irn = res["Irn"]
    qr_code_str = res["SignedQRCode"]
    qr_code = TranstechHelper.generate_qr_base64(qr_code_str, size=35)
    ack_time_str = res["AckDt"]
    ack_time = ack_time_str.present? && Time.zone.parse(ack_time_str) || Time.current
    [irn, qr_code, ack_time]
  end

  def extract_qr_code_for_b2c(res)
    qr_code = res["UPI_QR_code"]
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
    invoice.b2c_invoice? ? "URP" :  invoice.customer_gst_number
  end

  def plant
    invoice.b2c_invoice? ? "" : invoice.vendor_facility_code.to_s[0..39]
  end

  def format_date(date)
    date.present? && date.strftime("%d-%m-%Y") || ""
  end

  def billing_dates
    @billing_dates ||= invoice.billing_dates || [nil, nil]
  end

  def igst_amount
    invoice.igst_amount.to_f.round(2)
  end

  def cgst_amount
    invoice.cgst_amount.to_f.round(2)
  end

  def sgst_amount
    invoice.sgst_amount.to_f.round(2) + invoice.utgst_amount.to_f.round(2)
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
    invoice.total_charge.to_f.round(2)
  end

  def invoice_amount
    invoice.total_invoice_amount.to_f.round(2)
  end

  def service_name
    invoice.invoice_service_description.presence || "#{invoice.invoice_service_name}-#{invoice.invoice_service_option}"
  end
end

class VelocisEInvoiceIntegration::Cancel
  attr_reader :invoice
  CANCEL_REASON_DUPLICATE = 'Duplicate'
  CANCEL_REASON_DATA_ENTRY = 'Data Entry Mistake'
  CANCEL_REASON_MAP = { CANCEL_REASON_DUPLICATE: 1, CANCEL_REASON_DATA_ENTRY: 2 }

  def initialize(invoice)
    @invoice = invoice
  end

  def cancel
    _url = VelocisEInvoiceIntegration.cancel_url(shipx_customer_id)
    return unless _url.present?

    Rails.logger.info "Velocis eInvoice: canceling Invoice: #{Time.current} #{invoice.try(:id)} #{invoice.try(:e_invoice_number)}"
    res = HttpSender.new(_url, skip_ssl_verify=false, read_timeout: 300).post_json(cancel_json)
    Rails.logger.info "Velocis eInvoice: canceling Invoice response: #{Time.current} #{invoice.try(:id)} #{res.try(:code)} #{res.try(:body)}"
    
    parse_response(res)
  end

  def cancel_json
    {
      "gstin": invoice.vendor_gst_number,
      "cancel_data":[
        {
          "Irn": invoice.e_invoice_number,
          "CnlRsn": cancel_reason,
          "CnlRem": cancel_remark
        }
      ]
    }.to_json
  end

  def cancel_reason
    CANCEL_REASON_MAP[invoice.e_invoice_cancel_reason].presence || 2
  end

  def cancel_remark
    remark = invoice.e_invoice_cancel_remark.presence || invoice.e_invoice_cancel_reason.presence || "Date Entry Error"
    remark.to_s[0..199]
  end

  def parse_response(res)
    check_for_exceptions(res)
    res_hash = JSON.parse(res.body)
    errors?(res_hash) ? error_response(res_hash) : success_response(res_hash)
  end

  def check_for_exceptions(res)
    raise ShipxException.new("Velocis eInvoice Cancel: unable to get response", self) if res.blank? || res.code.blank? || res.body.blank?
    raise ShipxException.new("Velocis eInvoice Cancel: system error #{res.code} #{res.body}", self) if res.code.to_s != "200"
  end

  def errors?(res)
    res["STATUS_CODE"].to_s != "1"
  end

  def error_response(res)
    status = res["STATUS"]
    res = res["RESPONSE"] || {}
    err_dtls = [res["ErrorDetails"]].flatten || []
    err_code = err_dtls.map{|h| h["ErrorCode"] }.join(",")
    err_msg = err_dtls.map{|h| h["ErrorMessage"] }.join(",")
    message = "E-Invoice cancel failed - #{err_msg} - #{err_code} - #{status}"
    OpenStruct.new(status: Invoice::SUBMITTED, message: message)
  end

  def success_response(res)
    res = res["RESPONSE"] || {}
    res = res["Data"] || {}
    cancel_date_str = res["CANCEL_DATE"]
    cancel_date = cancel_date_str.present? && Time.zone.parse(cancel_date_str) || Time.current
    message = "E-Invoice successfully cancled on #{cancel_date}"
    OpenStruct.new(status: Invoice::CANCELED, message: message)
  end

  def shipx_customer_id
    invoice.try(:shipx_customer_id)
  end
end
