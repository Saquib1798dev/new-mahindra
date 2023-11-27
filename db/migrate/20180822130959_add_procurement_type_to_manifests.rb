class AddProcurementTypeToManifests < ActiveRecord::Migration
  def change
    add_column :manifests, :procurement_type, :string
  end
end
