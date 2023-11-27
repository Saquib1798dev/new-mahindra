class AddColumnPrefix2AndSuffix2ToNumericRanges < ActiveRecord::Migration
  def self.up
    add_column :numeric_ranges, :range_prefix_2, :string, :limit => 15
    add_column :numeric_ranges, :range_suffix_2, :string, :limit => 15
  end

  def self.down
    remove_column :numeric_ranges, :range_prefix_2
    remove_column :numeric_ranges, :range_suffix_2
  end
end
