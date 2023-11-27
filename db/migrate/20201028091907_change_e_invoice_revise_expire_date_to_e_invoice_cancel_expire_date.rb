class ChangeEInvoiceReviseExpireDateToEInvoiceCancelExpireDate < ActiveRecord::Migration
  def up
  	rename_column :invoices, :e_invoice_revise_expire_date, :e_invoice_cancel_expire_date if column_exists?(:invoices, :e_invoice_revise_expire_date)
  end

  def down
  	rename_column :invoices, :e_invoice_cancel_expire_date, :e_invoice_revise_expire_date if column_exists?(:invoices, :e_invoice_cancel_expire_date)
  end
end
