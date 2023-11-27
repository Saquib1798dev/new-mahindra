class AddEInvoiceCancelReasonAndRemarkColumnInInvoice < ActiveRecord::Migration
  def up
  	add_column :invoices, :e_invoice_cancel_reason, :string unless column_exists?(:invoices, :e_invoice_cancel_reason)
  	add_column :invoices, :e_invoice_cancel_remark, :string unless column_exists?(:invoices, :e_invoice_cancel_remark)
  end

  def down
  	remove_column :invoices, :e_invoice_cancel_reason if column_exists?(:invoices, :e_invoice_cancel_reason)
  	remove_column :invoices, :e_invoice_cancel_remark if column_exists?(:invoices, :e_invoice_cancel_remark)
  end
end
