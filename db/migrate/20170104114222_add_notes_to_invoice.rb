class AddNotesToInvoice < ActiveRecord::Migration
  def change
    add_column  :invoices, :additional_notes_1, :string
    add_column  :invoices, :additional_notes_2, :string
    add_column  :invoices, :additional_notes_3, :string
    add_column  :invoices, :closing_notes, :text
  end
end
