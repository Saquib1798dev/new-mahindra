class AddPrivilegeForFacilityDashboard < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name:                     "can_access_facility_dashboard",
                            description:              "Can access Facility Dashboard",
                            privilege_classification: "Settings" )
  end

  def down
    CompanyPrivilege.where( name:                     "can_access_facility_dashboard",
                            description:              "Can access Facility Dashboard",
                            privilege_classification: "Settings" )
                    .map(&:destroy)
  end
end
