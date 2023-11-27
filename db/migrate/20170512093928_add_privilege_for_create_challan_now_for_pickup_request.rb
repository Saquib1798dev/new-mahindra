class AddPrivilegeForCreateChallanNowForPickupRequest < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(:name => "create_challan_against_request", :description => "Can create challan against Request", privilege_classification: "Pick up Request")
  end

  def down
    CompanyPrivilege.find_by_name("create_challan_against_request").try(:destroy)
  end
end
