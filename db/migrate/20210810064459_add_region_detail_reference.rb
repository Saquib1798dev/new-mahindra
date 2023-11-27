class AddRegionDetailReference < ActiveRecord::Migration
  def up
    add_column :region_details, :reference, :string unless column_exists?(:region_details, :reference)
  end

  def down
    remove_column :region_details, :reference if column_exists?(:region_details, :reference)
  end
end
