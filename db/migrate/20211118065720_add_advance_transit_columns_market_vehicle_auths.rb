class AddAdvanceTransitColumnsMarketVehicleAuths < ActiveRecord::Migration
  def up
    add_column :market_vehicle_auths, :transit_hours, :integer unless column_exists?(:market_vehicle_auths, :transit_hours)
    add_column :market_vehicle_auths, :advance_hire_percentage, :decimal, :precision=>12, :scale=>3 unless column_exists?(:market_vehicle_auths, :advance_hire_percentage)
    add_column :market_vehicle_auths, :advance_hire_amount, :decimal, :precision=>12, :scale=>3 unless column_exists?(:market_vehicle_auths, :advance_hire_amount)

  end

  def down
    remove_column :market_vehicle_auths, :transit_hours if column_exists?(:market_vehicle_auths, :transit_hours)
    remove_column :market_vehicle_auths, :advance_hire_percentage if column_exists?(:market_vehicle_auths, :advance_hire_percentage)
    remove_column :market_vehicle_auths, :advance_hire_amount if column_exists?(:market_vehicle_auths, :advance_hire_amount)
  end
end
