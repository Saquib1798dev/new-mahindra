class RemoveIsManualFromCtTaskTypes < ActiveRecord::Migration
  def up
    remove_column "ct_task_types", "is_manual"
  end

  def down
    add_column "ct_task_types", "is_manual", :boolean
  end
end
