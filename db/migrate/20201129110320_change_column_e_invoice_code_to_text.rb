class ChangeColumnEInvoiceCodeToText < ActiveRecord::Migration
  def up
    change_column :invoices, :e_invoice_code, :text if column_exists?(:invoices, :e_invoice_code)
  end

  def down
    change_column :invoices, :e_invoice_code, :string if column_exists?(:invoices, :e_invoice_code)
  end
end
