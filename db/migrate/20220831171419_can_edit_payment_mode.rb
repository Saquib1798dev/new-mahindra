class CanEditPaymentMode < ActiveRecord::Migration
  def up
  	scaf_cp = CompanyPrivilege.create(name: 'can_edit_payment_mode', description: 'Can edit payment mode', privilege_classification: 'Freight Billing')
    
    sc_cp_id = CompanyPrivilege.find_by_name("edit_charges").try(:id)

    if sc_cp_id.present?
      SubscribedCompanyPrivilege.where(company_privilege_id: sc_cp_id).map do |scp|
        SubscribedCompanyPrivilege.create(company_id: scp.company_id, company_privilege_id: scaf_cp.id)
      end
    end
  end

  def down
    scaf_cp_id = CompanyPrivilege.find_by_name("can_edit_payment_mode").id

    if scaf_cp_id.present? 
      SubscribedCompanyPrivilege.where(company_privilege_id: scaf_cp_id).map(&:destroy)
      SubscribedPrivilege.where(privilege_id: scaf_cp_id).map(&:destroy)
    end
    CompanyPrivilege.where(name: "can_edit_payment_mode").map(&:destroy)
  end
end