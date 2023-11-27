class AddGenericCustomerInvoice < ActiveRecord::Migration
   def self.up
   	unless column_exists?(:invoices, :is_generic_customer_invoice)
    add_column :invoices, :is_generic_customer_invoice, :boolean
   end
  end

  def self.down
  	if column_exists?(:invoices, :is_generic_customer_invoice)
    remove_column :invoices, :is_generic_customer_invoice
    end
  end
end
