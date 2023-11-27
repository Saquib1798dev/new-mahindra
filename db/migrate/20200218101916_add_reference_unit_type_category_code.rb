class AddReferenceUnitTypeCategoryCode < ActiveRecord::Migration
  def up
     cct = CategoryCodeType.find_by_category("UnitType")
     cct.update_attributes!(reference_1_desc: "Allow Float ?") if cct.present?    
  end

  def down
  end
end
