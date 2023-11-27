class UpdateReferenceDecimalCategoryCode < ActiveRecord::Migration
  def up
    CategoryCode.where(category: 'UnitType',name: ["Kgs", "Tonnes", "Litres", "Meters"]).update_all(reference_1: "Y")
  end
end
