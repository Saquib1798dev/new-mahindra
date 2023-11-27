class AddEventMasterRecordIdInEvents < ActiveRecord::Migration
  def self.up
    add_column :events, :event_master_record_id, :integer
    add_column :events, :is_notifiable, :boolean, :default => false
  end

  def self.down
    remove_column :events, :is_notifiable
    remove_column :events, :event_master_record_id
  end
end
