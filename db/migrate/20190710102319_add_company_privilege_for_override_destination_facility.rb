class AddCompanyPrivilegeForOverrideDestinationFacility < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: 'can_override_destination_facility', description: 'Can Override Destination Facility of Consignments', privilege_classification: 'Consignments')
  end

  def down
  	CompanyPrivilege.find_by_name('can_override_destination_facility').try(:destroy)
  end
end
