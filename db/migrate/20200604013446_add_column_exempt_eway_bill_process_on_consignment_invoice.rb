class AddColumnExemptEwayBillProcessOnConsignmentInvoice < ActiveRecord::Migration
  def up
    add_column :consignment_invoices, :exempt_eway_bill_process, :boolean, default: false unless column_exists?(:consignment_invoices, :exempt_eway_bill_process)
  end

  def down
    remove_column :consignment_invoices, :exempt_eway_bill_process if column_exists?(:consignment_invoices, :exempt_eway_bill_process)
  end
end
