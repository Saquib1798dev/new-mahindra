class AddCategoryCodeTypeFacilityType < ActiveRecord::Migration
  def up
    CategoryCodeType.create(:category=>"FacilityType", :managed_by_shipx_customer => false) unless CategoryCodeType.where(:category=>"FacilityType").present?
  end

  def down
    CategoryCodeType.where(:category=>"FacilityType", :managed_by_shipx_customer => false).map(&:destroy) if CategoryCodeType.where(:category=>"FacilityType").present?
  end
end
