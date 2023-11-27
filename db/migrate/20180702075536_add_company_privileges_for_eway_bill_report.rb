class AddCompanyPrivilegesForEwayBillReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "eway_bill_report",description: "Can execute a Eway Bill Report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name("eway_bill_report").try(:destroy)
  end
end
