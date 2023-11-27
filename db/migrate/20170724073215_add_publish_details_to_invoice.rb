class AddPublishDetailsToInvoice < ActiveRecord::Migration
  def self.up
    add_column   :invoices, :publish_to_vendor, :boolean, :default => false
    add_column   :invoices, :publish_to_customer, :boolean, :default => false
  end

  def self.down
    remove_column   :invoices, :publish_to_vendor
    remove_column   :invoices, :publish_to_customer
  end
end
