class CreateGroupAssignments < ActiveRecord::Migration
  def change
    create_table :group_assignments do |t|
      t.integer :user_id
      t.integer :group_id
      t.userstamps
      t.timestamps
    end
  end
end
