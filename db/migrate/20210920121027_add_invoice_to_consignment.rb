class AddInvoiceToConsignment < ActiveRecord::Migration
  def up
    can_add_invoice = CompanyPrivilege.find_by_name('can_add_consignment_invoice')
    can_add_invoice = CompanyPrivilege.create(name: "can_add_consignment_invoice",description: "Can add consignment invoice number", privilege_classification: "Consignments") unless can_add_invoice.present?
    cp_ids  = CompanyPrivilege.where(name: ["edit_consignment_before_dispatch","edit_consignment_after_dispatch", "edit_after_dispatch"]).pluck(:id)

    scp_ids  = SubscribedCompanyPrivilege.where(company_privilege_id: cp_ids).map(&:company_id).uniq
    sp_ids = SubscribedPrivilege.where(privilege_id: cp_ids).pluck(:privilege_group_id).uniq

    scp_ids.map{ |scp_id| SubscribedCompanyPrivilege.create!(company_id: scp_id, company_privilege_id: can_add_invoice.id) unless SubscribedCompanyPrivilege.where(company_id: scp_id, company_privilege_id: can_add_invoice.id).present? }
    sp_ids.map{ |sp_id| SubscribedPrivilege.create!(privilege_group_id: sp_id, privilege_id: can_add_invoice.id, privilege_type: "CompanyPrivilege") unless SubscribedPrivilege.where(privilege_group_id: sp_id, privilege_id: can_add_invoice.id).present? }
  end

  def down
    CompanyPrivilege.find_all_by_name('can_add_consignment_invoice').map(&:destroy)
  end
end
