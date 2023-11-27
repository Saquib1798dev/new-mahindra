class AddColumnFastagAndPolutionToVehicle < ActiveRecord::Migration
  def up
    add_column :vehicles, :fastag_number, :string unless column_exists?(:vehicles, :fastag_number)
    add_column :vehicles, :pollution_control_number, :string unless column_exists?(:vehicles, :pollution_control_number)
    add_column :vehicles, :pollution_control_expiring_at, :datetime unless column_exists?(:vehicles, :pollution_control_expiring_at)
  end

  def down
    remove_column(:vehicles, :fastag_number) if column_exists?(:vehicles, :fastag_number)
    remove_column(:vehicles, :pollution_control_number) if column_exists?(:vehicles, :pollution_control_number)
    remove_column(:vehicles, :pollution_control_expiring_at) if column_exists?(:vehicles, :pollution_control_expiring_at)
  end
end
