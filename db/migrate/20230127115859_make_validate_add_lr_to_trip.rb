class MakeValidateAddLrToTrip < ActiveRecord::Migration
  def up
    exts_cc = CategoryCode.where(name: "validate_addition_of_lr_to_trip", category: "Extension Point")
    CategoryCode.create(name: "validate_addition_of_lr_to_trip", category: "Extension Point", reference_1: "Specific", reference_2: "shipper, service_provider") unless exts_cc.present?
  end

  def down
    CategoryCode.where(name: "validate_addition_of_lr_to_trip", category: "Extension Point", reference_1: "Specific", reference_2: "shipper, service_provider").map(&:destroy)
  end
end
