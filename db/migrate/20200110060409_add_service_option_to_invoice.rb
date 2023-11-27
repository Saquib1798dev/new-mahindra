class AddServiceOptionToInvoice < ActiveRecord::Migration
  def up
  	add_column :invoices, :override_pso_id, :integer unless column_exists?(:invoices, :override_pso_id)
  end

  def down
   remove_column :invoices, :override_pso_id if column_exists?(:invoices, :override_pso_id)
  end
end
