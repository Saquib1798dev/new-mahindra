class AddCompanyPrivilegeToRecordLocationForConsignment < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(name: 'can_record_location_for_consignments', description: 'Can record location for consignments', privilege_classification: 'Consignments') unless CompanyPrivilege.where(name: 'can_record_location_for_consignments').present?
  end

  def down
  end
end
