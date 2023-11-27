class AddIsDisabledColumnToNumericRange < ActiveRecord::Migration
  def self.up
    add_column   :numeric_ranges, :is_disabled , :boolean, :default => false
  end

  def self.down
    remove_column :numeric_ranges, :is_disabled
  end
end
