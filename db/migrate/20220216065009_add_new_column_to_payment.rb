class AddNewColumnToPayment < ActiveRecord::Migration
  def up
    unless column_exists?(:payments, :system_payment_mode)
      add_column :payments, :system_payment_mode, :string
    end
  end

  def down
    if column_exists?(:payments, :system_payment_mode)
      remove_column :payments, :system_payment_mode
    end
  end
end
