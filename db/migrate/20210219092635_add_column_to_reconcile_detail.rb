class AddColumnToReconcileDetail < ActiveRecord::Migration
    def up
  	add_column :reconcile_details, :start_time, :datetime  unless column_exists?(:reconcile_details, :start_time)
  	add_column :reconcile_details, :user_assigned, :string unless column_exists?(:reconcile_details, :user_assigned)
  end

  def down
  	remove_column :reconcile_details, :start_time     if column_exists?(:reconcile_details, :start_time)
  	remove_column :reconcile_details, :user_assigned  if column_exists?(:reconcile_details, :user_assigned)
  end
end
