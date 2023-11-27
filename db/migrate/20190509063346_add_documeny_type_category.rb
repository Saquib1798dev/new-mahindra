class AddDocumenyTypeCategory < ActiveRecord::Migration
  def up
  	CategoryCodeType.create(category: "EntityType",managed_by_shipx_customer: false) if CategoryCodeType.find_by_category("EntityType").blank?
  	CategoryCodeType.create(category: "DocumentType",managed_by_shipx_customer: true,reference_1_desc: "EntityType") if CategoryCodeType.find_by_category("DocumentType").blank?
  end

  def down
  	CategoryCodeType.find_by_category("EntityType").destroy if CategoryCodeType.find_by_category("EntityType").present?
  	CategoryCodeType.find_by_category("DocumentType").destroy if CategoryCodeType.find_by_category("DocumentType").present?
  end

end
