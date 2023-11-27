class AddCanRemoveDosPermission < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "can_remove_dos_consignment", description: "Can Remove DOs", privilege_classification: "Consignments")
  end

  def down
  	CompanyPrivilege.find_by_name('can_remove_dos_consignment').try(:destroy)
  end
end
