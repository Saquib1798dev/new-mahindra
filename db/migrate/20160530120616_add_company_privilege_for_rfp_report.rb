class AddCompanyPrivilegeForRfpReport < ActiveRecord::Migration
 def up
  	CompanyPrivilege.create(name: "rfp_report", description: "Can execute RFP report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('rfp_report').try(:destroy)
  end
end
