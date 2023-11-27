class AddClosedAtToTasks < ActiveRecord::Migration
  def change
    add_column :ct_tasks, :closed_at, :datetime
    add_column :ct_sub_tasks, :closed_at, :datetime
  end
end
