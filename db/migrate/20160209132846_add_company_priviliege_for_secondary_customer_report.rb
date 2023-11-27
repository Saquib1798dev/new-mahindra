class AddCompanyPriviliegeForSecondaryCustomerReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "secondary_customer_report", description: "Can execute Secondary Customer report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('secondary_customer_report').try(:destroy)
  end
end