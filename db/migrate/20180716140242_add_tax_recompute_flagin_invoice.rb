class AddTaxRecomputeFlaginInvoice < ActiveRecord::Migration
  def up
  	add_column :invoices, :can_recompute_tax, :boolean, default: true
  end

  def down
  	remove_column :invoices, :can_recompute_tax
  end
end
