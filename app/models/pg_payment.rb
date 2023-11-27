class PgPayment < ActiveRecord::Base
  belongs_to :payment, inverse_of: :pg_payment
  belongs_to :payment_tid

  def payment_tid_name
    payment_tid&.name
  end

  def payment_tid_impl_class
    payment_tid&.impl_class
  end

  def payment_gateway
    payment_tid&.payment_gateway
  end

  def cancel_initiated?
    payment_gateway&.cancel_initiated?(payment)
  end

  def cancel_initiated!
    raise ShipxException.new("Cannot cancel payment", self) unless cancel_initiated?
    PgPayment.transaction do
      resp = payment_gateway.cancel_initiated!(payment)
      self.update_attributes!(cancel_confirmation_awaited: resp[:confirmation_awaited].presence, 
                              cancel_payment_response: resp[:cancel_payment_response],
                              cancel_initiated_date: Time.current)
    end
  end

end

# == Schema Information
#
# Table name: pg_payments
#
#  id                          :integer          not null, primary key
#  payment_id                  :integer
#  payment_tid_id              :integer
#  pg_uniq_id                  :string(50)
#  initiate_payment_response   :text
#  callback_message            :text
#  latest_status_response      :text
#  pg_status                   :string(50)
#  payee_name                  :string(255)
#  payee_email_id              :string(255)
#  payee_phone_no              :string(255)
#  payment_url                 :string(255)
#  qr_code                     :text
#  created_at                  :datetime         not null
#  updated_at                  :datetime         not null
#  creator_id                  :integer
#  updater_id                  :integer
#  cancel_confirmation_awaited :boolean
#  cancel_payment_response     :text
#  cancel_initiated_date       :datetime
#
# Indexes
#
#  idx_pg_payments_payment_id         (payment_id)
#  idx_pg_payments_tid_id_pg_uniq_id  (payment_tid_id,pg_uniq_id)
#
