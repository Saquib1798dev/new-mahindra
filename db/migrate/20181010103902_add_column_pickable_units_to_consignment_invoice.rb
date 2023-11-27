class AddColumnPickableUnitsToConsignmentInvoice < ActiveRecord::Migration
  def up
  	unless column_exists?(:consignment_invoices,:pickable_units)
  		add_column :consignment_invoices,:pickable_units, :decimal, precision: 12, scale: 3
  	end
  end
  def down
  	if column_exists?(:consignment_invoices,:pickable_units)
  		remove_column :consignment_invoices,:pickable_units
  	end
  end
end
