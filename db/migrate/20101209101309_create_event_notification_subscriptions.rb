class CreateEventNotificationSubscriptions < ActiveRecord::Migration
  def self.up
    create_table :event_notification_subscriptions do |t|
      t.integer     :notification_master_record_id
      t.integer     :company_id
      t.string      :role_type, :limit => 50
      t.string      :company_role_type, :limit => 20
      t.boolean     :by_email
      t.boolean     :by_sms
      t.boolean     :by_shipx_message
      t.userstamps
      t.timestamps
    end
    add_index  :event_notification_subscriptions, :notification_master_record_id, :name => 'index_notification_subscriptions_master_id'
    add_index  :event_notification_subscriptions, :company_id
  end

  def self.down
    execute "ALTER TABLE `event_notification_subscriptions` DROP INDEX `index_notification_subscriptions_master_id`"
    remove_index  :event_notification_subscriptions, :company_id
    drop_table    :event_notification_subscriptions
  end
end
