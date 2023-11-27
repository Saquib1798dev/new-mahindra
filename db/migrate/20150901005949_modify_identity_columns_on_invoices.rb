class ModifyIdentityColumnsOnInvoices < ActiveRecord::Migration
  def change
    add_column "invoices", "billing_cycle_code", :string
    add_column "invoices", "invoice_group", :string
    add_column "invoices", "invoice_facility_group", :string
  end
end
