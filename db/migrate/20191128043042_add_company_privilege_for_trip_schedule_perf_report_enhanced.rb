class AddCompanyPrivilegeForTripSchedulePerfReportEnhanced < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: "trip_schedule_performance_report_enhanced", description: "Can Execute Enhanced Trip Schedule Performance Report", privilege_classification: "Reports")
  end

  def down
    CompanyPrivilege.where(name: "trip_schedule_performance_report_enhanced", description: "Can Execute Enhanced Trip Schedule Performance Report", privilege_classification: "Reports").try(:destory)
  end
end
