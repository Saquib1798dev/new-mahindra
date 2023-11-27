class IncreaseSizeOfStatusInTasksTable < ActiveRecord::Migration
  def up
    change_column :ct_tasks, :status, :string, limit: 15
  end

def down
  change_column :ct_tasks, :status, :string, limit: 10
  end
end
