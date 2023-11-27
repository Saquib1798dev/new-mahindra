class AddNewPrivilegeConsignorConsigneeAdvanceSearch < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_create_new_consignor_consignee",description: "Can Create New Consignor/Consignee", privilege_classification: "Consignments") unless CompanyPrivilege.find_by_name("can_create_new_consignor_consignee").present?
  end

  def down
    CompanyPrivilege.find_by_name("can_create_new_consignor_consignee").map(&:destroy)
  end
end
