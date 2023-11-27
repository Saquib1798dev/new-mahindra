class AddIndexForConsignmentInvoiceEwayStatusAndExpiryDate < ActiveRecord::Migration
  def up
    add_index :consignment_invoices, :eway_bill_status
    add_index :consignment_invoices, :eway_bill_expiry_date
  end

  def down
    remove_index :consignment_invoices, :eway_bill_status
    remove_index :consignment_invoices, :eway_bill_expiry_date
  end
end
