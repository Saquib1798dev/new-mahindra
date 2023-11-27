class AddPrevilegeForVehilePlReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(:name => "vehicle_pl_report", :description => "Can execute Vehicle P&L Report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name("vehicle_pl_report").try(:destroy)
  end
end
