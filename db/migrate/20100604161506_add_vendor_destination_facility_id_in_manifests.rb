class AddVendorDestinationFacilityIdInManifests < ActiveRecord::Migration
  def self.up
    add_column :manifests, :destination_vendor_facility_id, :integer
    add_column :manifests, :destination_vendor_id, :integer
  end

  def self.down
    remove_column :manifests, :destination_vendor_facility_id
    remove_column :manifests, :destination_facility_id
  end
end
