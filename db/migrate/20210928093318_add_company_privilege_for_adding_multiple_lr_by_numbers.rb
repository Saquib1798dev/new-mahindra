class AddCompanyPrivilegeForAddingMultipleLrByNumbers < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(description: 'Can Add Multiple LRs by Numbers', name: 'can_add_multiple_lrs_by_numbers', privilege_classification: 'Consignments')
    CompanyPrivilege.create(description: 'Can Add Multiple LRs by Numbers', name: 'can_add_multiple_lrs_by_numbers', privilege_classification: 'Consignments') unless cp.present?
  end

  def down
    CompanyPrivilege.where(name: 'can_add_multiple_lrs_by_numbers', privilege_classification: 'Consignments').map(&:destroy)
  end
end
