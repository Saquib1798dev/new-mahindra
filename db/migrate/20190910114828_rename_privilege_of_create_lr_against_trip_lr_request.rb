class RenamePrivilegeOfCreateLrAgainstTripLrRequest < ActiveRecord::Migration
  def up
  	cp = CompanyPrivilege.find_by_name("create_lr_against_trip_lr_request")
  	cp.update_attributes!(name: "can_create_consignments_on_manifest_lr", description: "Can create new consignments against Trip Lr")
  end

  def down
  	cp = CompanyPrivilege.find_by_name("can_create_consignments_on_manifest_lr")
  	cp.update_attributes!(name: "create_lr_against_trip_lr_request", description: "Can create LR against Trip's LR")
  end
end
