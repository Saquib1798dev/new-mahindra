class ChangesToPayment < ActiveRecord::Migration
  def up
    add_column :payments, :payor_payment_account_id, :integer       unless column_exists?(:payments, :payor_payment_account_id)
    add_column :payments, :ledger_id, :integer                unless column_exists?(:payments, :ledger_id)
  end

  def down
    remove_column :payments, :payor_payment_account_id              if column_exists?(:payments, :payor_payment_account_id)
    remove_column :payments, :ledger_id                       if column_exists?(:payments, :ledger_id)
  end
end
