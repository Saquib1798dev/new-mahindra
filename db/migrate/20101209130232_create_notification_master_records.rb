class CreateNotificationMasterRecords < ActiveRecord::Migration
  def self.up
    create_table :notification_master_records do |t|
      t.string      :name,            :limit => 100
      t.integer     :sequence_number

      t.string      :category,        :limit => 50
      t.userstamps
      t.timestamps
    end
    add_index :notification_master_records, :id
  end

  def self.down
    drop_table :notification_master_records
  end
end
