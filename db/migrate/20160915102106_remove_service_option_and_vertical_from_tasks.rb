class RemoveServiceOptionAndVerticalFromTasks < ActiveRecord::Migration
  def up
    remove_column :ct_tasks, :service_option_id
    remove_column :ct_tasks, :vertical
  end

  def down
  end
end
