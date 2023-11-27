class AddCompanyPrivilegeForTripScheduledPerformanceReportEnhanced < ActiveRecord::Migration
  def up
        CompanyPrivilege.create(name: "trip_scheduled_performance_report_enhanced", description: "Can execute Trip Scheduled Performance Report Enhanced", privilege_classification: "Reports")
  end

  def down
        CompanyPrivilege.find_by_name('trip_scheduled_performance_report_enhanced').try(:destroy)
  end
end
