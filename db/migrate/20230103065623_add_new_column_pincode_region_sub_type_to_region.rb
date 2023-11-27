class AddNewColumnPincodeRegionSubTypeToRegion < ActiveRecord::Migration
  def up
    add_column :regions, :region_sub_type, :string, {:limit => 255} unless column_exists?(:regions, :region_sub_type)
  end

  def down
    remove_column :regions, :region_sub_type if column_exists?(:regions, :region_sub_type)
  end
end
