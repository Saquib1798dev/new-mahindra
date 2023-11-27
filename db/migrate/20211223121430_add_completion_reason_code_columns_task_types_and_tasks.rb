class AddCompletionReasonCodeColumnsTaskTypesAndTasks < ActiveRecord::Migration
  def up
    add_column :ct_task_types, :completion_reason_category_code_type, :string unless column_exists?(:ct_task_types, :completion_reason_category_code_type)
    add_column :ct_task_types, :rejection_reason_category_code_type, :string unless column_exists?(:ct_task_types, :rejection_reason_category_code_type)
    add_column :ct_tasks, :closing_reason_code_id, :integer unless column_exists?(:ct_tasks, :closing_reason_code_id)
  end

  def down
    remove_column :ct_task_types, :completion_reason_category_code_type if column_exists?(:ct_task_types, :completion_reason_category_code_type)
    remove_column :ct_task_types, :rejection_reason_category_code_type if column_exists?(:ct_task_types, :rejection_reason_category_code_type)
    remove_column :ct_tasks, :closing_reason_code_id if column_exists?(:ct_tasks, :closing_reason_code_id)
  end
end
