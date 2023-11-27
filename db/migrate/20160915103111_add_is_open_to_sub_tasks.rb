class AddIsOpenToSubTasks < ActiveRecord::Migration
  def change
    add_column :ct_sub_tasks, :is_open, :boolean, default: true
  end
end
