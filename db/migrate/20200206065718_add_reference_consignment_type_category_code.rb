class AddReferenceConsignmentTypeCategoryCode < ActiveRecord::Migration
  def up
  	 cct = CategoryCodeType.find_by_category("ConsignmentType")
  	 cct.update_attributes!(reference_3_desc: "Prevent Auto Delivery?") if cct.present?
  end

  def down
  end
end
