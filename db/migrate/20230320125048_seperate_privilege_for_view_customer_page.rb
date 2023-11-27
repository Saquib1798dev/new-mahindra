class SeperatePrivilegeForViewCustomerPage < ActiveRecord::Migration
  def up
    new_cp = CompanyPrivilege.where(name: "can_view_customers", privilege_classification: "Settings").first
    new_cp = CompanyPrivilege.create!(name: "can_view_customers", description: "Can View Customers", privilege_classification: "Settings") unless new_cp.present?
    cp = ["manage_primary_customers", "manage_secondary_customers", "manage_primary_customer_facilities", "can_access_facility_dashboard"]
    
    c_cp = CompanyPrivilege.where(name: cp, privilege_classification: "Settings")

    old_scp = SubscribedCompanyPrivilege.where(company_privilege_id: c_cp.map(&:id)).map(&:company_id).uniq
    old_sp = SubscribedPrivilege.where(privilege_id: c_cp.map(&:id)).map(&:privilege_group_id).uniq

    new_scp = SubscribedCompanyPrivilege.where(company_privilege_id: new_cp&.id).map(&:company_id).uniq
    new_sp = SubscribedPrivilege.where(privilege_id: new_cp&.id).map(&:privilege_group_id).uniq

    scp = old_scp - new_scp
    sp = old_sp - new_sp
    scp.each do |scp_id|
      SubscribedCompanyPrivilege.create!(company_id: scp_id, company_privilege_id: new_cp.id)
    end

    sp.each do |sp_id|
      SubscribedPrivilege.create!(privilege_group_id: sp_id, privilege_id: new_cp.id, privilege_type: "CompanyPrivilege")
    end
    
  end

  def down
    cp = CompanyPrivilege.where(name: "can_view_customers", privilege_classification: "Settings").first
    SubscribedCompanyPrivilege.where(company_privilege_id: cp&.id).map(&:destroy)
    SubscribedPrivilege.where(privilege_id: cp&.id).map(&:destroy)
    cp&.destroy
  end
end
