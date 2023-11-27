class AddReasonForRequestCancelingCategory < ActiveRecord::Migration
  def up
  	cct_1 = CategoryCodeType.where(category: "ReasonForCancelRequest")
    CategoryCodeType.create(category: "ReasonForCancelRequest", managed_by_shipx_customer: true) unless cct_1.present?
  end

  def down
  	 CategoryCodeType.where('category in (?)', ["ReasonForCancelRequest"]).map(&:destroy)
  end
end
