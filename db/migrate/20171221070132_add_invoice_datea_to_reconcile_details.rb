class AddInvoiceDateaToReconcileDetails < ActiveRecord::Migration
  def up
  	add_column :reconcile_details, :invoice_date, :datetime
  	add_column :reconcile_details, :can_recompute, :boolean
  end

  def down
  	remove_column :reconcile_details, :invoice_date
  	remove_column :reconcile_details, :can_recompute
  end
end
