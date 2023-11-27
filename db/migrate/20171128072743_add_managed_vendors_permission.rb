class AddManagedVendorsPermission < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: 'manage_vendors',description: 'Can manage vendors',privilege_classification: 'Consignments')
  end

  def down
  	CompanyPrivilege.find_by_name('manage_vendors').try(:destroy)
  end
end
