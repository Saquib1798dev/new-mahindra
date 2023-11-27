class CreateOperatorLogoutDetails < ActiveRecord::Migration
  def up
  	create_table :operator_logout_details do |t|
      t.integer  :operator_id
      t.integer  :group_id
      t.integer  :shift_id
      t.datetime :logout_time
      t.integer  :pending_task_count
      t.timestamps
      t.userstamps
    end
    add_index  :operator_logout_details, [:operator_id, :group_id]
  end

  def down
  	drop_table :operator_logout_details
  end
end
