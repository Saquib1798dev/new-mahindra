class ForceUndoloadCompanyPrivilege < ActiveRecord::Migration
  def up
    load_privilege = CompanyPrivilege.where(name: "can_force_undo_loaded_consignment_or_packages_to_trip").last
    CompanyPrivilege.create(name: "can_force_undo_loaded_consignment_or_packages_to_trip", description: "Can force undo loaded consignment/packages to trip", privilege_classification: 'Manifests') if load_privilege.blank?    
  end

  def down
    CompanyPrivilege.where(name: "can_force_undo_loaded_consignment_or_packages_to_trip").map(&:destroy)
  end
end
