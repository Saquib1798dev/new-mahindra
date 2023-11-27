class AddCompanyPrivilegeForVechicleOrDriverPerformanceReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "vehicle_or_driver_performance_report", description: "Can execute Vehicle or Driver Performance Report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('vehicle_or_driver_performance_report').try(:destroy)
  end
end
