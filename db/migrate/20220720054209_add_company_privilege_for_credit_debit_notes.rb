class AddCompanyPrivilegeForCreditDebitNotes < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can View Credit Notes', name: 'can_view_credit_notes', privilege_classification: 'Freight Billing') unless CompanyPrivilege.where(name: "can_view_credit_notes").exists?
    CompanyPrivilege.create(description: 'Can Manage Credit Notes', name: 'can_manage_credit_notes', privilege_classification: 'Freight Billing') unless CompanyPrivilege.where(name: "can_manage_credit_notes").exists?

    CompanyPrivilege.create(description: 'Can View Debit Notes', name: 'can_view_debit_notes', privilege_classification: 'Freight Billing') unless CompanyPrivilege.where(name: "can_view_debit_notes").exists?
    CompanyPrivilege.create(description: 'Can Manage Debit Notes', name: 'can_manage_debit_notes', privilege_classification: 'Freight Billing') unless CompanyPrivilege.where(name: "can_manage_debit_notes").exists?

  end

  def down
    CompanyPrivilege.where(name: "can_view_credit_notes", description: "Can View Credit Notes", privilege_classification: "Freight Billing").map(&:destroy)
    CompanyPrivilege.where(name: "can_manage_credit_notes", description: "Can Manage Credit Notes", privilege_classification: "Freight Billing").map(&:destroy)

    CompanyPrivilege.where(name: "can_view_debit_notes", description: "Can View Debit Notes", privilege_classification: "Freight Billing").map(&:destroy)
    CompanyPrivilege.where(name: "can_manage_debit_notes", description: "Can Manage Debit Notes", privilege_classification: "Freight Billing").map(&:destroy)
  end
end
