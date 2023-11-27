class AddEwayBillColumnsToConsignmentInvoice < ActiveRecord::Migration
  def up
  	unless column_exists?(:consignment_invoices, :eway_bill_number)
  		add_column :consignment_invoices, :eway_bill_number, :string		
  	end
  	unless column_exists?(:consignment_invoices, :consolidate_eway_bill_number)
  		add_column :consignment_invoices, :consolidate_eway_bill_number, :string	
  	end
  	unless column_exists?(:consignment_invoices, :eway_bill_expiry_date)
  		add_column :consignment_invoices, :eway_bill_expiry_date, :date	
  	end
    unless column_exists?(:consignment_invoices, :added_by)
      add_column :consignment_invoices, :added_by, :string,:limit=>10 
    end
  end

  def down
    if column_exists?(:consignment_invoices, :eway_bill_number)
      	remove_column :consignment_invoices, :eway_bill_number
  	end
  	if column_exists?(:consignment_invoices, :consolidate_eway_bill_number)
      	remove_column :consignment_invoices, :consolidate_eway_bill_number
    end
    if column_exists?(:consignment_invoices, :eway_bill_expiry_date)
      	remove_column :consignment_invoices, :eway_bill_expiry_date
  	end
    if column_exists?(:consignment_invoices, :added_by)
        remove_column :consignment_invoices, :added_by
    end
  end
end
