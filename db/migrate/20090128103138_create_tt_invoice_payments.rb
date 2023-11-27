class CreateTtInvoicePayments < ActiveRecord::Migration
  def self.up
    create_table :tt_invoice_payments do |t|
      t.integer :invoice_id
      t.string :payment_method
      t.string :external_transaction_detail
      t.datetime :received_at
      t.float :amount

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :tt_invoice_payments
  end
end
