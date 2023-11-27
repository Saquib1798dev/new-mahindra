class PrivilegeForEditEwayBill < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_manage_ewaybill_exceptions", description: "Can Manage EwayBill Exceptions", privilege_classification: "Consignments") unless CompanyPrivilege.where(name: "can_manage_ewaybill_exceptions").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "can_manage_ewaybill_exceptions", description: "Can Manage EwayBill Exceptions", privilege_classification: "Consignments")
    cp.map(&:destroy) if cp.present?
  end
end
