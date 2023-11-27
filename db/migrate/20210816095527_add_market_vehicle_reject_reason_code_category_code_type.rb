class AddMarketVehicleRejectReasonCodeCategoryCodeType < ActiveRecord::Migration
  def up
    CategoryCodeType.create(category: "MarketVehicleRejectReasonCode",managed_by_shipx_customer: true) if CategoryCodeType.find_by_category("MarketVehicleRejectReasonCode").blank?
    add_column :market_vehicle_auths, :reject_reason_code_id, :integer unless column_exists?(:market_vehicle_auths, :reject_reason_code_id)
  end

  def down
    CategoryCodeType.find_by_category("MarketVehicleRejectReasonCode").destroy if CategoryCodeType.find_by_category("MarketVehicleRejectReasonCode").present?   
    remove_column :market_vehicle_auths, :reject_reason_code_id if column_exists?(:market_vehicle_auths, :reject_reason_code_id)
  end
end
