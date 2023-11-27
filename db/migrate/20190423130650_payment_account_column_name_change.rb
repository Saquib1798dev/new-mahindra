class PaymentAccountColumnNameChange < ActiveRecord::Migration
  def up
    rename_column :payment_accounts, :type, :payment_account_type if column_exists?(:payment_accounts, :type)    
    PaymentAccount.update_all(payment_account_type: 'NEFT')
  end

  def down
    rename_column :payment_accounts, :payment_account_type, :type if column_exists?(:payment_accounts, :payment_account_type)    
  end
end
