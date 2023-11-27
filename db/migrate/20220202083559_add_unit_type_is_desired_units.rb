class AddUnitTypeIsDesiredUnits < ActiveRecord::Migration
  def up
    CategoryCodeType.where(category: "UnitType").update_all(reference_2_desc: "Is Desired Units?", reference_2_type: "BooleanValues")
    CategoryCode.where(category: "UnitType", name: [ConsignmentContent::CARTONS, ConsignmentContent::UNITS, ConsignmentContent::BAGS, ConsignmentContent::WOODEN_BOX, ConsignmentContent::PALLETS, ConsignmentContent::GALLONS]).update_all(reference_2: "Yes")
    CategoryCode.where(category: "UnitType").where("name not in (?)", [ConsignmentContent::CARTONS, ConsignmentContent::UNITS, ConsignmentContent::BAGS, ConsignmentContent::WOODEN_BOX, ConsignmentContent::PALLETS, ConsignmentContent::GALLONS]).update_all(reference_2: "No")
  end

  def down
    CategoryCodeType.where(category: "UnitType").update_all(reference_2_desc: "", reference_2_type: "")
    CategoryCode.where(category: "UnitType").update_all(reference_2: "")
  end
end
