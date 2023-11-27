class RenamePrivilegeCanForceLoadTrip < ActiveRecord::Migration
  def up
    load_privilege = CompanyPrivilege.where(name: "can_force_load_trip", description: "Can force load trip", privilege_classification: 'Consignments').last
    load_privilege.update_attributes!(name: "can_force_load_consignment_or_packages_to_trip", description: "Can force load consignment/packages to trip", privilege_classification: 'Manifests') if load_privilege.present?
    
    unload_privilege = CompanyPrivilege.where(name: 'can_force_unload_trip', description: 'Can force unload trip', privilege_classification: 'Consignments').last
    unload_privilege.update_attributes!(privilege_classification: 'Manifests') if unload_privilege.present?
   
    unload_consignment = CompanyPrivilege.where(name: "can_force_unload_consignment_from_trip", description: "Can force unload consignment from trip", privilege_classification: "Consignments").last
    unload_consignment.update_attributes!(privilege_classification: 'Manifests') if unload_consignment.present?
  end

  def down
    load_privilege = CompanyPrivilege.where(name: "can_force_load_consignment_or_packages_to_trip", description: "Can force load consignment/packages to trip", privilege_classification: 'Manifests').last
    load_privilege.update_attributes!(name: "can_force_load_trip", description: "Can force load trip", privilege_classification: 'Consignments') if load_privilege.present?
    
    unload_privilege = CompanyPrivilege.where(name: 'can_force_unload_trip', description: 'Can force unload trip', privilege_classification: 'Manifests').last
    unload_privilege.update_attributes!(privilege_classification: 'Consignments') if unload_privilege.present?

    unload_consignment = CompanyPrivilege.where(name: "can_force_unload_consignment_from_trip", description: "Can force unload consignment from trip", privilege_classification: "Manifests").last
    unload_consignment.update_attributes!(privilege_classification: 'Consignments') if unload_consignment.present?
  end
end
