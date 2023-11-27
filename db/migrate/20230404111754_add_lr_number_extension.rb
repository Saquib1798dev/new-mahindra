class AddLrNumberExtension < ActiveRecord::Migration
  def up
   exts_cc = CategoryCode.where(name: "generate_custom_consignment_number", category: "Extension Point")
   CategoryCode.create(name: "generate_custom_consignment_number", category: "Extension Point", reference_1: "Specific", reference_2: "company, service_provider") unless exts_cc.present?
  end
 
  def down
   CategoryCode.where(name: "generate_custom_consignment_number", category: "Extension Point", reference_1: "Specific", reference_2: "company, service_provider").map(&:destroy)
  end
end
