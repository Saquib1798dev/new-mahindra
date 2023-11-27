class AddReconcileReasonCodeIdColumnReconcileDetail < ActiveRecord::Migration
  def up
  	add_column :reconcile_details, :reconcile_reason_code, :string unless column_exists?(:reconcile_details,:reconcile_reason_code)
  end

  def down
  	remove_column :reconcile_details, :reconcile_reason_code if column_exists?(:reconcile_details,:reconcile_reason_code)
  end
end
