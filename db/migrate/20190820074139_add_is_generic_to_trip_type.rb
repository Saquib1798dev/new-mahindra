class AddIsGenericToTripType < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("TripType")
    cct.update_attributes!(reference_1_desc: "Is Generic?") if cct.present?
  end

  def down
    cct = CategoryCodeType.find_by_category("TripType")
    cct.update_attributes!(reference_1_desc: nil) if cct.present?
  end
end
