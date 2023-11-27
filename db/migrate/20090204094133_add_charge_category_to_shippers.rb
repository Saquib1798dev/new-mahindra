class AddChargeCategoryToShippers < ActiveRecord::Migration
  def self.up
    add_column :companies, :shipper_charge_category_id, :integer
  end

  def self.down
    remove_column :companies, :shipper_charge_category_id
  end
end
