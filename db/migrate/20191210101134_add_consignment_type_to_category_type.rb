class AddConsignmentTypeToCategoryType < ActiveRecord::Migration
  def up
  	CategoryCodeType.create(category: "SystemConsignmentType",managed_by_shipx_customer: false) if CategoryCodeType.find_by_category("SystemConsignmentType").blank?
    CategoryCodeType.create(category: "ConsignmentType",managed_by_shipx_customer: true,reference_1_desc: "SystemConsignmentType",reference_2_desc: "Internal") if CategoryCodeType.find_by_category("ConsignmentType").blank?
    CategoryCode.create(category: "SystemConsignmentType", company_id: nil, name: "POD") if CategoryCode.where(category: "SystemConsignmentType", company_id: nil, name: 'POD').blank?
    CategoryCode.create(category: "ConsignmentType", name: "POD", company_id: nil, reference_1: "POD", reference_2: "Y") if CategoryCode.where(category: "ConsignmentType", name: "POD", company_id: nil).blank?
  end

  def down
  	CategoryCodeType.find_by_category("SystemConsignmentType").destroy if CategoryCodeType.find_by_category("SystemConsignmentType").present?
    CategoryCodeType.find_by_category("ConsignmentType").destroy if CategoryCodeType.find_by_category("ConsignmentType").present?
    CategoryCode.where(category: "SystemConsignmentType", company_id: nil, name: "POD").destroy if CategoryCode.where(category: "SystemConsignmentType", company_id: nil, name: 'POD').present?
    CategoryCode.where(category: "ConsignmentType", name: "POD", company_id: nil, reference_1: "POD", reference_2: "Y").destroy if CategoryCode.where(category: "ConsignmentType", name: "POD", company_id: nil).present?
  end
end
