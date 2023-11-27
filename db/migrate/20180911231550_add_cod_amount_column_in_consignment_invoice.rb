class AddCodAmountColumnInConsignmentInvoice < ActiveRecord::Migration
  def up
  	unless column_exists?(:consignment_invoices, :cod_amount)
  		add_column :consignment_invoices, :cod_amount, :decimal, precision: 12, scale: 3
  	end
  end

  def down
  	if column_exists?(:consignment_invoices, :cod_amount)
      remove_column :consignment_invoices, :cod_amount
  	end
  end
end
