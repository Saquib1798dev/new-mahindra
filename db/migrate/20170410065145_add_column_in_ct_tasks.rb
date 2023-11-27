class AddColumnInCtTasks < ActiveRecord::Migration
  def self.up
  	add_column :ct_tasks, :creator_id, :integer
  	add_column :ct_tasks, :updater_id, :integer
  	add_column :ct_tasks, :hold_type_id, :integer
  end

  def self.down
  	remove_column :ct_tasks, :creator_id
  	remove_column :ct_tasks, :updater_id
  	remove_column :ct_tasks, :hold_type_id
  end
end
