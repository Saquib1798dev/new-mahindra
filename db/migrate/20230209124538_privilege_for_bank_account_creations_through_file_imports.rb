class PrivilegeForBankAccountCreationsThroughFileImports < ActiveRecord::Migration
  def up  
    cp = CompanyPrivilege.where(name: "import_payment_accounts").first
    CompanyPrivilege.create(name: "import_payment_accounts", description: "Can create bulk Payment Accounts", privilege_classification: "File Uploads") unless cp.present?
  end

  def down
    CompanyPrivilege.where(name: "import_payment_accounts").map(&:destroy)
  end
end
