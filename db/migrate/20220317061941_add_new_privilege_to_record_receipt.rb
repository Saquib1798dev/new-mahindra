class AddNewPrivilegeToRecordReceipt < ActiveRecord::Migration
  def up
    cp_1 = CompanyPrivilege.where(name: "record_receipts", description: "Can record receipts", privilege_classification: "Payments").last
    cp_1 = CompanyPrivilege.create(name: "record_receipts", description: "Can record receipts", privilege_classification: "Payments") unless cp_1.present?
    cp_2 = CompanyPrivilege.where(name: "manage_receipts", description: "Can manage receipts", privilege_classification: "Payments")
    cp_2 = CompanyPrivilege.create(name: "manage_receipts", description: "Can manage receipts", privilege_classification: "Payments") unless cp_2.present?

    manage_payment_cp_id = CompanyPrivilege.find_by_name("manage_payments").try(:id)
    manage_receipt_cp_id = CompanyPrivilege.find_by_name("manage_receipts").try(:id)

    if manage_payment_cp_id.present?
      SubscribedCompanyPrivilege.where(company_privilege_id: manage_payment_cp_id).uniq(&:company_id).all.map do |scp|
        SubscribedCompanyPrivilege.create(company_id: scp.company_id, company_privilege_id: cp_2&.id)
      end

       SubscribedPrivilege.where(privilege_id: manage_payment_cp_id).uniq(&:privilege_group_id).all.map do |sp|
       SubscribedPrivilege.create(privilege_group_id: sp.privilege_group_id, privilege_id: cp_2&.id, privilege_type: "CompanyPrivilege")
      end
    end
     
    if manage_receipt_cp_id.present?
      SubscribedCompanyPrivilege.where(company_privilege_id: manage_payment_cp_id).uniq(&:company_id).all.map do |scp|
        SubscribedCompanyPrivilege.create(company_id: scp.company_id, company_privilege_id: cp_1&.id)
      end

       SubscribedPrivilege.where(privilege_id: manage_receipt_cp_id).uniq(&:privilege_group_id).all.map do |sp|
       SubscribedPrivilege.create(privilege_group_id: sp.privilege_group_id, privilege_id: cp_1&.id, privilege_type: "CompanyPrivilege")
      end
    end

  end

  def down
    CompanyPrivilege.where(name: "record_receipts", description: "Can record receipts", privilege_classification: "Payments")&.map(&:destroy)
    CompanyPrivilege.where(name: "manage_receipts", description: "Can manage receipts", privilege_classification: "Payments")&.map(&:destroy)     
  end
end
