class RemovePrivilegeForTripSchedulePerformanceEnhancedReport < ActiveRecord::Migration
  def up
    CompanyPrivilege.find_by_name('trip_scheduled_performance_report_enhanced').try(:destroy)
  end
end
