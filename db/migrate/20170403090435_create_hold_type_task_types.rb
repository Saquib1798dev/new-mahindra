class CreateHoldTypeTaskTypes < ActiveRecord::Migration
  def change
    create_table :hold_type_task_types do |t|
      t.integer :hold_type_id
      t.integer :task_type_id
      t.string :status, default: "Active"
      t.userstamps
      t.timestamps
    end
  end
end
