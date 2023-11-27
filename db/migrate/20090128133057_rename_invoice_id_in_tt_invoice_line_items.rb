class RenameInvoiceIdInTtInvoiceLineItems < ActiveRecord::Migration
  def self.up
    rename_column :tt_invoice_line_items, :invoice_id, :tt_invoice_id
  end

  def self.down
    rename_column :tt_invoice_line_items, :tt_invoice_id, :invoice_id
  end
end
