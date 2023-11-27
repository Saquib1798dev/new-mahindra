class AddAutoTrackToTaskType < ActiveRecord::Migration
  def change
    add_column :ct_task_types, :auto_track_required, :boolean, default: false
    add_index "ct_tasks", ["task_type_id", "status", "start_no_earlier_than"], name: 'idx_ct_tasks_task_type_id_status_start_time'
  end
end
