class CreateReconcileApprovalCategoryCode < ActiveRecord::Migration
  def up
  	CategoryCodeType.create(:category=>"ReconcileReasonCode", :managed_by_shipx_customer => true) if CategoryCodeType.find_by_category("ReconcileReasonCode").blank?
  end

  def down
  	cct = CategoryCodeType.find_by_category("ReconcileReasonCode")
  	cct.try(:destroy) if cct.present?
  end
end
