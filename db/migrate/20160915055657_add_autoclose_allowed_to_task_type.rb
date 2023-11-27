class AddAutocloseAllowedToTaskType < ActiveRecord::Migration
  def change
    add_column :ct_task_types, :autoclose_allowed, :boolean, default: false
  end
end
