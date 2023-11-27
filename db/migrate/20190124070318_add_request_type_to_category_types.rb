class AddRequestTypeToCategoryTypes < ActiveRecord::Migration
  def up
  	CategoryCodeType.create(category: "SystemRequestType",managed_by_shipx_customer: false) if CategoryCodeType.find_by_category("SystemRequestType").blank?
  	CategoryCodeType.create(category: "RequestType",managed_by_shipx_customer: true,reference_1_desc: "SystemRequestType") if CategoryCodeType.find_by_category("RequestType").blank?
  end

  def down
  	CategoryCodeType.find_by_category("SystemRequestType").destroy if CategoryCodeType.find_by_category("SystemRequestType").present?
  	CategoryCodeType.find_by_category("RequestType").destroy if CategoryCodeType.find_by_category("RequestType").present?
  end
end
