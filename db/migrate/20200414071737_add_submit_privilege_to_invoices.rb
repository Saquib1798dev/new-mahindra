class AddSubmitPrivilegeToInvoices < ActiveRecord::Migration
  def up
		submit_invoice_privilege = CompanyPrivilege.find_by_name("can_submit_invoices")
		submit_invoice_privilege = CompanyPrivilege.create!(name: "can_submit_invoices", description: "Can Submit Invoices", privilege_classification: "Freight Billing") if submit_invoice_privilege.blank?
		cp_ids  = CompanyPrivilege.where(name: ["view_customer_invoices","view_vendor_invoices"]).pluck(:id)

    cmp_ids  = SubscribedCompanyPrivilege.where(company_privilege_id: cp_ids).map(&:company_id).uniq
    sp_ids = SubscribedPrivilege.where(privilege_id: cp_ids).pluck(:privilege_group_id).uniq

    cmp_ids.map{ |cmp_id| SubscribedCompanyPrivilege.create!(company_id: cmp_id, company_privilege_id: submit_invoice_privilege.id) unless SubscribedCompanyPrivilege.where(company_id: cmp_id, company_privilege_id: submit_invoice_privilege.id).present? }
    sp_ids.map{ |sp_id| SubscribedPrivilege.create!(privilege_group_id: sp_id, privilege_id: submit_invoice_privilege.id, privilege_type: "CompanyPrivilege") unless SubscribedPrivilege.where(privilege_group_id: sp_id, privilege_id: submit_invoice_privilege.id).present? }
  end

  def down
  	CompanyPrivilege.find_by_name("can_submit_invoices").try(:destroy)
  end
end
