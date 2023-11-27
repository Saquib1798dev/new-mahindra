class AddConfirmDepsCompanyPrivilegeDeps < ActiveRecord::Migration
  def up
   	cp = CompanyPrivilege.where(name: 'confirm_deps',description: 'Can Verify and Confirm DEPS', privilege_classification: 'DEPS')
  	CompanyPrivilege.create(name: 'confirm_deps',description: 'Can Verify and Confirm DEPS', privilege_classification: 'DEPS') unless cp.present?
    
    add_column :manifests, :is_scan_complete, :boolean, :default => false  unless column_exists?(:manifests, :is_scan_complete)

  end

  def down
  	CompanyPrivilege.find_by_name('confirm_deps').try(:destroy)
  	
  	remove_column :manifests, :is_scan_complete if column_exists?(:manifests, :is_scan_complete)
  end
end
