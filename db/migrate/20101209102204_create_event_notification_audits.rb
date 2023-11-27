class CreateEventNotificationAudits < ActiveRecord::Migration
  def self.up
    create_table :event_notification_audits do |t|
      t.integer    :event_id
      t.string     :channel_type, :limit => 20
      t.string     :sent_to
      t.boolean    :is_processed
      t.userstamps
      t.timestamps
    end
    add_index :event_notification_audits, :event_id
  end

  def self.down
    remove_index :event_notification_audits, :event_id
    drop_table   :event_notification_audits
  end
end
