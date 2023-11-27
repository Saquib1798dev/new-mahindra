class CreateConsignmentEditReasonCodeCategoryCodeType < ActiveRecord::Migration
  def up
  	CategoryCodeType.create(:category=>"ConsignmentEditReasonCode", :managed_by_shipx_customer => true)
  end

  def down
  	category_code = CategoryCodeType.find_by_category("ConsignmentEditReasonCode").try(:destroy)
  end
end
