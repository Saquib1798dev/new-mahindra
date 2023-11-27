class AddCompanyPrivilegeForConsignmentsToAddNewShipper < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_create_new_shipper",description: "Can Create New Shipper", privilege_classification: "Consignments") unless CompanyPrivilege.find_by_name("can_create_new_shipper").present?
  end

  def down
    CompanyPrivilege.find_by_name("can_create_new_shipper").map(&:destroy)
  end
end
