class AddNewColumnToCtTask < ActiveRecord::Migration
   def self.up
    add_column :ct_tasks, :vehicle_check_in_approval_task_type_id, :integer
  end

  def self.down
    remove_column :ct_tasks, :vehicle_check_in_approval_task_type_id
  end
end
