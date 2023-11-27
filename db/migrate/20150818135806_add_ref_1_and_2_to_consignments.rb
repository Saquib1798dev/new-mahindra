class AddRef1And2ToConsignments < ActiveRecord::Migration
  def change
    add_column :transport_orders, "ref1", "string"
    add_column :transport_orders, "ref2", "string"
    change_column :transport_orders, "invoice_number", "string", limit: 255
  end
end
