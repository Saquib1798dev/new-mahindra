class PrivilegeForEditDoNumber < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_edit_do_number", description: "Can edit Delivery order number", privilege_classification: "Consignments") unless CompanyPrivilege.where(name: "can_edit_do_number").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "can_edit_do_number", description: "Can edit Delivery order number", privilege_classification: "Consignments")
    cp.map(&:destroy) if cp.present?
  end
end
