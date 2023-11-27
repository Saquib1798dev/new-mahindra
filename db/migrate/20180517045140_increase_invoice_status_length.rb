class IncreaseInvoiceStatusLength < ActiveRecord::Migration
  def up
    change_column :invoices, :status, :string, :limit => 64
  end

  def down
    change_column :invoices, :status, :string, :limit => 15
  end
end
