class AddUnloadedAtAndDispatchAtToPlannedStops < ActiveRecord::Migration
  def change
  	add_column :planned_stops, :unloaded_at, :datetime
    add_column :planned_stops, :dispatch_at, :datetime
  end
end
