class ChangeIntToDecimalForRangeInNumericRange < ActiveRecord::Migration
  def self.up
  	change_column :numeric_ranges, :range_1_start, :decimal, :precision=>20, :scale=>0
  	change_column :numeric_ranges, :range_1_end, :decimal, :precision=>20, :scale=>0
  	change_column :numeric_ranges, :range_1_current, :decimal, :precision=>20, :scale=>0
  	change_column :numeric_ranges, :range_2_start, :decimal, :precision=>20, :scale=>0
  	change_column :numeric_ranges, :range_2_end, :decimal, :precision=>20, :scale=>0
  	change_column :numeric_ranges, :range_2_current, :decimal, :precision=>20, :scale=>0
  end

  def self.down
  	change_column :numeric_ranges, :range_1_start, :integer
  	change_column :numeric_ranges, :range_1_end, :integer
  	change_column :numeric_ranges, :range_1_current, :integer
  	change_column :numeric_ranges, :range_2_start, :integer
  	change_column :numeric_ranges, :range_2_end, :integer
  	change_column :numeric_ranges, :range_2_current, :integer
  end
end
