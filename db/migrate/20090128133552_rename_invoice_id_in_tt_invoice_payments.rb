class RenameInvoiceIdInTtInvoicePayments < ActiveRecord::Migration
  def self.up
    rename_column :tt_invoice_payments, :invoice_id, :tt_invoice_id
  end

  def self.down
    rename_column :tt_invoice_payments, :tt_invoice_id, :invoice_id
  end
end
