class AddCompanyPriviliegeForServiceLaneReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "service_lane_report", description: "Can execute Service Lane report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('service_lane_report').try(:destroy)
  end
end
