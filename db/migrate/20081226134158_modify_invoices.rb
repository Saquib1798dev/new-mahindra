class ModifyInvoices < ActiveRecord::Migration
  def self.up
    remove_column :invoices, :transporter
    add_column :invoices, :transporter_id, :integer
    add_column :invoices, :paying_party_id, :integer
  end

  def self.down
    remove_column :invoices, :paying_party_id
    remove_column :invoices, :transporter_id
    add_column :invoices, :transporter, :string
  end
end
