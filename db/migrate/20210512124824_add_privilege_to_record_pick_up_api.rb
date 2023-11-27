class AddPrivilegeToRecordPickUpApi < ActiveRecord::Migration
   def up
  	cp = CompanyPrivilege.where(description: 'Can Execute Record Pickup API', name: 'execute_record_pickup_api', privilege_classification: 'Integration')
  	CompanyPrivilege.create(description: 'Can Execute Record Pickup API', name: 'execute_record_pickup_api', privilege_classification: 'Integration') unless cp.present?
  end

  def down
  	CompanyPrivilege.where(name: 'execute_record_pickup_api', privilege_classification: 'Integration').map(&:destroy)
  end
end
