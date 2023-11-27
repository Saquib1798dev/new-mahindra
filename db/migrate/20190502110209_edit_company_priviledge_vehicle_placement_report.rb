class EditCompanyPriviledgeVehiclePlacementReport < ActiveRecord::Migration
  def up
  	report = CompanyPrivilege.find_by_name('indent_status_report')
    report.update_attributes(description: "Can execute vehicle placement report")
  end

  def down
  end
end

