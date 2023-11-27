class AddVehicleOrderPrivilege < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_view_vehicle_orders_tab",
                            description: "Can View Vehicle Orders Tab",
                            privilege_classification: "Consignments")
  end

  def down
    CompanyPrivilege.where(name: "can_view_vehicle_orders_tab",
                           description: "Can View Vehicle Orders Tab",
                           privilege_classification: "Consignments").map(&:destroy)
  end
end
