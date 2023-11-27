class AddCompanyPrivilegeForConsignmentEventReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "consignment_events_report", description: "Can execute consignment events report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('consignment_events_report').try(:destroy)
  end
end
