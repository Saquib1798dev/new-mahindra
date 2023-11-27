class CreateRevisionTaskTypes < ActiveRecord::Migration
  def change
    create_table :revision_task_types do |t|
      t.integer :revision_type_id
      t.integer :task_type_id
      t.userstamps
      t.timestamps
    end
  end
end
