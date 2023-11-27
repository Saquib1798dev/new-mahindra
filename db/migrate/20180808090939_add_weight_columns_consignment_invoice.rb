class AddWeightColumnsConsignmentInvoice < ActiveRecord::Migration
  def up
  	unless column_exists?(:consignment_invoices, :weight)
  		add_column :consignment_invoices, :weight, :decimal, precision: 12, scale: 3
  	end
  	unless column_exists?(:consignment_invoices, :weight_measure)
  		add_column :consignment_invoices, :weight_measure, :string,:limit=>15
  	end
  	unless column_exists?(:consignment_invoices, :volumetric_weight)
  		add_column :consignment_invoices, :volumetric_weight, :decimal, precision: 12, scale: 3
  	end
    unless column_exists?(:consignment_invoices, :volumetric_weight_measure)
      add_column :consignment_invoices, :volumetric_weight_measure, :string,:limit=>15 
    end
  end

  def down
  	if column_exists?(:consignment_invoices, :weight)
      	remove_column :consignment_invoices, :weight
  	end
  	if column_exists?(:consignment_invoices, :weight_measure)
      	remove_column :consignment_invoices, :weight_measure
    end
    if column_exists?(:consignment_invoices, :volumetric_weight)
      	remove_column :consignment_invoices, :volumetric_weight
  	end
    if column_exists?(:consignment_invoices, :volumetric_weight_measure)
        remove_column :consignment_invoices, :volumetric_weight_measure
    end
  end
end
