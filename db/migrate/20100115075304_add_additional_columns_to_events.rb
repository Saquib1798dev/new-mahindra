class AddAdditionalColumnsToEvents < ActiveRecord::Migration
  def self.up
    add_column :events, :type, :string, :limit => 50
    add_column :events, :reported_by, :string, :limit => 100
    add_column :events, :event_location, :string, :limit => 100
  end

  def self.down
    remove_column :events, :type
    remove_column :events, :reported_by
    remove_column :events, :event_location
  end
end
