class AddCompanyPrivilegeForConsignmentCreateFromManifest < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: 'can_create_consignments_on_manifest', description: 'Can create consignments on Trip', privilege_classification: 'Manifests')
  end

  def down
    CompanyPrivilege.where(name: 'can_create_consignments_on_manifest').map(&:destroy)
  end
end
