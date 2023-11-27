class AddCompanyPrivilegeForMarketVehicleAuths < ActiveRecord::Migration
  def up
     CompanyPrivilege.create(name: "can_manage_market_vehicle_approval", description: "Can Manage Market Vehicle Approval", privilege_classification: "Vehicles") unless CompanyPrivilege.where(name: "can_manage_market_vehicle_approval", description: "Can Manage Market Vehicle Approval", privilege_classification: "Vehicles").present?
     CompanyPrivilege.create(name: "can_approve_market_vehicle", description: "Can Approve Market Vehicle", privilege_classification: "Vehicles") unless CompanyPrivilege.where(name: "can_approve_market_vehicle", description: "Can Approve Market Vehicle", privilege_classification: "Vehicles").present?

  end

  def down
    cp = CompanyPrivilege.where(name: "can_manage_market_vehicle_approval", description: "Can Manage Market Vehicle Approval", privilege_classification: "Vehicles")
    cp.map(&:destroy) if cp.present?

    cp = CompanyPrivilege.where(name: "can_approve_market_vehicle", description: "Can Approve Market Vehicle Approval", privilege_classification: "Vehicles")
    cp.map(&:destroy) if cp.present?

  end
end
