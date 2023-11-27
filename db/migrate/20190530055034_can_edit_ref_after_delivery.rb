class CanEditRefAfterDelivery < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "can_edit_ref_after_delivery", description: "Can Edit Ref After Delivery", privilege_classification: "Consignments")
  end

  def down
  	CompanyPrivilege.where(name: "can_edit_ref_after_delivery", description: "Can Edit Ref After Delivery", privilege_classification: "Consignments").map(&:destroy)
  end
end
