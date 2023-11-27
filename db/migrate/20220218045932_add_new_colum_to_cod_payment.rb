class AddNewColumToCodPayment < ActiveRecord::Migration
  def up
    unless column_exists?(:cod_payments, :system_payment_mode)
      add_column :cod_payments, :system_payment_mode, :string
    end
  end

  def down
    if column_exists?(:cod_payments, :system_payment_mode)
      remove_column :cod_payments, :system_payment_mode
    end
  end
end
