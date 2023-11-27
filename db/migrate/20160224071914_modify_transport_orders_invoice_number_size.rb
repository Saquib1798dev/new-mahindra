class ModifyTransportOrdersInvoiceNumberSize < ActiveRecord::Migration
  def up
  	change_column :transport_orders, :invoice_number,  :string, :limit => 1000
  end

  def down
  end
end
