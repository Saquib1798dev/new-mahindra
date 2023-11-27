class AddPayableReceivableFieldToPaymentAccount < ActiveRecord::Migration
  def up
    add_column "payment_accounts", "can_pay_from", :boolean unless column_exists?(:payment_accounts, :can_pay_from)
    add_column "payment_accounts", "can_receive_into", :boolean unless column_exists?(:payment_accounts, :can_receive_into)
    PaymentAccount.update_all(can_pay_from: true, can_receive_into: true)
  end

  def down
    remove_column "payment_accounts", "can_pay_from" if column_exists?(:payment_accounts, :can_pay_from)
    remove_column "payment_accounts", "can_receive_into" if column_exists?(:payment_accounts, :can_receive_into)
  end
end