class AddColumnsInvoiceTypeCreditDebitNotes < ActiveRecord::Migration
  def up
    add_column "provided_services", "is_credit_debit_note_service", :boolean, default: false unless column_exists?(:provided_services, :is_credit_debit_note_service)
    
    add_column "invoices", "invoice_type", :string unless column_exists?(:invoices, :invoice_type)  
  end

  def down
    remove_column "provided_services", "is_credit_debit_note_service" if column_exists?(:provided_services, :is_credit_debit_note_service)

    remove_column "invoices", "invoice_type" if column_exists?(:invoices, :invoice_type)
  end
end
