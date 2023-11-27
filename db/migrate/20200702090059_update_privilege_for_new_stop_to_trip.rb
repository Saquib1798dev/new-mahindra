class UpdatePrivilegeForNewStopToTrip < ActiveRecord::Migration
  def up
  	 cp = CompanyPrivilege.where(name: "can_add_new_stop_to_linehaul_trip", description: "Can Add New Stop To Linehaul Trip", privilege_classification: "Manifests").first
  	 cp.update_attributes!(name: "can_add_new_stop_to_trip", description: "Can Add New Stop To Trip") if cp.present?
  end

  def down
  end
end
