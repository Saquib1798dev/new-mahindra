class AddPrintFormatTypeCatgory < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("PrintFormatName")
    CategoryCodeType.create(category: "PrintFormatName", managed_by_shipx_customer: true, reference_1_desc: "Print Name", reference_1_type: CategoryCode::CUSTOM_DROP_DOWN+":CustomTemplate:print_templates") unless cct.present?
  end

  def down
    CategoryCodeType.find_by_category("PrintFormatName").destroy if CategoryCodeType.find_by_category("PrintFormatName").present?
  end
end
