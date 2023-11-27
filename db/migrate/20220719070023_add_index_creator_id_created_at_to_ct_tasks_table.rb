class AddIndexCreatorIdCreatedAtToCtTasksTable < ActiveRecord::Migration
  def change
  	add_index "ct_tasks", ["creator_id", "created_at"], name: 'idx_ct_tasks_creator_id_created_time'
  end
end
