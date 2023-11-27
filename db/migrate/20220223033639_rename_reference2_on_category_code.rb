class RenameReference2OnCategoryCode < ActiveRecord::Migration
  def up
    CategoryCodeType.where(category: 'UnitType').update_all(reference_2_desc: 'Discrete Packages?')
  end

  def down
    CategoryCodeType.where(category: "UnitType").update_all(reference_2_desc: "Is Desired Units?")
  end
end
