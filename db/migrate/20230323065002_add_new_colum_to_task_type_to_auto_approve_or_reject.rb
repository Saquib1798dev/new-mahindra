class AddNewColumToTaskTypeToAutoApproveOrReject < ActiveRecord::Migration
  def up
    add_column :ct_task_types, :auto_approve_or_complete_allowed, :boolean, default: false unless column_exists?(:ct_task_types, :auto_approve_or_complete_allowed)
    add_column :ct_task_types, :auto_reject_allowed,              :boolean, default: false unless column_exists?(:ct_task_types, :auto_reject_allowed)
    add_column :ct_task_types, :auto_close_reason_code_id,:integer unless column_exists?(:ct_task_types, :auto_close_reason_code_id)
    add_column :ct_task_types, :auto_close_after_hours, :integer   unless column_exists?(:ct_task_types, :auto_close_after_hours)
    add_column :ct_tasks, :auto_close_after, :datetime             unless column_exists?(:ct_tasks, :auto_close_after)
  end

  def down
    remove_column :ct_task_types, :auto_approve_or_complete_allowed if column_exists?(:ct_task_types, :auto_approve_or_complete_allowed)
    remove_column :ct_task_types, :auto_reject_allowed              if column_exists?(:ct_task_types, :auto_reject_allowed)
    remove_column :ct_task_types, :auto_close_reason_code_id        if column_exists?(:ct_task_types, :auto_close_reason_code_id)
    remove_column :ct_task_types, :auto_close_after_hours           if column_exists?(:ct_task_types, :auto_close_after_hours)
    remove_column :ct_tasks, :auto_close_after                      if column_exists?(:ct_tasks, :auto_close_after)
  end
end
