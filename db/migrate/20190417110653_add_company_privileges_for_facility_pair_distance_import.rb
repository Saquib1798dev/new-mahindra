class AddCompanyPrivilegesForFacilityPairDistanceImport < ActiveRecord::Migration

  def up
    cp = CompanyPrivilege.find_or_create_by_name_and_description_and_privilege_classification("import_facility_pair_distance", "Can upload Facility Pair Distance", "File Uploads")
  end

  def down
  	cp = CompanyPrivilege.find_or_create_by_name_and_description_and_privilege_classification("import_facility_pair_distance", "Can upload Facility Pair Distance", "File Uploads")
    cp.destroy if cp.present?
  end
end
