class AddYesPreventAutoDeliveryForSystemConsignmentTypePod < ActiveRecord::Migration
  def up
  	cct = CategoryCode.find_by_category("SystemConsignmentType")
  	cct.update_attributes!(reference_3: "Y") if cct.present?
  end

  def down
  end
end
