class AddCompanyPriviliegeForManifestMonitoringReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "trip_monitoring_report", description: "Can execute Trip Monitoring report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('trip_monitoring_report').try(:destroy)
  end
end
