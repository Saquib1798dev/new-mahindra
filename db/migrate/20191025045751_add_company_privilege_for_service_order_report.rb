class AddCompanyPrivilegeForServiceOrderReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "service_order_report", description: "Can execute Service Order report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('service_order_report').try(:destroy)
  end
end
