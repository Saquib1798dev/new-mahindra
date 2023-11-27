class AddNewPrivilegeCreditOrDebitNotesAgainstInvoice < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: 'can_create_credit_or_debit_notes', description: 'Can Create Credit/Debit Notes', privilege_classification: "Freight Billing")
    CompanyPrivilege.create(name: 'can_create_credit_or_debit_notes', description: 'Can Create Credit/Debit Notes', privilege_classification: "Freight Billing") unless cp.present?
  end

  def down
    cp = CompanyPrivilege.where(name: 'can_create_credit_or_debit_notes', description: 'Can Create Credit/Debit Notes', privilege_classification: "Freight Billing").last
    cp&.destroy
  end
end
