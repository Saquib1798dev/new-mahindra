class AddAvoPeriodDateInContract < ActiveRecord::Migration
  def up
  	add_column :contracts, :attached_vehicle_period, :string, :limit => 50
  	add_column :contracts, :free_km_period, :string, :limit => 50
  	Contract.where(billing_cycle_period: 'none').update_all(billing_cycle_period: 'daily')
  end

  def down
    remove_column :contracts, :attached_vehicle_period
    remove_column :contracts, :free_km_period
  	Contract.where(billing_cycle_period: 'daily').update_all(billing_cycle_period: 'none')
  end
end
