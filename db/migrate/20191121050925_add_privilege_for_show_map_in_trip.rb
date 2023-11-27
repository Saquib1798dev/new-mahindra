class AddPrivilegeForShowMapInTrip < ActiveRecord::Migration
  def up
	CompanyPrivilege.create(:name => "show_route_map", :description => "Show Route Map", privilege_classification: "Manifests")
  end

  def down
  	CompanyPrivilege.find_by_name("show_route_map").try(:destroy)
  end
end
