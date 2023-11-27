class AddCancelInfoToPgPayment < ActiveRecord::Migration
  def up
    add_column :pg_payments, :cancel_confirmation_awaited, :boolean unless column_exists?(:pg_payments, :cancel_confirmation_awaited)
    add_column :pg_payments, :cancel_payment_response, :text unless column_exists?(:pg_payments, :cancel_payment_response)
    add_column :pg_payments, :cancel_initiated_date, :datetime unless column_exists?(:pg_payments, :cancel_initiated_date)
  end

  def down
    remove_column :pg_payments, :cancel_confirmation_awaited if column_exists?(:pg_payments, :cancel_confirmation_awaited)
    remove_column :pg_payments, :cancel_payment_response if column_exists?(:pg_payments, :cancel_payment_response)
    remove_column :pg_payments, :cancel_initiated_date if column_exists?(:pg_payments, :cancel_initiated_date)
  end
end
