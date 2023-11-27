class AddColumnPredefinedStopInManifestStop < ActiveRecord::Migration
  def up
    add_column :manifest_stops, :is_predefined_stop, :boolean, default: false unless column_exists?(:manifest_stops, :is_predefined_stop)
  end

  def down
    remove_column :manifest_stops, :is_predefined_stop if column_exists?(:manifest_stops, :is_predefined_stop)
  end
end
