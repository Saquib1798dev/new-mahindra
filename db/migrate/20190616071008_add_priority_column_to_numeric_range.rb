class AddPriorityColumnToNumericRange < ActiveRecord::Migration
  def self.up
    add_column   :numeric_ranges, :priority , :integer, default: 10 unless column_exists?(:numeric_ranges, :priority)
  end

  def self.down
    remove_column :numeric_ranges, :priority
  end
end
