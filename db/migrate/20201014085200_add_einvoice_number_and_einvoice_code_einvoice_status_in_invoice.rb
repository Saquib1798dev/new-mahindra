class AddEinvoiceNumberAndEinvoiceCodeEinvoiceStatusInInvoice < ActiveRecord::Migration
  def up
  	add_column :invoices, :e_invoice_number, :string unless column_exists?(:invoices, :e_invoice_number)
  	add_column :invoices, :e_invoice_code, :string unless column_exists?(:invoices, :e_invoice_code)
  	add_column :invoices, :e_invoice_status, :string unless column_exists?(:invoices, :e_invoice_status)
    add_column :invoices, :e_invoice_revise_expire_date, :datetime unless column_exists?(:invoices, :e_invoice_revise_expire_date)
  end

  def down
  	remove_column :invoices, :e_invoice_number if column_exists?(:invoices, :e_invoice_number)
  	remove_column :invoices, :e_invoice_code if column_exists?(:invoices, :e_invoice_code)
  	remove_column :invoices, :e_invoice_status if column_exists?(:invoices, :e_invoice_status)
    remove_column :invoices, :e_invoice_revise_expire_date if column_exists?(:invoices, :e_invoice_revise_expire_date)
  end
end
