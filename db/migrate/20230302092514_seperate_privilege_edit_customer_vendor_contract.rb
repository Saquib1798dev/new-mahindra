class SeperatePrivilegeEditCustomerVendorContract < ActiveRecord::Migration
  def up
    new_c_cp = (CompanyPrivilege.find_by_name("edit_customer_contract") || CompanyPrivilege.create!(name: "edit_customer_contract", description: "Can edit Customer Contract", privilege_classification: "Freight Billing"))
    new_v_cp = (CompanyPrivilege.find_by_name("edit_vendor_contract") || CompanyPrivilege.create!(name: "edit_vendor_contract", description: "Can edit Vendor Contract", privilege_classification: "Freight Billing"))

    c_cp = CompanyPrivilege.where(name: "view_customer_contract", privilege_classification: "Freight Billing").first
    v_cp = CompanyPrivilege.where(name: "view_vendor_contract", privilege_classification: "Freight Billing").first

    c_scp = SubscribedCompanyPrivilege.where(company_privilege_id: c_cp.id).map(&:company_id).uniq
    c_sp  = SubscribedPrivilege.where(privilege_id: c_cp.id).map(&:privilege_group_id).uniq

    new_c_scp = SubscribedCompanyPrivilege.where(company_privilege_id: new_c_cp.id).map(&:company_id).uniq
    new_c_sp  = SubscribedPrivilege.where(privilege_id: new_c_cp.id).map(&:privilege_group_id).uniq

    v_scp = SubscribedCompanyPrivilege.where(company_privilege_id: v_cp.id).map(&:company_id).uniq
    v_sp = SubscribedPrivilege.where(privilege_id: v_cp.id).map(&:privilege_group_id).uniq

    new_v_scp = SubscribedCompanyPrivilege.where(company_privilege_id: new_v_cp).map(&:company_id).uniq
    new_v_sp  = SubscribedPrivilege.where(privilege_id: new_v_cp).map(&:privilege_group_id).uniq

    c_scp_ids = c_scp - new_c_scp
    c_sp_ids  = c_sp - new_c_sp

    v_scp_ids = v_scp - new_v_scp
    v_sp_ids = v_sp - new_v_sp 
    
    c_scp_ids.each do |scp|
      SubscribedCompanyPrivilege.create!(company_id: scp, company_privilege_id: new_c_cp.id)
    end
    
    c_sp_ids.each do |sp|
      SubscribedPrivilege.create!(privilege_id: new_c_cp.id, privilege_group_id: sp, privilege_type: "CompanyPrivilege")
    end
    
    v_scp_ids.each do |scp|
      SubscribedCompanyPrivilege.create!(company_id: scp, company_privilege_id: new_v_cp.id)
    end
    
    v_sp_ids.each do |sp|
      SubscribedPrivilege.create!(privilege_id: new_v_cp.id, privilege_group_id: sp, privilege_type: "CompanyPrivilege")
    end
  end

  def down
    ncp = ["edit_customer_contract", "edit_vendor_contract"]
    cp = CompanyPrivilege.where(name: ncp).map(&:id)
    CompanyPrivilege.where(name: ncp).map(&:destroy)
    SubscribedCompanyPrivilege.where(company_privilege_id: cp).map(&:destroy)
    SubscribedPrivilege.where(privilege_id: cp).map(&:destroy)
  end
end
