class AddNewColumnToPlannedStop < ActiveRecord::Migration
  def up
    add_column :planned_stops, :is_skipped, :boolean unless column_exists?(:planned_stops, :is_skipped)
    add_column :manifest_stops, :is_skipped, :boolean unless column_exists?(:manifest_stops, :is_skipped)
  end

  def down
    remove_column :planned_stops, :is_skipped if column_exists?(:planned_stops, :is_skipped)
    remove_column :manifest_stops, :is_skipped if column_exists?(:manifest_stops, :is_skipped)
  end
end
