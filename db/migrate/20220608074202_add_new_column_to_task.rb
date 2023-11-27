class AddNewColumnToTask < ActiveRecord::Migration
  def self.up
    add_column :ct_tasks, :execution_status, :string unless column_exists?(:ct_tasks, :execution_status)
  end

  def self.down
    remove_column :ct_tasks, :execution_status if column_exists?(:ct_tasks, :execution_status)
  end
end
