class AddOccurredAtInEvents < ActiveRecord::Migration
  def self.up
    add_column :events, :occurred_at, :datetime
    rename_column :events, :type, :event_type
  end

  def self.down
    remove_column :events, :occurred_at
    rename_column :events, :event_type, :type
  end
end
