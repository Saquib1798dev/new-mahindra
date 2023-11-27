class AddCompanyPrivilegeForOverrideDestinationFacilityForManifest < ActiveRecord::Migration
  def up
  	CompanyPrivilege.where(name: 'can_override_destination_facility', description: 'Can Override Destination Facility of Consignments', privilege_classification: 'Consignments').update_all(privilege_classification: 'Manifests')
  end

  def down
  	CompanyPrivilege.find_by_name('can_override_destination_facility').try(:destroy)
  end
end
