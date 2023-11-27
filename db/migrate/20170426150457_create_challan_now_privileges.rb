class CreateChallanNowPrivileges < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(:name => "create_challan_against_consignment", :description => "Can create challan against consignment", privilege_classification: "Consignments")
  end

  def down
    CompanyPrivilege.find_by_name("create_challan_against_consignment").try(:destroy)
  end
end
