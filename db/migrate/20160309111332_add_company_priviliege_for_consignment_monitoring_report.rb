class AddCompanyPriviliegeForConsignmentMonitoringReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "consignment_monitoring_report", description: "Can execute Consignment Monitoring report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('consignment_monitoring_report').try(:destroy)
  end
end
