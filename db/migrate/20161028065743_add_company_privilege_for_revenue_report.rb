class AddCompanyPrivilegeForRevenueReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.find_by_name('revenue_report').try(:destroy)
  	CompanyPrivilege.create(name: "revenue_report", description: "Can execute Revenue Report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('revenue_report').try(:destroy)
  end
end
