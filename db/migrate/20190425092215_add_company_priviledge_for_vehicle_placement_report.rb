class AddCompanyPriviledgeForVehiclePlacementReport < ActiveRecord::Migration
  def up
  	report = CompanyPrivilege.find_by_name('indent_status_report')
    report.update_attributes(description: "Can exceute vehicle placement report")
  end

  def down
  end
end
