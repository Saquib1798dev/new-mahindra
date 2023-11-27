class AddIndexesOnSubTasksAndTaskAudits < ActiveRecord::Migration
  def up
    add_index "ct_sub_tasks", ["task_id"]
    add_index "ct_task_audits", ["task_id"]
  end

  def down
    remove_index "ct_sub_tasks", ["task_id"]
    remove_index "ct_task_audits", ["task_id"]
  end
end
