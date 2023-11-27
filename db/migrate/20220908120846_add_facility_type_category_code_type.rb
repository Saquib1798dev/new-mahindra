class AddFacilityTypeCategoryCodeType < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.where(:category=>"FacilityType").last
    if cct.present?
     cct.update_attributes!(reference_1_desc: "Eligible Entity", reference_2_desc: "Extended?", reference_2_type: CategoryCode::BOOLEAN_VALUES)
    else
     CategoryCodeType.create(:category=>"FacilityType", :managed_by_shipx_customer => false, reference_1_desc: "Eligible Entity", reference_2_desc: "Extended?", reference_2_type: CategoryCode::BOOLEAN_VALUES)
    end
  end

  def down
    CategoryCodeType.where(:category=>"FacilityType", :managed_by_shipx_customer => false).map(&:destroy) if CategoryCodeType.where(:category=>"FacilityType").present?
  end
end
