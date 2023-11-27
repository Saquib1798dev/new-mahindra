class TaskTableIncreaseDatatypeLength < ActiveRecord::Migration
  def self.up
	 change_column :ct_tasks, :trackable_type, :string, :limit => 25
  end

  def self.down
  	change_column :ct_tasks, :trackable_type, :string, :limit => 25
  end
end
