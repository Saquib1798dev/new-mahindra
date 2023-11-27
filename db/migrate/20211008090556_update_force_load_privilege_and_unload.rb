class UpdateForceLoadPrivilegeAndUnload < ActiveRecord::Migration
  def up
    unload_privilege = CompanyPrivilege.where(name: 'can_force_unload_consignments', description: 'Can force unload trip', privilege_classification: 'Consignments').last
    unload_privilege.update_attributes!(name: 'can_force_unload_trip', description: "Can force unload trip") if unload_privilege.present?
    
    CompanyPrivilege.create(name: "can_force_load_trip", description: "Can force load trip", privilege_classification: 'Consignments') unless CompanyPrivilege.find_by_name("can_force_load_trip").present?
    
    load_privilege = CompanyPrivilege.where(name: "can_force_load_trip", description: "Can force load trip", privilege_classification: 'Consignments').last
    
    if unload_privilege.present? && load_privilege.present?
      unload_privilege.subscribed_company_privileges.map(&:company).each do |_company|
        SubscribedCompanyPrivilege.create(company_id: _company.id, company_privilege_id: load_privilege.id) unless SubscribedCompanyPrivilege.where(company_id: _company.id, company_privilege_id: load_privilege.id).present?
      end
    
      unload_privilege.subscribed_privileges.each do |subscribed_privilege|
        SubscribedPrivilege.create(privilege_group_id: subscribed_privilege.privilege_group_id, privilege_id: load_privilege.id, privilege_type: "CompanyPrivilege") unless SubscribedPrivilege.where(privilege_group_id: subscribed_privilege.privilege_group_id, privilege_id: load_privilege.id, privilege_type: "CompanyPrivilege").present?
      end
    end
  end

  def down
    cp = CompanyPrivilege.where(name: 'can_force_unload_trip', description: 'Can force unload trip', privilege_classification: 'Consignments').last
    cp.update_attributes!(name: 'can_force_unload_consignments', description: 'Can force unload trip') if cp.present?
    
    CompanyPrivilege.find_by_name("can_force_load_trip").try(:destroy)
  end
end
