class AddInvoiceCycleToCompany < ActiveRecord::Migration
  def self.up
    add_column :companies, :invoice_cycle, :string, :limit => 24
  end

  def self.down
    remove_column :companies, :invoice_cycle
  end
end
