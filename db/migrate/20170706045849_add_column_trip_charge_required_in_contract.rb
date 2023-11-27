class AddColumnTripChargeRequiredInContract < ActiveRecord::Migration
  def up
  	add_column :contracts, :trip_level_charge_required, :boolean, :default => false
  end

  def down
  	remove_column :contracts, :trip_level_charge_required
  end
end
