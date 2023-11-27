class CreateCtSubTasks < ActiveRecord::Migration
  def change
    create_table :ct_sub_tasks do |t|
      t.integer :task_id
      t.integer :sub_trackable_id
      t.string :sub_trackable_type, limit: 10

      t.timestamps
    end
  end
end
