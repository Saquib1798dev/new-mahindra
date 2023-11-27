class AddCompanyPrivilegeRecordEquivalentInvoice < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_record_equivalent_invoice",description: "Can Record Equivalent Invoice", privilege_classification: "Freight Billing") unless CompanyPrivilege.find_by_name("can_record_equivalent_invoice").present?
  end

  def down
    CompanyPrivilege.find_all_by_name(["can_record_equivalent_invoice"] ).map(&:destroy)
  end
end
