class MvaDataCleanup < ActiveRecord::Migration
  def up
    ShipxCustomer.select(:company_id).map(&:company_id).each do |company_id|
      next if company_id.blank?

     VehicleCheckInApprovalTaskType.fetch_vehicle_check_in_approval_task_types(company_id).where(vehicle_check_type_id: MarketVehicleAuth::ACTIVITYTYPE_FIRST_LEVEL).map(&:destroy)
     VehicleCheckInApprovalTaskType.fetch_vehicle_check_in_approval_task_types(company_id).where(vehicle_check_type_id: MarketVehicleAuth::ACTIVITYTYPE_SECOND_LEVEL).map(&:destroy)
    end
  end

  def down
  end
end
