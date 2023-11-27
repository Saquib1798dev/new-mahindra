class AddPaymentTimeAndTypeToPayments < ActiveRecord::Migration
  def self.up
    add_column :payments, :payment_date, :datetime
    add_column :payments, :payment_type, :string, :limit => 20
  end

  def self.down
    remove_column :payments, :payment_date
    remove_column :payments, :payment_type
  end
end
