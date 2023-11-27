class AddEventFacilityTypeToFacilityTypeList < ActiveRecord::Migration
  def up
    CategoryCode.create(name: 'Event Facility', category: 'FacilityType', description: 'Event Facility') if CategoryCode.where(name: 'Event Facility', category: 'FacilityType', description: 'Event Facility').blank?
  end

  def down
    CategoryCode.where(name: 'Event Facility', category: 'FacilityType', description: 'Event Facility').map(&:destroy)
  end
end
