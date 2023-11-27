class AddManuallTripCloseColumnInLanes < ActiveRecord::Migration
  def up
  	add_column :coordinate_pairs, :trip_settlement_required, :boolean, :default => false
  end

  def down
  	remove_column :coordinate_pairs, :trip_settlement_required
  end
end
