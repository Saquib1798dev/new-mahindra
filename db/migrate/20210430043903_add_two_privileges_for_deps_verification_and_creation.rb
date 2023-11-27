class AddTwoPrivilegesForDepsVerificationAndCreation < ActiveRecord::Migration
  def up
  	cp = CompanyPrivilege.where(name: 'confirm_deps',description: 'Can Verify and Confirm DEPS', privilege_classification: 'DEPS')
  	scancp = CompanyPrivilege.where(name: 'verify_deps_while_scanning',description: 'Verify DEPS while Scanning', privilege_classification: 'DEPS')

  	cp.update_all(name: 'verify_deps', description: 'Verify DEPS') if cp.present?
  	
  	CompanyPrivilege.create(name: 'verify_deps',description: 'Verify DEPS', privilege_classification: 'DEPS') unless cp.present?
  	CompanyPrivilege.create(name: 'verify_deps_while_scanning',description: 'Verify DEPS while Scanning', privilege_classification: 'DEPS') unless scancp.present?

  end

  def down
  	CompanyPrivilege.find_by_name('verify_deps_while_scanning').try(:destroy)
  end
end
