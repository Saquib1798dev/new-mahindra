class CreateChallanNowPrivilegeForManifest < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(:name => "create_challan_against_trip", :description => "Can create challan against trip", privilege_classification: "Manifests")
  end

  def down
    CompanyPrivilege.find_by_name("create_challan_against_trip").try(:destroy)
  end
end
