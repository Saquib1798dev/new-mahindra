class AddCanModifyAvoForChallanPrivilege < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_edit_avo",
                            description: "Can edit Attached Vehicle Order for Challan",
                            privilege_classification: "Consignments")
  end

  def down
    CompanyPrivilege.where(name: "can_edit_avo",
                           description: "Can edit Attached Vehicle Order for Challan",
                           privilege_classification: "Consignments").map(&:destroy)
  end
end
