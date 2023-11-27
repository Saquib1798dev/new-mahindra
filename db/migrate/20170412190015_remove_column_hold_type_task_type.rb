class RemoveColumnHoldTypeTaskType < ActiveRecord::Migration
  def self.up
  	remove_column :hold_type_task_types, :status
  end

  def self.down
  end
end
