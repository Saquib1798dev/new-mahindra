class SeperatePrivilegeToEditProcurementChargesBasedOnTypes < ActiveRecord::Migration
  def up
    fb = "Freight Billing"
    ncp = []
    ncp << (CompanyPrivilege.find_by_name("edit_procurement_lr_charges") || CompanyPrivilege.create!(name: "edit_procurement_lr_charges", description: "Can edit Procurement Lr charges", privilege_classification: fb))
    ncp << (CompanyPrivilege.find_by_name("edit_procurement_challan_charges") || CompanyPrivilege.create!(name: "edit_procurement_challan_charges", description: "Can edit Procurement challan charges", privilege_classification: fb))
    ncp << (CompanyPrivilege.find_by_name("edit_procurement_service_order_charges") || CompanyPrivilege.create!(name: "edit_procurement_service_order_charges", description: "Can edit Procurement Service Order charges", privilege_classification: fb))
    ncp << (CompanyPrivilege.find_by_name("edit_procurement_vehicle_order_charges") || CompanyPrivilege.create!(name: "edit_procurement_vehicle_order_charges", description: "Can edit Procurement Vehicle Order charges", privilege_classification: fb))
    
    old_privilege = CompanyPrivilege.where(name: "edit_procurement_charges", privilege_classification: fb).first

    scp = SubscribedCompanyPrivilege.where(company_privilege_id: old_privilege.id).map(&:company_id).uniq
    sp  = SubscribedPrivilege.where(privilege_id: old_privilege.id).map(&:privilege_group_id).uniq

    new_scp = SubscribedCompanyPrivilege.where(company_privilege_id: ncp.map(&:id)).map(&:company_id).uniq
    new_sp  = SubscribedPrivilege.where(privilege_id: ncp.map(&:id)).map(&:privilege_group_id).uniq

    scp_cmp_ids = scp - new_scp
    sp_prg_ids  = sp - new_sp

    scp_cmp_ids.each do |scp|
      ncp.each do |np|
        SubscribedCompanyPrivilege.create!(company_privilege_id: np.id, company_id: scp)
      end
    end

    sp_prg_ids.each do |sp|
      ncp.each do |np|
        SubscribedPrivilege.create!(privilege_id: np.id, privilege_group_id: sp, privilege_type: "CompanyPrivilege")
      end
    end


  end


  def down
    ncp = ["edit_procurement_lr_charges", "edit_procurement_challan_charges", "edit_procurement_service_order_charges", "edit_procurement_vehicle_order_charges"]
    cp = CompanyPrivilege.where(name: ncp).map(&:id)
    CompanyPrivilege.where(name:ncp).map(&:destroy)
    SubscribedCompanyPrivilege.where(company_privilege_id: cp).map(&:destroy)
    SubscribedPrivilege.where(privilege_id: cp).map(&:destroy)
  end
end
