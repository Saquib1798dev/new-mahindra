class CreateConsignmentInvoices < ActiveRecord::Migration
  def self.up
  	create_table :consignment_invoices do |t|
  		t.integer 	:lr_id
  		t.string 	  :delivery_order_number
  		t.integer 	:shipper_id
  		t.string 	  :invoice_number
  		t.date 		  :invoice_date
  		t.userstamps
      t.timestamps
  	end
  end

  def self.down
  	drop_table :consignment_invoices
  end
end
