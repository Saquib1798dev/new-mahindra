class PrintInvoicePrivilege < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.create!(:name => 'can_print_invoice', :description => 'Can Print Invoice', privilege_classification: 'Freight Billing')
    vcp_ids = [CompanyPrivilege.find_by_name("view_customer_invoices").try(:id), CompanyPrivilege.find_by_name("view_vendor_invoices").try(:id), CompanyPrivilege.find_by_name("view_mediated_invoices").try(:id)]

    if vcp_ids.present?
      SubscribedCompanyPrivilege.where(company_privilege_id: vcp_ids).uniq(&:company_id).all.map do |scp|
        SubscribedCompanyPrivilege.create(company_id: scp.company_id, company_privilege_id: cp.id)
      end

	  SubscribedPrivilege.where(privilege_id: vcp_ids).uniq(&:privilege_group_id).all.map do |sp|
	    SubscribedPrivilege.create(privilege_group_id: sp.privilege_group_id, privilege_id: cp.id, privilege_type: "CompanyPrivilege")
	  end
    end
  end

  def down
    cp_id = CompanyPrivilege.find_by_name("can_print_invoice").id

    if cp_id.present? 
      SubscribedCompanyPrivilege.where(company_privilege_id: cp_id).map(&:destroy)
      SubscribedPrivilege.where(privilege_id: cp_id).map(&:destroy)
    end
    CompanyPrivilege.find_by_name('can_print_invoice').try(:destroy)
  end
end
