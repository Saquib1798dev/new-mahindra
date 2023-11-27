class AddCompanyPrivilegeForPrintingMultipleLrs < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(description: 'Can Email and Print Multiple LRs by Numbers', name: 'can_email_and_print_multiple_lrs_by_numbers', privilege_classification: 'Consignments')
    CompanyPrivilege.create(description: 'Can Email and Print Multiple LRs by Numbers', name: 'can_email_and_print_multiple_lrs_by_numbers', privilege_classification: 'Consignments') unless cp.present?
    
    cp_old = CompanyPrivilege.where(description: 'Can Add Multiple LRs by Numbers', name: 'can_add_multiple_lrs_by_numbers', privilege_classification: 'Consignments')
    cp_old.map(&:destroy)
    
    CompanyPrivilege.create(description: 'Can Add Multiple LRs by Numbers', name: 'can_add_multiple_lrs_by_numbers', privilege_classification: 'Manifests') 
  end

  def down
    CompanyPrivilege.where(name: 'can_email_and_print_multiple_lrs_by_numbers', privilege_classification: 'Consignments').map(&:destroy)
  end
end
