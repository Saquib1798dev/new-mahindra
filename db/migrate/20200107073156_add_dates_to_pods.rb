class AddDatesToPods < ActiveRecord::Migration
  def self.up
   add_column :pods, :pod_notes, :text unless column_exists?(:pods, :pod_notes)
   add_column :pods, :received_at_branch_date, :datetime unless column_exists?(:pods, :received_at_branch_date)
   add_column :pods, :dispatched_date, :datetime unless column_exists?(:pods, :dispatched_date)
   add_column :pods, :received_by_commercial_date, :datetime unless column_exists?(:pods, :received_by_commercial_date)
   add_column :pods, :closed_date, :datetime unless column_exists?(:pods, :closed_date)
  end

  def self.down
   remove_column :pods, :pod_notes
   remove_column :pods, :received_at_branch_date
   remove_column :pods, :dispatched_date
   remove_column :pods, :received_by_commercial_date
   remove_column :pods, :closed_date
  end
end
