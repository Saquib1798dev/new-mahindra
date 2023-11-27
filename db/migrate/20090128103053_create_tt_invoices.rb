class CreateTtInvoices < ActiveRecord::Migration
  def self.up
    create_table :tt_invoices do |t|
      t.integer :issuing_company_id
      t.integer :receiving_company
      t.string :status, :limit => 10
      t.datetime :due_at
      t.float :tax_rate
      t.float :total

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :tt_invoices
  end
end
