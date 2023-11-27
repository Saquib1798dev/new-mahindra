class AddFlagToPlannedAStops < ActiveRecord::Migration
  def up
    add_column :planned_stops, :manually_added_stop, :boolean, default: false unless column_exists?(:planned_stops, :manually_added_stop)
  end

  def down
    remove_column :planned_stops, :manually_added_stop if column_exists?(:planned_stops, :manually_added_stop)
  end
end
