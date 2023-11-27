class AddInvoiceColumnsAndRelatedEventsMaster < ActiveRecord::Migration
  def self.up
  	["GENERAL", "PREPARED", "CLOSED", "REVISE"].each do |e_type| 
  		EventMasterRecord.create(name: e_type, entity_type: "Invoice", is_selectable_from_ui: false)
  	end
  	add_column :invoices, :provided_service_option_id, :integer
  	add_column :invoices, :print_group, :string
  	Invoice.update_all("print_group=invoice_group")
  end

  def self.down
  	EventMasterRecord.where(name: ["GENERAL", "PREPARED", "CLOSED", "REVISE"], entity_type: "Invoice").delete_all
  	Invoice.update_all("invoice_group=print_group")
  	remove_column :invoices, :provided_service_option_id
  	remove_column :invoices, :print_group
  end
end
