class AddNewColumnToTaskRule < ActiveRecord::Migration
  def self.up
    add_column :task_rules, :facility_type_cotegory_id, :integer unless column_exists?(:task_rules, :facility_type_cotegory_id)
  end

  def self.down
    remove_column :task_rules, :facility_type_cotegory_id if column_exists?(:task_rules, :facility_type_cotegory_id)
  end
end
