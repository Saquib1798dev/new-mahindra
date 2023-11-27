class AddPaymentAccountIdToPaymentTids < ActiveRecord::Migration
  def change
    add_column :payment_tids, :payment_account_id, :integer unless column_exists?(:payment_tids, :payment_account_id)
  end
end
