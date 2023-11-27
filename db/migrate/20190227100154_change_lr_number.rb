class ChangeLrNumber < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "can_change_lr_number", description: "Can Change Lr Number", privilege_classification: "Consignments")
  end

  def down
  	 CompanyPrivilege.where(name: "can_change_lr_number", description: "Can Change Lr Number", privilege_classification: "Consignments").map(&:destroy)
  end
end
