class AddColumnRef1ToInvoices < ActiveRecord::Migration
 def up
    add_column :invoices, :invoice_ref1, :string unless column_exists?(:invoices,:invoice_ref1)
    add_column :invoices, :invoice_ref2, :string unless column_exists?(:invoices,:invoice_ref2)
    add_column :invoices, :invoice_ref3, :string unless column_exists?(:invoices,:invoice_ref3)
 end

 def down
  	remove_column :invoices, :invoice_ref1 if column_exists?(:invoices,:invoice_ref1)
  	remove_column :invoices, :invoice_ref2 if column_exists?(:invoices,:invoice_ref2)
  	remove_column :invoices, :invoice_ref3 if column_exists?(:invoices,:invoice_ref3)
 end
end
