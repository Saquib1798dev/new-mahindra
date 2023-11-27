class UpdateProductInvoicePrivilegeInCompanyPrivilege < ActiveRecord::Migration
  def up
    cp1 = CompanyPrivilege.where(name: "can_edit_consignment_contents", privilege_classification: "Consignments").try(:last)
    cp1 ||= CompanyPrivilege.create!(name: "can_edit_consignment_contents", description: "can edit consignment contents", privilege_classification: "Consignments")
    cp2 = CompanyPrivilege.where(name: "can_add_new_consignment_contents", privilege_classification: "Consignments").try(:last)
    cp2 ||= CompanyPrivilege.create!(name: "can_add_new_consignment_contents", description: "can add new consignment contents", privilege_classification: "Consignments")
    cp3 = CompanyPrivilege.where(name: "can_edit_product_invoice_details", privilege_classification: "Consignments").try(:last)
    cp3 ||= CompanyPrivilege.create!(name: "can_edit_product_invoice_details", description: "can edit product invoice details", privilege_classification: "Consignments")
    vcp_id = CompanyPrivilege.find_by_name("edit_consignment_before_dispatch").try(:id)
    if vcp_id.present?
      SubscribedCompanyPrivilege.where(company_privilege_id: vcp_id).uniq(&:company_id).all.map do |scp|
        SubscribedCompanyPrivilege.create(company_id: scp.company_id, company_privilege_id: cp1.try(:id)) unless SubscribedCompanyPrivilege.where(company_id: scp.company_id, company_privilege_id: cp1.id).present?
        SubscribedCompanyPrivilege.create(company_id: scp.company_id, company_privilege_id: cp2.try(:id)) unless SubscribedCompanyPrivilege.where(company_id: scp.company_id, company_privilege_id: cp2.id).present?
        SubscribedCompanyPrivilege.create(company_id: scp.company_id, company_privilege_id: cp3.try(:id)) unless SubscribedCompanyPrivilege.where(company_id: scp.company_id, company_privilege_id: cp3.id).present?
      end
      SubscribedPrivilege.where(privilege_id: vcp_id).uniq(&:privilege_group_id).all.map do |sp|
        SubscribedPrivilege.create(privilege_group_id: sp.privilege_group_id, privilege_id: cp1.try(:id), privilege_type: "CompanyPrivilege") unless SubscribedPrivilege.where(privilege_group_id: sp.privilege_group_id, privilege_id: cp1.try(:id), privilege_type: "CompanyPrivilege").present?
        SubscribedPrivilege.create(privilege_group_id: sp.privilege_group_id, privilege_id: cp2.try(:id), privilege_type: "CompanyPrivilege") unless SubscribedPrivilege.where(privilege_group_id: sp.privilege_group_id, privilege_id: cp2.try(:id), privilege_type: "CompanyPrivilege").present?
        SubscribedPrivilege.create(privilege_group_id: sp.privilege_group_id, privilege_id: cp3.try(:id), privilege_type: "CompanyPrivilege") unless SubscribedPrivilege.where(privilege_group_id: sp.privilege_group_id, privilege_id: cp3.try(:id), privilege_type: "CompanyPrivilege").present?
      end
    end
  end
  def down
  
    cp_ids = CompanyPrivilege.where(name: ["can_edit_consignment_contents", "can_add_new_consignment_contents", "can_edit_product_invoice_details"]).map(&:id)
    if cp_ids.present? 
      SubscribedCompanyPrivilege.where(company_privilege_id: cp_ids).map(&:destroy)
      SubscribedPrivilege.where(privilege_id: cp_ids).map(&:destroy)
    end
    CompanyPrivilege.find_by_name('can_edit_consignment_contents').try(:destroy)
    CompanyPrivilege.find_by_name('can_add_new_consignment_contents').try(:destroy)
    CompanyPrivilege.find_by_name('can_edit_product_invoice_details').try(:destroy)
  end
end