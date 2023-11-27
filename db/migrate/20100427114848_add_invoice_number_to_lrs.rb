class AddInvoiceNumberToLrs < ActiveRecord::Migration
  def self.up
    add_column    :lrs, :invoice_number, :string, :limit => 20
    remove_column :lrs, :total_weight
  end

  def self.down
    remove_column :lrs, :invoice_number
    add_column    :lrs, :total_weight, :float
  end
end
