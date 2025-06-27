class CcavenuePaymentIntegration < PaymentIntegration

  def self.payment_tid_attrs
    [:access_code, :enc_key, :base_url, :email_subject, :valid_for, :valid_type, :currency, :sms_content, :invoice_desc, :cancel_initiated]
  end

  # This method is only to ease out building config by setting up some default. All values could possibly be changed before saving for TID
  def self.build_payment_tid_config
    config = super
    config[:sms_content] = "Pls call 022-2121212121 to pay your LegalEntity_Name bill # Invoice_ID for Invoice_Currency Invoice_Amount or pay online at Pay_Link"
    config[:email_subject] = "Payment Request"
    config[:valid_for] = 4
    config[:valid_type] = "hours"
    config[:currency] = "INR"
    config[:invoice_desc] = "Shipx Invoice"
    config[:cancel_initiated] = true
    config
  end

  def self.callback(attrs)
    pg_payments = PgPayment.where(pg_uniq_id: attrs[:order_id])
    pg_payment = pg_payments.detect{|pp| pp.payment_tid&.impl_class == "CcavenuePaymentIntegration"}
    raise "No Payment Gateway payment found" unless pg_payment.present?
    CcavenuePaymentIntegration.new({tid: pg_payment.payment_tid}).callback(pg_payment.payment, attrs)
  end

  def self.payment_status(pg_status)
    case pg_status
    when "Shipped", "Success" then Payment::STATUS_PAID
    # Ideally Fraud, Refund happens much later. We should not see them.
    when "Unsuccessful", "Aborted", "Expired" "Auto-Cancelled", "Auto-Reversed", "Cancelled", "Fraud", "Refunded", "SystemRefund", "Invalid" then Payment::STATUS_CANCELED
    else Payment::STATUS_INITIATED
    end
  end


  def initialize(attrs)
    @config = super
    #tid_attributes={enc_key: "FEC707DC1E29C8BD3D7B0297242F544E", base_url: "https://apitest.ccavenue.com/apis/servlet/DoWebTrans", access_code: "AVKM06CJ71AJ15MKJA"}
    @base_url = @config[:base_url]
    @key = @config[:enc_key] || ""
    @secret_key = secret_key(@key)
    @iv = (0..15).to_a.pack("C*")
    @access_code = @config[:access_code]
  end

  def initiate_payment(payment)
    pg_payment = payment.pg_payment
    bill_delivery_type = case
                    when pg_payment.payee_phone_no.present? && pg_payment.payee_email_id.present? then "both"
                    when pg_payment.payee_phone_no.present? then "sms"
                    when pg_payment.payee_email_id.present? then "email"
                    else nil
                    end
    raise "Either payee phone no or payee email id must be present" unless bill_delivery_type.present?
    req = {customer_name: pg_payment.payee_name,
            bill_delivery_type: bill_delivery_type,
            invoice_description: @config[:invoice_desc],
            currency: @config[:currency],
            valid_for: @config[:valid_for],
            valid_type: @config[:valid_type],
            amount: payment.amount_paid.to_f,
            merchant_reference_no: payment.shipx_payment_reference,
            merchant_reference_no1: payment.payment_entity&.number,
            sms_content: @config[:sms_content],
            customer_email_subject: @config[:email_subject]}
    req[:customer_mobile_no] = pg_payment.payee_phone_no if pg_payment.payee_phone_no.present?
    req[:customer_email_id] = pg_payment.payee_email_id if pg_payment.payee_email_id.present?
    enc_req = encrypt(req.to_json)
    resp = post(url(@base_url, "generateQuickInvoice", enc_req,  @access_code))
    resp_json = parse_response(Rack::Utils.parse_nested_query(resp) )
    raise "CCAvenue Error: #{resp_json["error_code"]} #{resp_json["error_desc"]}" if resp_json["status"] != "0"
    raise "CCAvenue Error: #{resp_json["decrypted_response"]["error_code"]} #{resp_json["decrypted_response"]["error_desc"]}" if (resp_json["decrypted_response"].present? && resp_json["decrypted_response"]["error_code"].present?)
    decoded_json =  resp_json["decrypted_response"] || {}
    attrs = {id: payment.id, pg_uniq_id: decoded_json["invoice_id"].to_s, payment_url: decoded_json["tiny_url"].to_s, qr_code: decoded_json["qr_code"]&.gsub(/[_-]/, '_' => '/', '-' => '+'), initiate_payment_response: resp_json.to_s}
  end

  def check_status(payment)
    raise "Payment is not payment gateway or unique id doesn't exist" unless payment&.pg_payment.present? && payment&.pg_payment&.pg_uniq_id.present?
    resp_json = status(payment&.pg_payment&.pg_uniq_id)
    raise "CCAvenue Error: #{resp_json["error_code"]} #{resp_json["error_desc"]}" if resp_json["status"] != "0"
    raise "CCAvenue Error: #{resp_json["decrypted_response"]["error_code"]} #{resp_json["decrypted_response"]["error_desc"]}" if (resp_json["decrypted_response"].present? && resp_json["decrypted_response"]["error_code"].present?)
    decoded_json =  resp_json["decrypted_response"] || {}
    attrs = {id: payment.id, pg_uniq_id: decoded_json["invoice_id"].to_s, latest_status_response: resp_json.to_s, pg_status: decoded_json["order_status"].to_s}

  end

  def cancel_initiated?(payment)
    [true, false].include?(@config[:cancel_initiated]) && @config[:cancel_initiated]
  end
  
  # CC Avenue does not allow any updates
  def cancel_initiated!(payment)
    raise "Cancelation is not supported" unless cancel_initiated?(payment)
    resp_json = {message: "Placeholder. Cancelation through API not supported by CCAvenue"}.to_json
    {id: payment.id, confirmation_awaited: true, cancel_payment_response: resp_json.to_s}
  end

  def restricted_tid_attrs
    [:access_code, :enc_key]
  end

  def status(invoice_id)
    req = {order_no: invoice_id}
    enc_req = encrypt(req.to_json)
    resp = post(url(@base_url, "orderStatusTracker", enc_req, @access_code))
    parse_response(Rack::Utils.parse_nested_query(resp))
  end

  def callback(payment, attrs)
    resp_json = parse_response(attrs, "encResp", "query_string")
    if SidekiqWorker.is_worker_active?(CheckPgStatusWorker)
      Rails.logger.info("CcavenuePaymentIntegration---callback---CheckPgStatusWorker---")
      CheckPgStatusWorker.perform_async(payment.id, payment.class.name, true)
    else
      Rails.logger.info("CcavenuePaymentIntegration---callback---DelayedJob---")
      payment.send_later(:check_pg_status, true)
    end    
    resp = {id:payment.id, pg_uniq_id: attrs[:order_id], callback_message: resp_json.to_s, pg_status: resp_json["decrypted_response"]["order_status"].to_s}
  end

  def payment_status(pg_status)
    CcavenuePaymentIntegration.payment_status(pg_status)
  end


  def url(base_url, command, enc_request, access_code, request_type="JSON", version=1.1)
    "#{base_url}?enc_request=#{enc_request}&access_code=#{access_code}&command=#{command}&request_type=#{request_type}&version=#{version}"
  end

  def post(url)
    Rails.logger.info("CCAvenue request: #{url}")
    resp=HttpSender.new(url).post_blank
    resp.body
  end

  def parse_response(resp_hash, enc_attr_name="enc_response", decrypt_type = "json")
    decrypted_str = decrypt(resp_hash[enc_attr_name].chomp) if resp_hash[enc_attr_name].present?
    return resp_hash unless decrypted_str.present?
    resp_hash["decrypted_response"] = case
				      when decrypt_type == "json" then JSON.parse(decrypted_str)
				      when decrypt_type == "query_string" then Rack::Utils.parse_nested_query(decrypted_str)
				      else "decrypted_str"
				      end
    Rails.logger.info("CCAvenue response: #{resp_hash}")
    resp_hash
  end

  private 

  def cipher
    OpenSSL::Cipher::Cipher.new('aes-128-cbc')
  end

  def secret_key(key)
    [Digest::MD5.hexdigest(key)].pack("H*")
  end

  def encrypt(plain_text)
    ch = cipher
    ch.encrypt
    ch.key = @secret_key
    ch.iv  = @iv
    encrypted_text = ch.update(plain_text) + ch.final
    return (encrypted_text.unpack("H*")).first
  end

  def decrypt(cipher_text)
    encrypted_text = [cipher_text].pack("H*")
    ch = cipher
    ch.decrypt
    ch.key = @secret_key
    ch.iv  = @iv
    decrypted_text = (ch.update(encrypted_text) + ch.final).gsub(/\0+$/, '')
    return decrypted_text
  end

end
