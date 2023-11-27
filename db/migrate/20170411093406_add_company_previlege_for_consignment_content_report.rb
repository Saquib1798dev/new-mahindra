class AddCompanyPrevilegeForConsignmentContentReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "consignment_content_report", description: "Can execute Consignment content report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('consignment_content_report').try(:destroy)
  end
end
