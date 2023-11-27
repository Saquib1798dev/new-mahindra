class AddUnitTypeCategoryCode < ActiveRecord::Migration
def up
  	CategoryCodeType.create(category: "UnitType",managed_by_shipx_customer: true) if CategoryCodeType.find_by_category("UnitType").blank?
    ["Cartons", "Units", "Bags", "Wooden Box", "Kgs", "Tonnes","Ltrs", "Gms", "Pallets"].each do |ref|
       CategoryCode.create(name: ref ,category: "UnitType") if CategoryCode.where(name: ref,category: "UnitType").blank?
    end
  end

  def down
  	CategoryCodeType.find_by_category("UnitType").destroy if CategoryCodeType.find_by_category("UnitType").present?
  end
end
