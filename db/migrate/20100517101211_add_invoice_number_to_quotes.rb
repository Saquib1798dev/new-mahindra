class AddInvoiceNumberToQuotes < ActiveRecord::Migration
  def self.up
    add_column :requests, :invoice_number, :string, :limit => 20
  end

  def self.down
    remove_column :requests, :invoice_number
  end
end
