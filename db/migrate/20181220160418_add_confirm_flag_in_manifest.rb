class AddConfirmFlagInManifest < ActiveRecord::Migration
  def up
  	add_column :manifests, :is_confirmed, :boolean, :default => false
  	CompanyPrivilege.create(name: "confirm_manifest_before_dispatch", description: "Can Confirm Manifest before Dispatch", privilege_classification: "Manifests")
  end

  def down
  	remove_column :manifests, :is_confirmed
  	CompanyPrivilege.find_by_name(name: "confirm_manifest_before_dispatch").try(:destroy)
  end
end
