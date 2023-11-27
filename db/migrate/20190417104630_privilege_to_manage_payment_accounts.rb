class PrivilegeToManagePaymentAccounts < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "manage_payment_accounts", description: "Can Manage Payment Accounts", privilege_classification: "Settings")
  end

  def down
     CompanyPrivilege.where(name: "manage_payment_accounts", description: "Can Manage Payment Accounts", privilege_classification: "Settings").map(&:destroy)
  end
end
