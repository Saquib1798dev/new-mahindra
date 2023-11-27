class ChangePrivilegeClassificationForDedicatedVehiclePrivileges < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: "can_edit_avo", description: "Can edit Attached Vehicle Order for Challan",
                                privilege_classification: "Consignments").last
    cp.update_attributes(description: "Can Add to or Remove from Dedicated Vehicles",
                        privilege_classification: "Vehicles") if cp.present?
  end

  def down
    cp = CompanyPrivilege.where(name: "can_edit_avo",description: "Can Add to or Remove from Dedicated Vehicles",
                                privilege_classification: "Vehicles").last
    cp.update_attributes(description: "Can edit Attached Vehicle Order for Challan",
                         privilege_classification: "Consignments") if cp.present?
  end
end
