class EnableFacilityTypeForRevisionRequestHeader < ActiveRecord::Migration
  def up
    ["Pickup Branch", "Delivery Branch", "Corporate Office", "Pickup Area Office", "Delivery Area Office", "Pickup Regional Office", "Delivery Regional Office", "Pickup Parent Branch", "Delivery Parent Branch", 
      "Bill From/ Bill To", "Bill Processing"].each do |f_type|
        cc = CategoryCode.where(name:f_type, category: "FacilityType", description: f_type).last
        next if cc.blank?
        cc.reference_1 = cc.reference_1 + ", RevisionRequestHeader"
        cc.save!
     end
  end

  def down
  end
end
