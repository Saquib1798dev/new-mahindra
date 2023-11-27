class AddNewColumnReApprovalTaskIdToTask < ActiveRecord::Migration
  def self.up
    add_column :ct_tasks, :reapproval_task_id, :string unless column_exists?(:ct_tasks, :reapproval_task_id)
  end

  def self.down
    remove_column :ct_tasks, :reapproval_task_id if column_exists?(:ct_tasks, :reapproval_task_id)
  end
end
