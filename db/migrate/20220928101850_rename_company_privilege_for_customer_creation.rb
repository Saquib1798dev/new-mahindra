class RenameCompanyPrivilegeForCustomerCreation < ActiveRecord::Migration
  def change
    CompanyPrivilege.find_by_name("can_create_new_consignor_consignee").destroy if CompanyPrivilege.find_by_name("can_create_new_consignor_consignee").present?
    CompanyPrivilege.create(name: "can_create_new_consignor_consignee",description: "Can Create New Consignor/Consignee using Advance Search", privilege_classification: "Consignments") 
  
    CompanyPrivilege.find_by_name("can_create_new_shipper").destroy if CompanyPrivilege.find_by_name("can_create_new_shipper").present?
    CompanyPrivilege.create(name: "can_create_new_shipper",description: "Can Create New Shipper using Advance Search", privilege_classification: "Consignments") 
  end

end
