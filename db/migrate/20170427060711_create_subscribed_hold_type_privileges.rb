class CreateSubscribedHoldTypePrivileges < ActiveRecord::Migration
  def change
    create_table :subscribed_hold_type_privileges do |t|
      t.integer :hold_type_id
      t.integer :company_privilege_id
      t.userstamps
      t.timestamps
    end
  end
end
