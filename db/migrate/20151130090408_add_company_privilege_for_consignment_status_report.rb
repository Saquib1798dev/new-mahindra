class AddCompanyPrivilegeForConsignmentStatusReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "consignment_status_report", description: "Can execute consignment status report")
  end

  def down
  end
end
