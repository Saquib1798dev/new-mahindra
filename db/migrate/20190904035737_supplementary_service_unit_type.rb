class SupplementaryServiceUnitType < ActiveRecord::Migration
  def up
    CategoryCodeType.create(category:"SupplementaryServiceUnitType", managed_by_shipx_customer: true) if CategoryCodeType.find_by_category("SupplementaryServiceUnitType").blank?
    ["Absolute", "Bags", "Cartons", "Kgs", "Ltrs",  "Pallets", "Tonnes", "Units", "Wooden Box"].each do |ref|
      CategoryCode.create(name: ref, category: "SupplementaryServiceUnitType") if CategoryCode.where(name: ref, category: "SupplementaryServiceUnitType").blank?
    end
  end

  def down
      CategoryCodeType.find_by_category("SupplementaryServiceUnitType").destroy if CategoryCodeType.find_by_category("SupplementaryServiceUnitType").present?
  end
end

