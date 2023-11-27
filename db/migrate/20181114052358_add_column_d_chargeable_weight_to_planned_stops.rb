class AddColumnDChargeableWeightToPlannedStops < ActiveRecord::Migration
  def up 
    add_column :planned_stops, :d_chargeable_weight, :decimal, :precision =>12, :scale => 3 unless column_exists?(:planned_stops, :d_chargeable_weight)
  end

  def down
    remove_column :planned_stops, :d_chargeable_weight if column_exists?(:planned_stops, :d_chargeable_weight)
  end
end
