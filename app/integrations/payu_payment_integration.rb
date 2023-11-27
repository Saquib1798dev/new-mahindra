class PayuPaymentIntegration < PaymentIntegration
 def self.payment_tid_attrs
   [:client_identifier,  :client_secret, :token_url, :base_url, :merchant_identifier, :currency]
 end

 def restricted_tid_attrs
   [:client_identifier, :client_secret, :isPartialPaymentAllowed, :merchant_identifier]
 end

 def self.build_payment_tid_config
    config = super
    config[:currency] = "INR"
    config[:source]   = "API"
    config[:valid_for] = 4
    config[:valid_type] = "hours"
    config
  end

  def initialize(attrs)
    @config = super
    @token_url     = @config[:token_url]
    @base_url      = @config[:base_url]
    @client_id     = @config[:client_identifier]
    @client_secret = @config[:client_secret]
  end

  def initiate_payment(payment)
    pg_payment = payment.pg_payment
    raise "Either payee phone no or payee email id must be present" unless pg_payment.payee_phone_no.present? || pg_payment.payee_email_id.present?
    @access_token = get_access_token("create_payment_links")
    raise "Authentication failed." unless @access_token.present?
    if payment.payment_entity_type == "Invoice" && payment.payment_entity.transport_orders.count == 1
      lr_or_inv_number = payment.payment_entity&.transport_orders.first&.number
    elsif payment.payment_entity_type == "Invoice"
      lr_or_inv_number = payment.payment_entity&.display_invoice_number
    else
      lr_or_inv_number = payment.payment_entity&.number if payment.payment_entity.respond_to?(:number)
    end

    payload = {
            subAmount: payment.amount_paid.to_f,
            description: "Payment For #{payment.payment_entity&.number}",
            source: @config[:source],
            isPartialPaymentAllowed: false,
            currency: @config[:currency],
            expiryDate: get_expiry_date(@config[:valid_for], @config[:valid_type]),
            customer: {
             name: pg_payment.payee_name,
             phone: pg_payment.payee_phone_no,
             email: pg_payment.payee_email_id
             },
            udf: {
            udf1: payment.shipx_payment_reference,
            udf2: lr_or_inv_number,
            udf3: "",
            },
            viaEmail: pg_payment.payee_email_id.present?,
            viaSms: pg_payment.payee_phone_no.present?
         }
    headers = { merchantId: @config[:merchant_identifier], Authorization: @access_token, "Content-Type": "JSON" }
    resp = HttpSender.new(@base_url).post_json(payload.to_json, headers)
    resp_json = resp.body
    resp_hash = JSON.parse(resp_json)
    raise "PayU Error: #{resp_hash["errorCode"]} #{resp_hash["message"]}" if resp_hash["status"].to_s != "0"
    qr_code   = TranstechHelper.generate_qr_base64(resp_hash["result"]["paymentLink"].to_s, size=5)
    attrs = {id: payment.id, pg_uniq_id: resp_hash["result"]["invoiceNumber"].to_s, payment_url: resp_hash["result"]["paymentLink"].to_s, qr_code: qr_code ,initiate_payment_response: resp_json.to_s}
  end

  def check_status(payment)
    raise "Payment is not payment gateway or unique id doesn't exist" unless payment&.pg_payment.present? && payment&.pg_payment&.pg_uniq_id.present?
    resp_json = status(payment&.pg_payment)
    resp_hash = JSON.parse(resp_json)
    raise "PayU Error: #{resp_hash["errorCode"]} #{resp_hash["message"]}" if resp_hash["status"].to_s != "0"
    #raise "PayU Error: No data found." if resp_hash["result"]["data"].size == 0
    Rails.logger.info "Content of PayU RESPONSE: #{resp_hash}"
    status = (resp_hash["result"]["data"].size == 0 || resp_hash["result"]["data"].last["status"].to_s != "success") && !payment_link_is_active?(payment&.pg_payment) ? "Expired" : resp_hash["result"]["data"].last.try(:[], "status").to_s
    attrs  = {latest_status_response: resp_json.to_s, pg_status: status, createdOn: resp_hash["result"]["data"].last.try(:[], "createdOn").to_s }
  end

  def status(pg_payment)
    @access_token = get_access_token("read_payment_links")
    headers = { merchantId: @config[:merchant_identifier], Authorization: @access_token }
    invoice_number = pg_payment.pg_uniq_id
    date_from = pg_payment&.created_at&.strftime("%Y-%m-%d")
    date_to   = pg_payment&.created_at&.strftime("%Y-%m-%d")
    resp = HttpSender.new(url(@base_url, invoice_number, date_from, date_to)).get(headers)
    resp_json = resp.body
  end

  def payment_link_is_active?(pg_payment)
    headers = { merchantId: @config[:merchant_identifier], Authorization: @access_token }
    invoice_number = pg_payment.pg_uniq_id
    resp = HttpSender.new(@base_url+invoice_number).get(headers)
    resp_json = resp&.body
    resp_hash = JSON.parse(resp_json) if resp_json.present?
    resp_hash.present? ? resp_hash["result"]["active"] : false
  end

  def url(base_url, id, date_from, date_to)
    "#{base_url}#{id}/txns?dateFrom=#{date_from}&dateTo=#{date_to}"
  end

  def get_access_token(scope)
   access_token_pld = {
             client_id: @client_id,
             client_secret: @client_secret,
             grant_type: "client_credentials",
             scope: scope}.to_json
   resp = HttpSender.new(@token_url).post_json(access_token_pld)
   raise "PayU Error: Client authentication failed." unless resp.present?
   resp_hash = JSON.parse(resp.body)
   raise "PayU Error: #{resp_hash["error_description"]}" if resp_hash["error_description"].present?
   return resp_hash["token_type"].to_s + " " + resp_hash["access_token"].to_s
  end

  def get_expiry_date(valid_for = 4, valid_type = "hours")
    raise "PayU Error: Invalid Expiry Date/Time." if valid_for.to_i <= 0
    if ["hours", "hour"].include?(valid_type)
      expiry_date = DateTime.now + valid_for.to_i.hours
    elsif ["days", "day"].include?(valid_type)
      expiry_date = DateTime.now + valid_for.to_i.days
    elsif ["minutes", "minute"].include?(valid_type)
      expiry_date = DateTime.now + valid_for.to_i.minutes
    else
      raise "PayU Error: Invalid Expiry Date/Time."
    end
    return expiry_date.strftime("%Y-%m-%d %H:%M:%S")
  end

  def payment_status(pg_status)
    PayuPaymentIntegration.payment_status(pg_status)
  end

  def self.payment_status(pg_status)
    case pg_status.to_s.downcase
    when "success"   then Payment::STATUS_PAID
    when "failed", "failure", "unsuccessful", "aborted", "expired", "auto-cancelled", "auto-reversed", "cancelled", "fraud", "fefunded", "systemRefund", "invalid", "usercancelled" then Payment::STATUS_CANCELED
    else Payment::STATUS_INITIATED
    end
  end

  def self.callback(attrs)
    Rails.logger.info "Content of PayU WEBHOOK RESPONSE: #{attrs}"
    payment = Payment.where(shipx_payment_reference: attrs["udf1"]).last
    pg_payment = payment&.pg_payment
    raise "No Payment Gateway payment found" unless pg_payment&.payment_tid&.impl_class == "PayuPaymentIntegration"
    PayuPaymentIntegration.new({tid: pg_payment.payment_tid}).callback(payment, attrs)
  end

  def callback(payment, attrs)
    resp = {id: payment.id, callback_message: attrs.to_s, pg_status: attrs["status"].to_s}
  end
end