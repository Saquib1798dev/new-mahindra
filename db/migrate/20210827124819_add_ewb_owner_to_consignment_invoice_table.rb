class AddEwbOwnerToConsignmentInvoiceTable < ActiveRecord::Migration
  def up
    add_column :consignment_invoices, :ewb_owner_name, :string unless column_exists?(:consignment_invoices, :ewb_owner_name)
    add_column :consignment_invoices, :ewb_owner_id, :integer unless column_exists?(:consignment_invoices, :ewb_owner_id)
  end

  def down
    remove_column :consignment_invoices, :ewb_owner_name if column_exists?(:consignment_invoices, :ewb_owner_name)
    remove_column :consignment_invoices, :ewb_owner_id if column_exists?(:consignment_invoices, :ewb_owner_id)
  end
end
