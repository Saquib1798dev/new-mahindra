class CreateMvaEventAndEnableFacilityTypeForQuote < ActiveRecord::Migration
  def up
    unless EventMasterRecord.where(name: 'MARKET_VEHICLE_REQUEST_CREATED', entity_type: 'Quote').present?
      EventMasterRecord.create!(name: 'MARKET_VEHICLE_REQUEST_CREATED', entity_type: 'Quote')
    end
    cc= CategoryCode.where(name: "Corporate Office", category: "FacilityType", description: "Corporate Office").last
    cc.update_attributes(reference_1: "Lr, Challan, Quote") if cc.present?
  end

  def down
    em = EventMasterRecord.where(name: 'MARKET_VEHICLE_REQUEST_CREATED', entity_type: 'Quote')
    em.all.map(&:destroy)
    cc= CategoryCode.where(name: "Corporate Office", category: "FacilityType", description: "Corporate Office").last
    cc.update_attributes(reference_1: "Lr, Challan") if cc.present?
  end
end
