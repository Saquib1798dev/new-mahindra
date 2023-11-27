class AddSubTaskExistsColumnToCtTasks < ActiveRecord::Migration
  def self.up
  	add_column :ct_tasks, :sub_task_exists, :boolean
  end

  def self.down
  	remove_column :ct_tasks, :sub_task_exists
  end
end
