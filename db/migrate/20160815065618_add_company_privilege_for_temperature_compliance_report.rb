class AddCompanyPrivilegeForTemperatureComplianceReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "temperature_compliance_report", description: "Can execute Temperature Compliance Report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('temperature_compliance_report').try(:destroy)
  end
end
