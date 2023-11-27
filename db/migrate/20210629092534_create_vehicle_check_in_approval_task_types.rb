class CreateVehicleCheckInApprovalTaskTypes < ActiveRecord::Migration
  def change
    create_table :vehicle_check_in_approval_task_types do |t|
      t.integer :vehicle_check_type_id
      t.integer :task_type_id
      t.boolean :is_editable
      t.boolean :is_default

      t.timestamps
    end
  end

  def down
    if table_exists?(:vehicle_check_in_approval_task_types)
      drop_table :vehicle_check_in_approval_task_types
    end
  end
end
