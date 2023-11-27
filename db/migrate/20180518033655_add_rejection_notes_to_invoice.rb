class AddRejectionNotesToInvoice < ActiveRecord::Migration
  def change
    add_column  :invoices, :rejection_notes, :text
  end
end
