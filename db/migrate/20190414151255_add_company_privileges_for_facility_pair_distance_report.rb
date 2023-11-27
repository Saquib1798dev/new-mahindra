class AddCompanyPrivilegesForFacilityPairDistanceReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "facility_pair_distance_report",description: "Can execute a Facility Pair Distance Report", privilege_classification: "Reports")
  end

  def down
	CompanyPrivilege.find_by_name("facility_pair_distance_report").try(:destroy)
  end
end
