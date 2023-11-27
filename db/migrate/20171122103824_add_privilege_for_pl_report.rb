class AddPrivilegeForPlReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(:name => "pl_report", :description => "Can execute P&L Report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name("pl_report").try(:destroy)
  end
end
