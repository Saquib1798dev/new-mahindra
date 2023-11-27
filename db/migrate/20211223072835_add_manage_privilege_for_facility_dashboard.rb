class AddManagePrivilegeForFacilityDashboard < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name:                     "can_manage_facility_dashboard",
                            description:              "Can Manage Facility Dashboard",
                            privilege_classification: "Settings" )
  end

  def down
    CompanyPrivilege.where( name:                     "can_manage_facility_dashboard",
                            description:              "Can Manage Facility Dashboard",
                            privilege_classification: "Settings" )
                    .map(&:destroy)
  end
end
