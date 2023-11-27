class CreatePrivilegeGroups < ActiveRecord::Migration
  def self.up
    create_table :privilege_groups do |t|
      t.integer :company_id
      t.string  :name, :size => 25
      t.userstamps
      t.timestamps
    end

    create_table :subscribed_privileges do |t|
      t.integer :privilege_group_id
      t.integer :privilege_id
      t.userstamps
      t.timestamps
    end
    add_column :users, :privilege_group_id, :integer

    User.all.map{|u| u.privilege_group_id = 0; u.save}
  end

  def self.down
    remove_column :users, :privilege_group_id
    drop_table :subscribed_privileges
    drop_table :privilege_groups
  end
end
