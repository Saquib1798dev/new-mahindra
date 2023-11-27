class CreateInvoices < ActiveRecord::Migration
  def self.up
    create_table :invoices do |t|
      t.string   :number, :limit => 40
      t.datetime :invoice_date
      t.datetime :due_date
      t.datetime :submitted_at
      t.float    :total_charge
      t.string   :status, :limit => 15
      t.integer  :customer_id
      t.integer  :vendor_id
      t.userstamps
      t.timestamps
    end
    add_index  :invoices, [:customer_id]
    add_index  :invoices, [:vendor_id]
    add_column :transport_orders, :invoice_id, :integer
    add_column :companies, :generate_customer_invoices, :boolean
    add_column :companies, :generate_self_billing_invoices, :boolean
  end

  def self.down
    remove_column :companies, :generate_customer_invoices
    remove_column :companies, :generate_self_billing_invoices
    remove_column :transport_orders, :invoice_id
    remove_index  :invoices, [:customer_id]
    remove_index  :invoices, [:vendor_id]
    drop_table :invoices
  end
end
