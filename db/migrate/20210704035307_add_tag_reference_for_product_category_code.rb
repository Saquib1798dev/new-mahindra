class AddTagReferenceForProductCategoryCode < ActiveRecord::Migration
  def up
  	ct = CategoryCodeType.where(:category=>"Product", :managed_by_shipx_customer => true ).try(:last)
  	ct.update_attributes(reference_1_desc: "Tags", reference_1_type: "Tags") if ct.present?
  end

  def down
  	ct = CategoryCodeType.where(:category=>"Product", :managed_by_shipx_customer => true ).try(:last)
  	ct.update_attributes(reference_1_desc: nil, reference_1_type: nil) if ct.present?
  end
end
