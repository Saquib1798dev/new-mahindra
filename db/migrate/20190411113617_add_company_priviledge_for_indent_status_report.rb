class AddCompanyPriviledgeForIndentStatusReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "indent_status_report",
                            description: "Can exceute Indent status report",
                            privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('indent_status_report').try(:destroy)
  end
end
