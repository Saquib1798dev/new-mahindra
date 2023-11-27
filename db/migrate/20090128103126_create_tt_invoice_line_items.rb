class CreateTtInvoiceLineItems < ActiveRecord::Migration
  def self.up
    create_table :tt_invoice_line_items do |t|
      t.integer :invoice_id
      t.integer :quote_id
      t.float :amount

      t.timestamps
    end
  end

  def self.down
    drop_table :tt_invoice_line_items
  end
end
