class AddConsignmentTypeColumnNumericRanges < ActiveRecord::Migration
  def up
    add_column :numeric_ranges, :consignment_type, :string unless column_exists?(:numeric_ranges, :consignment_type) 
  end

  def down
    remove_column :numeric_ranges, :consignment_type if column_exists?(:numeric_ranges, :consignment_type) 
  end
end
