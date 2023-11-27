class AddDefaultValuesForHolds < ActiveRecord::Migration
  def up
    change_column_default "transport_orders", "hold_on_permits", false
    change_column_default "transport_orders", "hold_on_dacc", false
    change_column_default "transport_orders", "hold_on_discrepancy", false
  end

  def down
  end
end
