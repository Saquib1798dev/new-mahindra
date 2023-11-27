class AddCompanyPrivilegeForVehicleUtilizationReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "vehicle_utilization_report", description: "Can execute Vehicle Utilization Report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('vehicle_utilization_report').try(:destroy)
  end
end
