class AddEditInvoicePrivilege < ActiveRecord::Migration
   def up
    edit_customer = CompanyPrivilege.where(name:"can_edit_customer_invoice").last
    edit_vendor   = CompanyPrivilege.where(name:"can_edit_vendor_invoice").last

    edit_customer = CompanyPrivilege.create!(:name => "can_edit_customer_invoice", :description => "Can Edit Customer Invoice", privilege_classification: "Freight Billing") if edit_customer.blank?
    edit_vendor = CompanyPrivilege.create!(:name => "can_edit_vendor_invoice", :description => "Can Edit Vendor Invoice", privilege_classification: "Freight Billing") if edit_vendor.blank?

    view_customer_id = CompanyPrivilege.where(name:"view_customer_invoices").last.try(:id)
    view_vendor_id   = CompanyPrivilege.where(name:"view_vendor_invoices").last.try(:id)

    customer_company_ids = SubscribedCompanyPrivilege.where(company_privilege_id: view_customer_id).map(&:company_id) -
                             SubscribedCompanyPrivilege.where(company_privilege_id: edit_customer.id).map(&:company_id)
    vendor_company_ids   = SubscribedCompanyPrivilege.where(company_privilege_id: view_vendor_id).map(&:company_id) -
                             SubscribedCompanyPrivilege.where(company_privilege_id: edit_vendor.id).map(&:company_id)

    customer_pg_ids = SubscribedPrivilege.where(privilege_id: view_customer_id).map(&:privilege_group_id) -
                        SubscribedPrivilege.where(privilege_id: edit_customer.id).map(&:privilege_group_id)
    vendor_pg_ids   = SubscribedPrivilege.where(privilege_id: view_vendor_id).map(&:privilege_group_id) -
                        SubscribedPrivilege.where(privilege_id: edit_vendor.id).map(&:privilege_group_id)

    customer_company_ids.uniq.map { |c_id| SubscribedCompanyPrivilege.create(company_id: c_id, company_privilege_id: edit_customer.id) }
    vendor_company_ids.uniq.map   { |c_id| SubscribedCompanyPrivilege.create(company_id: c_id, company_privilege_id: edit_vendor.id) }
    customer_pg_ids.uniq.map { |pg_id| SubscribedPrivilege.create(privilege_group_id: pg_id, privilege_id: edit_customer.id, privilege_type: "CompanyPrivilege") }
    vendor_pg_ids.uniq.map   { |pg_id| SubscribedPrivilege.create(privilege_group_id: pg_id, privilege_id: edit_vendor.id, privilege_type: "CompanyPrivilege") }
  end

  def down
    edit_customer = CompanyPrivilege.where(name:"can_edit_customer_invoice").last
    edit_vendor   = CompanyPrivilege.where(name:"can_edit_vendor_invoice").last
    if edit_customer
      SubscribedCompanyPrivilege.where(company_privilege_id: edit_customer.id).map(&:destroy)
      SubscribedPrivilege.where(privilege_id: edit_customer.id).map(&:destroy)
      edit_customer.destroy
    end

    if edit_vendor
      SubscribedCompanyPrivilege.where(company_privilege_id: edit_vendor.id).map(&:destroy)
      SubscribedPrivilege.where(privilege_id: edit_vendor.id).map(&:destroy)
      edit_vendor.destroy
    end
  end
end
