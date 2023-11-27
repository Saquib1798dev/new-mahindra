class CreateFacilityTypeCategoryCode < ActiveRecord::Migration
  def up
    ["Pickup Branch", "Delivery Branch", "Corporate Office", "Pickup Area Office", "Delivery Area Office", "Pickup Regional Office", "Delivery Regional Office", "Pickup Parent Branch", "Delivery Parent Branch", "Bill From/ Bill To", "Bill Processing", "POD Branch", "Event Facility"].each do |ft|
    CategoryCode.create(name: ft, category: 'FacilityType', description: ft) if CategoryCode.create(name: ft, category: 'FacilityType', description: ft).blank?
    end
  end

  def down
    CategoryCode.where(name: ["Pickup Branch", "Delivery Branch", "Corporate Office", "Pickup Area Office", "Delivery Area Office", "Pickup Regional Office", "Delivery Regional Office", "Pickup Parent Branch", "Delivery Parent Branch", "Bill From/ Bill To", "Bill Processing", "POD Branch", "Event Facility"], category: 'FacilityType').delete_all
  end
end
