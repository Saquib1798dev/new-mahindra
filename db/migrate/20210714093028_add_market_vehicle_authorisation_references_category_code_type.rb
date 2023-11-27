class AddMarketVehicleAuthorisationReferencesCategoryCodeType < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("RequestType")
    cct.update_attributes!(reference_4_desc: "SpotHire?", reference_5_desc: "Require Authorization?") if cct.present?
    
    cct = CategoryCodeType.find_by_category("TripType")
    cct.update_attributes!(reference_4_desc: "SpotHire?", reference_5_desc: "Require Authorization?") if cct.present?

    cct = CategoryCodeType.find_by_category("ConsignmentType")
    cct.update_attributes!(reference_4_desc: "SpotHire?", reference_5_desc: "Require Authorization?") if cct.present?
  end

  def down
    cct = CategoryCodeType.find_by_category("RequestType")
    cct.update_attributes!(reference_4_desc: nil, reference_5_desc: nil) if cct.present?
  
    cct = CategoryCodeType.find_by_category("TripType")
    cct.update_attributes!(reference_4_desc: nil, reference_5_desc: nil) if cct.present?
    
    cct = CategoryCodeType.find_by_category("ConsignmentType")
    cct.update_attributes!(reference_4_desc: nil, reference_5_desc: nil) if cct.present?

  end
end
