class AddShipperInInvoice < ActiveRecord::Migration
  def up
  	add_column :invoices, :shipper_id, :integer
  	Invoice.update_all("shipper_id=customer_id")
  	add_index :invoices, ["shipper_id"], name: "index_invoices_on_shipper_id"
  end

  def down
  	remove_index :invoices, name: "index_invoices_on_shipper_id"
  	remove_column :invoices, :shipper_id
  end
end
