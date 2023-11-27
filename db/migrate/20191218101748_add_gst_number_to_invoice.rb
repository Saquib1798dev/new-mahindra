class AddGstNumberToInvoice < ActiveRecord::Migration
  def up
  	add_column :invoices, :customer_gst_number, :string unless column_exists?(:invoices, :customer_gst_number)
  	add_column :invoices, :vendor_gst_number, :string unless column_exists?(:invoices, :vendor_gst_number)
  end

  def down
  	remove_column :invoices, :customer_gst_number if  column_exists?(:invoices, :customer_gst_number)
  	remove_column :invoices, :vendor_gst_number if column_exists?(:invoices, :vendor_gst_number)
  end
end
