class AddCompanyPrivilegeForForceAddConsignment < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(name: 'can_force_add_consignment_to_manifest', description: 'Can Force Add consignment to Trip', privilege_classification: 'Manifests')
  end

  def down
  	CompanyPrivilege.find_by_name("can_force_add_consignment_to_manifest").try(:destroy)
  end
end
