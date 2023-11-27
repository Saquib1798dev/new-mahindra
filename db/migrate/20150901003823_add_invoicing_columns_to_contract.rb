class AddInvoicingColumnsToContract < ActiveRecord::Migration
  def change
    add_column "contracts", "when_to_invoice", :string, default: 'delivered_with_pod'
    add_column "contracts", "invoice_group", :string, default: ""
    add_column "contracts", "billing_cycle_period", :string, default: 'monthly'
    add_column "contracts", "billing_cycle_number_of_invoices_in_the_period", :integer, default: 1
    add_column "contracts", "billing_cycle_starting_day", :integer, default: 1
    add_column "contracts", "billing_cycle_starting_date", :integer, default: 1
  end
end
