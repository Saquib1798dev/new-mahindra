class AddIsPaymentEnabledInCompanies < ActiveRecord::Migration
  def self.up
    add_column :companies, :is_payment_enabled, :boolean, :default => false
  end

  def self.down
    remove_column :companies, :is_payment_enabled
  end
end
