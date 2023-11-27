class CreateNotifiableEventsPrivilegeGroups < ActiveRecord::Migration
  def change
    create_table :notifiable_events_privilege_groups do |t|
      t.integer :privilege_group_id
      t.integer :notification_master_record_id

      t.timestamps
    end
  end
end
