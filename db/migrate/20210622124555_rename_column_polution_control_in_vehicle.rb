class RenameColumnPolutionControlInVehicle < ActiveRecord::Migration
  def up
    rename_column :vehicles, :polution_control_number, :pollution_control_number if column_exists?(:vehicles,:polution_control_number)
    rename_column :vehicles, :polution_control_expiring_at, :pollution_control_expiring_at if column_exists?(:vehicles,:polution_control_expiring_at)
  end

  def down
    rename_column :vehicles, :pollution_control_number, :polution_control_number if column_exists?(:vehicles,:pollution_control_number)
    rename_column :vehicles, :pollution_control_expiring_at, :polution_control_expiring_at if column_exists?(:vehicles,:pollution_control_expiring_at)
  end
end
