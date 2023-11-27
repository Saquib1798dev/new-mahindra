class CreateEventMasterRecords < ActiveRecord::Migration
  def self.up
    create_table :event_master_records do |t|
      t.string      :name,            :limit => 50
      t.string      :entity_type,     :limit => 50
      t.integer     :sequence_number
      t.boolean     :is_selectable_from_ui, :default => true

      t.integer     :notification_master_record_id
      t.userstamps
      t.timestamps
    end
    add_index :event_master_records, :id
    add_index :event_master_records, :entity_type
  end

  def self.down
    remove_index :event_master_records, :id
    remove_index :event_master_records, :entity_type
    drop_table   :event_master_records
  end
end
