class ChangesToPaymentsPrivileges < ActiveRecord::Migration
  def up
    SubscribedPrivilege.where(privilege_id: CompanyPrivilege.where(name: ["cancel_payments", "edit_payments", "view_payment_dashboard"]).pluck(:id))&.delete_all
    SubscribedCompanyPrivilege.where(company_privilege_id: CompanyPrivilege.where(name: ["cancel_payments", "edit_payments", "view_payment_dashboard"]).pluck(:id)).delete_all
    CompanyPrivilege.where(name: "cancel_payments", description: "Can Cancel Payments", privilege_classification: "Payments")&.map(&:destroy)
    CompanyPrivilege.where(name: "edit_payments", description: "Can Edit Payments", privilege_classification: "Payments")&.map(&:destroy)
    CompanyPrivilege.where(name: "view_payment_dashboard", description: "Can View Payment Dashboard", privilege_classification: "Payments")&.map(&:destroy)

    CompanyPrivilege.create(name: "view_customer_payment_dashboard", description: "Can View Customer Payment Dashboard", privilege_classification: "Payments")
    CompanyPrivilege.create(name: "view_vendor_payment_dashboard", description: "Can View Vendor Payment Dashboard", privilege_classification: "Payments")
    CompanyPrivilege.create(name: "record_payments", description: "Can record payments", privilege_classification: "Payments")
  end

  def down
    CompanyPrivilege.where(name: "view_customer_payment_dashboard", description: "Can View Customer Payment Dashboard", privilege_classification: "Payments")&.map(&:destroy)
    CompanyPrivilege.where(name: "view_vendor_payment_dashboard", description: "Can View Vendor Payment Dashboard", privilege_classification: "Payments")&.map(&:destroy)
    CompanyPrivilege.where(name: "record_payments", description: "Can record payments", privilege_classification: "Payments")&.map(&:destroy)

    CompanyPrivilege.create(name: "view_payment_dashboard", description: "Can View Payment Dashboard", privilege_classification: "Payments")
    CompanyPrivilege.create(name: "cancel_payments", description: "Can Cancel Payments", privilege_classification: "Payments")
    CompanyPrivilege.create(name: "edit_payments", description: "Can Edit Payments", privilege_classification: "Payments")
              
  end
end
