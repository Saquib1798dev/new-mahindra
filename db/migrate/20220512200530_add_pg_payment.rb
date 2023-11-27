class AddPgPayment < ActiveRecord::Migration
  def up
    unless table_exists?(:pg_payments)
      create_table :pg_payments do |t|
        t.references    :payment
        t.references    :payment_tid
        t.string        :pg_uniq_id, limit: 50
        t.text          :initiate_payment_response
        t.text          :callback_message
        t.text          :latest_status_response
        t.string        :pg_status, limit: 50
        t.string        :payee_name
        t.string        :payee_email_id
        t.string        :payee_phone_no
        t.string        :payment_url
        t.text          :qr_code
        t.timestamps
        t.userstamps
      end
    end
    add_index :pg_payments, [:payment_id], name: :idx_pg_payments_payment_id unless index_exists?( :pg_payments, [:payment_id], name: :idx_pg_payments_payment_id)
    add_index :pg_payments, [:payment_tid_id, :pg_uniq_id], name: :idx_pg_payments_tid_id_pg_uniq_id unless index_exists?(:pg_payments, [:payment_tid_id, :pg_uniq_id], name: :idx_pg_payments_tid_id_pg_uniq_id)

  end

  def down
    drop_table :pg_payments if table_exists?(:pg_payments)
  end
end
