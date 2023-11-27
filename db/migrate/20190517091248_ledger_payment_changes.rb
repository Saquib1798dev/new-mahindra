class LedgerPaymentChanges < ActiveRecord::Migration
  def up
    add_column :ledgers, :company_id, :integer unless column_exists?(:ledgers, :company_id)
    CategoryCode.create(name: 'Wallet', category: 'PaymentType', description: 'Wallet')
    CompanyPrivilege.create(name: "view_ledger_passbook", description: "Can View Ledger Passbook", privilege_classification: "Payments")
  end

  def down
    CategoryCode.where(name: 'Wallet', category: 'PaymentType', description: 'Wallet').delete_all
    CompanyPrivilege.where(name: "view_ledger_passbook", description: "Can View Ledger Passbook", privilege_classification: "Payments").map(&:destroy)
    remove_column :ledgers, :company_id if  column_exists?(:ledgers, :company_id)  
  end
end
