class CreateTaskAssignments < ActiveRecord::Migration
  def change
    create_table :task_assignments do |t|
      t.integer :user_id
      t.integer :task_type_id
      t.userstamps
      t.timestamps
    end
  end
end
