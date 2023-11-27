class CreateEventTypesPrivilegeGroups < ActiveRecord::Migration
  def change
    create_table :event_types_privilege_groups do |t|
      t.integer :privilege_group_id
      t.boolean :can_create
      t.integer :event_master_record_id

      t.timestamps
    end
  end
end
