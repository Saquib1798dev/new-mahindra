class DummyPaymentIntegration < PaymentIntegration

  def self.payment_tid_attrs
    []
  end

  def self.build_payment_tid_config
    super
  end

  def self.callback(attrs)
    pg_payments = PgPayment.where(pg_uniq_id: attrs[:shipx_payment_reference])
    pg_payment = pg_payments.detect{|pp| pp.payment_tid&.impl_class == "DummyPaymentIntegration"}
    raise "No Payment Gateway payment found" unless pg_payment.present?
    DummyPaymentIntegration.new({tid: pg_payment.payment_tid}).callback(pg_payment.payment, attrs)
  end

  def self.payment_status(pg_status)
    case pg_status
    when "successful", "delivered" then Payment::STATUS_PAID
    when "failed", "aborted", "expired" then Payment::STATUS_CANCELED
    else Payment::STATUS_INITIATED
    end
  end

  def initialize(attrs)
    @config = super
  end

  def initiate_payment(payment)
    attrs = {id: payment.id, pg_uniq_id: payment.shipx_payment_reference, payment_url: "http://notavailable", qr_code: "", initiate_payment_response: "{}"}
  end

  def restricted_tid_attrs
    []
  end

  def check_status(payment)
    pg_status = payment.pg_payment&.pg_status
    attrs = {id: payment.id, pg_uniq_id: payment.shipx_payment_reference, latest_status_response: "{}", pg_status: pg_status}
  end

  def callback(payment, attrs)
    pg_uniq_id = attrs[:shipx_payment_reference]
    pg_status = attrs[:status]
    resp = {id:payment.id, pg_uniq_id: pg_uniq_id, callback_message: attrs.to_json.to_s, pg_status: pg_status}
  end

  def payment_status(pg_status)
    DummyPaymentIntegration.payment_status(pg_status)
  end

end
