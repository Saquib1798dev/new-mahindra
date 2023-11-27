class UpdatecategoryCode < ActiveRecord::Migration
  def up
  	cc = CategoryCodeType.where(:category=>"OverrideInvoiceServce")
  	cc.last.update_attributes!(category: "OverrideInvoiceService") if cc.present?
  end

  def down
  end
end
