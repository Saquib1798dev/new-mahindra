class AddInvoicePrintGroupToContract < ActiveRecord::Migration
  def self.up
  	add_column :contracts, :invoice_print_group, :string, default: "" 
  	Contract.update_all("invoice_print_group=invoice_group")
  end

  def self.down
  	remove_column :contracts, :invoice_print_group
  end
end
