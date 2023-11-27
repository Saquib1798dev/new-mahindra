class RollBackOfSupplemenatryServiceItemsUnitsAllowFloatValues < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("SupplementaryServiceUnitType")
    cct.update_attributes!(reference_1_desc: nil) if cct.present?
    CategoryCode.create(name: "Hours", category: "SupplementaryServiceUnitType") if CategoryCode.where(name: "Hours", category: "SupplementaryServiceUnitType").blank?
    CategoryCode.create(name: "Units", category: "SupplementaryServiceUnitType") if CategoryCode.where(name: "Units", category: "SupplementaryServiceUnitType").blank?
  end

  def down
    cct = CategoryCodeType.find_by_category("SupplementaryServiceUnitType")
    cct.update_attributes!(reference_1_desc: "Float Type?") if cct.present?
    CategoryCode.where(name: "Hours", category: "SupplementaryServiceUnitType").map(&:destroy) unless CategoryCode.where(name: "Hours", category: "SupplementaryServiceUnitType").blank?
    CategoryCode.where(name: "Units", category: "SupplementaryServiceUnitType").map(&:destroy) unless CategoryCode.where(name: "Units", category: "SupplementaryServiceUnitType").blank?
  end
end