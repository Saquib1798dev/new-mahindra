class AddFacilitiesToInvoice < ActiveRecord::Migration
  def self.up
    add_column   :invoices, :customer_facility_id, :integer
    add_column   :invoices, :vendor_facility_id,   :integer
  end

  def self.down
    remove_column   :invoices, :customer_facility_id
    remove_column   :invoices, :vendor_facility_id
  end
end
