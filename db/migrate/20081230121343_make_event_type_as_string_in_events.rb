class MakeEventTypeAsStringInEvents < ActiveRecord::Migration
  def self.up
    change_column :events, :event_type, :string, :limit => 10
  end

  def self.down
    change_column :events, :event_type, :integer
  end
end
