class MakeExtensionPointAsCc < ActiveRecord::Migration
  def up
    exts_cc = CategoryCode.where(name: "tax_exempt_required", category: "Extension Point", reference_1: "Specific", reference_2: "shipper, service_provider")
    CategoryCode.create(name: "tax_exempt_required", category: "Extension Point", reference_1: "Specific", reference_2: "shipper, service_provider") unless exts_cc.present?
  end

  def down
    CategoryCode.where(name: "tax_exempt_required", category: "Extension Point", reference_1: "Specific", reference_2: "shipper, service_provider").map(&:destroy)
  end
end
