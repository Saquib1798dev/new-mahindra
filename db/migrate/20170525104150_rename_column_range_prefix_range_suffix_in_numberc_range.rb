class RenameColumnRangePrefixRangeSuffixInNumbercRange < ActiveRecord::Migration
  def self.up
    rename_column :numeric_ranges, :range_prefix, :range_prefix_1
    rename_column :numeric_ranges, :range_suffix, :range_suffix_1
  end

  def self.down
    rename_column :numeric_ranges, :range_prefix_1, :range_prefix
    rename_column :numeric_ranges, :range_suffix_1, :range_suffix
  end
end
