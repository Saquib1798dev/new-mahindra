class EditConsignmentBeforeDispatch < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "edit_consignment_before_dispatch", description: "Can edit consignment before dispatch", privilege_classification: "Consignments")
  end

  def down
  	CompanyPrivilege.where(name: "edit_consignment_before_dispatc", description: "Can edit consignment before dispatch", privilege_classification: "Consignments").map(&:destroy)
  end
end
