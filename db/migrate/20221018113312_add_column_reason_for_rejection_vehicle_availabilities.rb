class AddColumnReasonForRejectionVehicleAvailabilities < ActiveRecord::Migration
  def up
    CategoryCodeType.create(category: "VehicleAvailabilityRejectReasonCode",managed_by_shipx_customer: true) if CategoryCodeType.find_by_category("VehicleAvailabilityRejectReasonCode").blank?
    ["Vehicle expired", "Document Expired", "Driving License Not Valid"].each do |ref|
       CategoryCode.create(name: ref ,category: "VehicleAvailabilityRejectReasonCode") if CategoryCode.where(name: ref,category: "VehicleAvailabilityRejectReasonCode").blank?
    end

    add_column :vehicle_availabilities, :reason_for_reject, :string unless column_exists?(:vehicle_availabilities, :reason_for_reject)
  end

  def down
    CategoryCodeType.find_by_category("VehicleAvailabilityRejectReasonCode").destroy if CategoryCodeType.find_by_category("VehicleAvailabilityRejectReasonCode").present?
    
    remove_column :vehicle_availabilities, :reason_for_reject if column_exists?(:deps_incidents, :reason_for_reject)
  end
end
