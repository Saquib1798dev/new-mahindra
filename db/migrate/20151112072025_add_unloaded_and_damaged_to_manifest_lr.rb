class AddUnloadedAndDamagedToManifestLr < ActiveRecord::Migration
  def change
    add_column :manifest_lrs, :units_unloaded, :decimal
    add_column :manifest_lrs, :units_damaged, :decimal
    add_column :manifest_lrs, :units_short, :decimal
  end
end
