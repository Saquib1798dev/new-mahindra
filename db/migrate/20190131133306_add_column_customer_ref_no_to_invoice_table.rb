class AddColumnCustomerRefNoToInvoiceTable < ActiveRecord::Migration
  def up
    add_column :invoices, :customer_ref_number, :string unless column_exists?(:invoices, :customer_ref_number)
  end

  def down
    remove_column :invoices, :customer_ref_number if column_exists?(:invoices, :customer_ref_number)
  end
end
