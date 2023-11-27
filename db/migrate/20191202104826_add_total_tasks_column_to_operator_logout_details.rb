class AddTotalTasksColumnToOperatorLogoutDetails < ActiveRecord::Migration
  def up
  	add_column :operator_logout_details, :closed_task_count, :integer
  end

  def down
  	remove_column :operator_logout_details, :closed_task_count
  end
end
