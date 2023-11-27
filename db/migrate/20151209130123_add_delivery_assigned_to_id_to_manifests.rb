class AddDeliveryAssignedToIdToManifests < ActiveRecord::Migration
  def change
    add_column :manifests, :delivery_user_id, :integer
  end
end
