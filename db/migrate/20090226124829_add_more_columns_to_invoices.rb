class AddMoreColumnsToInvoices < ActiveRecord::Migration
  def self.up
    remove_column :tt_invoices, :tax_rate
    rename_column :tt_invoices, :total, :total_amount
    add_column :tt_invoices, :quote_tenders_response_id, :integer
    remove_column :tt_invoice_line_items, :quote_id
    remove_column :tt_invoice_line_items, :amount
    add_column :tt_invoice_line_items, :description, :string
    add_column :tt_invoice_line_items, :number_of_units, :integer
    add_column :tt_invoice_line_items, :unit_price, :float
    add_column :tt_invoice_line_items, :tax_rate, :string
    add_column :tt_invoice_line_items, :amount, :float
  end

  def self.down
  end
end
