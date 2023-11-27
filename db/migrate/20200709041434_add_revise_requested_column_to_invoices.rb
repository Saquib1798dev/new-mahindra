class AddReviseRequestedColumnToInvoices < ActiveRecord::Migration
  def up
  	add_column :invoices, :revise_requested, :boolean, default: false unless column_exists?(:invoices, :revise_requested)
  	rename_column :companies, :can_request_revise, :can_request_revise_invoice if column_exists?(:companies, :can_request_revise)
  end

  def down
  	remove_column :invoices, :revise_requested if column_exists?(:invoices, :revise_requested)
  	rename_column :companies, :can_request_revise_invoice, :can_request_revise if column_exists?(:companies, :can_request_revise_invoice)
  end
end
