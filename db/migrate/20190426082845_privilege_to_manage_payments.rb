class PrivilegeToManagePayments < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "manage_payments", description: "Can Manage Payments", privilege_classification: "Payments")
    CompanyPrivilege.create(name: "view_payment_dashboard", description: "Can View Payment Dashboard", privilege_classification: "Payments")
    CompanyPrivilege.create(name: "cancel_payments", description: "Can Cancel Payments", privilege_classification: "Payments")
    CompanyPrivilege.create(name: "edit_payments", description: "Can Edit Payments", privilege_classification: "Payments")
  end

  def down
    CompanyPrivilege.where(name: "manage_payments", description: "Can Manage Payments", privilege_classification: "Payments")&.map(&:destroy)
    CompanyPrivilege.where(name: "view_payment_dashboard", description: "Can View Payment Dashboard", privilege_classification: "Payments")&.map(&:destroy)
    CompanyPrivilege.where(name: "cancel_payments", description: "Can Cancel Payments", privilege_classification: "Payments")&.map(&:destroy)
    CompanyPrivilege.where(name: "edit_payments", description: "Can Edit Payments", privilege_classification: "Payments")&.map(&:destroy)
  end
end
