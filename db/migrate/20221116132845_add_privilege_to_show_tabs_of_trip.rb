class AddPrivilegeToShowTabsOfTrip < ActiveRecord::Migration
  def up
   CompanyPrivilege.create(:name => "show_trip_type_tabs", :description => "Can Show Trip Type Tabs", privilege_classification: "Manifests") unless CompanyPrivilege.create(:name => "show_trip_type_tabs", :description => "Can Show Trip Type Tabs", privilege_classification: "Manifests").present?
  end

  def down
   CompanyPrivilege.find_by_name("show_trip_type_tabs").try(:destroy)
  end
end
