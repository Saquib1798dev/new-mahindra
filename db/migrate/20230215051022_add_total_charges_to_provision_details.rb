class AddTotalChargesToProvisionDetails < ActiveRecord::Migration
  def change
    add_column :provision_details, :total_charges, :decimal, :precision => 12, :scale => 3

  end

  def self.down
    remove_column  :provision_details, :total_charges
  end
end
