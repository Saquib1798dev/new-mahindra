class AddColumnsInvoiceToAndInvoiceFromToContract < ActiveRecord::Migration
   def up
    add_column :contracts, :invoice_from_id, :integer
    add_column :contracts, :invoice_to_id, :integer
  end

  def down
    remove_column :contracts, :invoice_from_id, :invoice_to_id
  end
end
