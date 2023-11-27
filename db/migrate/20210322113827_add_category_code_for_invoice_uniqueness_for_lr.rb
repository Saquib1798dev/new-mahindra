class AddCategoryCodeForInvoiceUniquenessForLr < ActiveRecord::Migration
  def up
  	cct_1 = CategoryCodeType.where(category: "LrInvoiceNumberUniquenessBy")
  	CategoryCodeType.create(category: "LrInvoiceNumberUniquenessBy", managed_by_shipx_customer: false) unless cct_1.present?
    CategoryCode.create(name: "Shipper", category: "LrInvoiceNumberUniquenessBy") if CategoryCode.where(name: "Shipper", category:"LrInvoiceNumberUniquenessBy").blank?
	CategoryCode.create(name: "Consignor Facility", category: "LrInvoiceNumberUniquenessBy") if CategoryCode.where(name: "Consignor Facility", category: "LrInvoiceNumberUniquenessBy").blank?
  end

  def down
    CategoryCode.where(category:"LrInvoiceNumberUniquenessBy").map(&:destroy) 
    CategoryCodeType.where(category: "LrInvoiceNumberUniquenessBy").map(&:destroy) 
  end
end
