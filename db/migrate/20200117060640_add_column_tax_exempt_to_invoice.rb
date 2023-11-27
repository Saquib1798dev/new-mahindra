class AddColumnTaxExemptToInvoice < ActiveRecord::Migration
  def up
   add_column :invoices, :tax_exempt, :boolean unless column_exists?(:invoices, :tax_exempt)
  end

  def down
   remove_column :invoices, :tax_exempt  if column_exists?(:invoices, :tax_exempt)
  end
end
