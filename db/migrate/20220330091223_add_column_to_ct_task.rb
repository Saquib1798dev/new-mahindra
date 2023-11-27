class AddColumnToCtTask < ActiveRecord::Migration
  def self.up
    add_column :ct_tasks, :hold_id, :integer      unless column_exists?(:ct_tasks, :hold_id)
    add_column :ct_tasks, :task_rule_id, :integer unless column_exists?(:ct_tasks, :task_rule_id)
  end

  def self.down
    remove_column :ct_tasks, :hold_id      if column_exists?(:ct_tasks, :hold_id)
    remove_column :ct_tasks, :task_rule_id if column_exists?(:ct_tasks, :task_rule_id)
  end
end
