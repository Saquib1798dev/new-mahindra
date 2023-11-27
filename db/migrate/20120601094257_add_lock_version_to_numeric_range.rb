class AddLockVersionToNumericRange < ActiveRecord::Migration
  def self.up
    add_column   :numeric_ranges,  :lock_version, :integer, :default => 0
  end

  def self.down
    remove_column   :numeric_ranges,  :lock_version
  end
end
