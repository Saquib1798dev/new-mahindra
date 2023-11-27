class AddPrivilegeForEditConsignmentAfterDelivery < ActiveRecord::Migration
  def up
  	 CompanyPrivilege.create(name: "edit_consignment_after_delivery", description: "Can edit Consignment after delivery", privilege_classification: "Consignments") unless CompanyPrivilege.where(name: "edit_consignment_after_delivery", description: "Can edit Consignment after delivery", privilege_classification: "Consignments").present?
  end

  def down
  	cp = CompanyPrivilege.where(name: "edit_consignment_after_delivery", description: "Can edit Consignment after delivery", privilege_classification: "Consignments")
  	cp.map(&:destroy) if cp.present?
  end
end
