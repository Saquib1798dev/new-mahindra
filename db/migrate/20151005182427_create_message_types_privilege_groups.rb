class CreateMessageTypesPrivilegeGroups < ActiveRecord::Migration
  def change
    create_table :message_types_privilege_groups do |t|
      t.string :message_types_list, default: "--- []\n"
      t.integer :privilege_group_id

      t.timestamps
    end
  end
end
