class AddReturnConsignmentTypeCategoryCode < ActiveRecord::Migration
  def up
    CategoryCode.create(name: "RETURN", category: "ConsignmentType", reference_1: "RETURN") unless CategoryCode.where(name: "RETURN", category: "ConsignmentType", reference_1: "RETURN").present?
  end

  def down
    CategoryCode.where(name: "RETURN", category: "ConsignmentType", reference_1: "RETURN").delete_all
  end
end
