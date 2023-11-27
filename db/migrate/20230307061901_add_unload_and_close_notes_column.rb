class AddUnloadAndCloseNotesColumn < ActiveRecord::Migration
  def up
    add_column :manifests, :close_notes, :string unless column_exists?(:manifests, :close_notes)
    add_column :planned_stops, :unload_notes, :string unless column_exists?(:planned_stops, :unload_notes)
  end

  def down
    remove_column :manifests, :close_notes if column_exists?(:manifests, :close_notes)
    remove_column :planned_stops, :unload_notes if column_exists?(:planned_stops, :unload_notes)
  end
end
