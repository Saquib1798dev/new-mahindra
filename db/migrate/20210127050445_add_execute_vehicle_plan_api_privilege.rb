class AddExecuteVehiclePlanApiPrivilege < ActiveRecord::Migration
  def up
  	cp = CompanyPrivilege.where(description: 'Can Execute Vehicle Plan API', name: 'execute_vehicle_plan_api', privilege_classification: 'Integration')
  	CompanyPrivilege.create(description: 'Can Execute Vehicle Plan API', name: 'execute_vehicle_plan_api', privilege_classification: 'Integration') unless cp.present?
  end

  def down
  	CompanyPrivilege.where(name: 'execute_vehicle_plan_api', privilege_classification: 'Integration').map(&:destroy)
  end
end
