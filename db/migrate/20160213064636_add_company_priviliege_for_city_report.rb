class AddCompanyPriviliegeForCityReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "city_report", description: "Can execute City report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('city_report').try(:destroy)
  end
end
