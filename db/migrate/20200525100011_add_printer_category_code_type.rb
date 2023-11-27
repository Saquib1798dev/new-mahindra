class AddPrinterCategoryCodeType < ActiveRecord::Migration
  def up
    CategoryCodeType.create(category: "PrinterCode", managed_by_shipx_customer: true, reference_1_desc: "Type", reference_2_desc: "Facility Code"   )
  end

  def down
    CategoryCodeType.where(category: "PrinterCode").delete_all
  end
end
