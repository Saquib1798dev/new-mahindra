class AddCompanyPrevilegeForVehicleTimeUtilizationReport < ActiveRecord::Migration
	def up
    CompanyPrivilege.create(name: "vehicle_time_utilization_report", description: "Can execute Vehicle Time Utilization Report", privilege_classification: "Reports")
  end
  
  def down
  	CompanyPrivilege.find_by_name('vehicle_time_utilization_report').try(:destroy)
  end
end
