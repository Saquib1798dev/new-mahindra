class AddCompanyPrivilegeForTripSchedulePerformanceReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "trip_schedule_performance_report", description: "Can execute Trip Schedule Performance report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('trip_schedule_performance_report').try(:destroy)
  end
end
