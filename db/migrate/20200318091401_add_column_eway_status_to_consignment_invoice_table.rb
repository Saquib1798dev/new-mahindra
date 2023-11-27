class AddColumnEwayStatusToConsignmentInvoiceTable < ActiveRecord::Migration
  def up
    add_column :consignment_invoices, :eway_bill_status, :string unless column_exists?(:consignment_invoices, :eway_bill_status)
  end

  def down
    remove_column :consignment_invoices, :eway_bill_status if column_exists?(:consignment_invoices, :eway_bill_status)
  end
end
