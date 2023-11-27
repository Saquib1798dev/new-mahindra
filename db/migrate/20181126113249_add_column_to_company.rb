class AddColumnToCompany < ActiveRecord::Migration
  def self.up
    add_column :companies, :shipment_should_have_customer_rate, :boolean, default: false
    add_column :companies, :shipment_should_have_vendor_rate, :boolean, default: false
    add_column :companies, :shipment_should_have_service_lane, :boolean, default: false
  end

  def self.down
    remove_column :companies, :shipment_should_have_customer_rate
    remove_column :companies, :shipment_should_have_vendor_rate
    remove_column :companies, :shipment_should_have_service_lane
  end
end
