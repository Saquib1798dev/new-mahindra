class AddNewColumnProcurementNoteToManifest < ActiveRecord::Migration
  def up
    add_column :manifests, :procurement_notes, :string unless column_exists?(:manifests, :procurement_notes)
  end

  def down
    remove_column :manifests, :procurement_notes if column_exists?(:manifests, :procurement_notes)
  end
end
