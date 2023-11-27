class AddPickupAndDropCompaniesToConsignment < ActiveRecord::Migration
  def self.up
    add_column :consignments, :pickup_company_id, :integer
    add_column :consignments, :drop_company_id, :integer
  end

  def self.down
    remove_column :consignments, :pickup_company_id
    remove_column :consignments, :drop_company_id
  end
end
