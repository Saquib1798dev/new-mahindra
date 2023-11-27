class AddCompanyPrevilegeForVehicleDistanceUtilizationReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "vehicle_distance_utilization_report", description: "Can execute Vehicle distance utilization report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('vehicle_distance_utilization_report').try(:destroy)
  end
end
