class AddPrivilegesForInvoice < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "cancel_invoice", description: "Can cancel invoice", privilege_classification: 'Freight Billing')
    CompanyPrivilege.create(name: "revise_invoice", description: "Can revise invoice", privilege_classification: 'Freight Billing')

    cancel_invoice = CompanyPrivilege.where(name: "cancel_invoice", description: "Can cancel invoice").last
    revise_invoice = CompanyPrivilege.where(name: "revise_invoice", description: "Can revise invoice").last
      cancel_or_revise_invoice = CompanyPrivilege.where(:name => 'can_cancel_or_revise_invoice', :description => 'Can Cancel Or Revise Invoice', privilege_classification: 'Freight Billing').last

    if cancel_or_revise_invoice.present?
      unless SubscribedCompanyPrivilege.unscoped.where(company_privilege_id: [cancel_invoice.id, revise_invoice.id]).exists?
        SubscribedCompanyPrivilege.where(company_privilege_id: cancel_or_revise_invoice.id).each do |scp|
           SubscribedCompanyPrivilege.create(company_id: scp.company_id, company_privilege_id: cancel_invoice.id)
           SubscribedCompanyPrivilege.create(company_id: scp.company_id, company_privilege_id: revise_invoice.id)
           scp.destroy
        end
      end
  
      unless SubscribedPrivilege.where(privilege_id: [cancel_invoice.id, revise_invoice.id]).exists?
        SubscribedPrivilege.where(privilege_id: cancel_or_revise_invoice.id).each do |sp|
          SubscribedPrivilege.create(privilege_group_id: sp.privilege_group_id, privilege_id: cancel_invoice.id, privilege_type: sp.privilege_type)
          SubscribedPrivilege.create(privilege_group_id: sp.privilege_group_id, privilege_id: revise_invoice.id, privilege_type: sp.privilege_type)
          sp.destroy
        end
      end
    end

  end

  def down
    CompanyPrivilege.where(name: "cancel_invoice").map(&:destroy)
    CompanyPrivilege.where(name: "revise_invoice").map(&:destroy)
  end
end
