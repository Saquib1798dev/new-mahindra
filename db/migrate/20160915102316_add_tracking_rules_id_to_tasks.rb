class AddTrackingRulesIdToTasks < ActiveRecord::Migration
  def change
    add_column :ct_tasks, :tracking_rule_id, :integer
  end
end
