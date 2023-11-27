class AddBulkLrsZipDocumentTypeCategoryCode < ActiveRecord::Migration
  def up
    CategoryCode.create(name: "LRS ZIP",category: "DocumentType",reference_1: "Trip") if CategoryCode.where(name: "LRS ZIP",category: "DocumentType",reference_1: "Trip").blank?
    cc = CategoryCode.where(category: "DocumentType")
    return unless cc.present?  
    ShipxCustomer.select(:company_id).map(&:company_id).each do |company_id|
      next if company_id.blank?
      CategoryCode.create(name: "LRS ZIP",category: "DocumentType",reference_1: "Trip" ,company_id: company_id) if CategoryCode.where(name: "LRS ZIP",category: "DocumentType",reference_1: "Trip",company_id: company_id).blank?
    end  
  end

  def down
    CategoryCode.where(name: "LRS ZIP",category: "DocumentType",reference_1: "Trip").map(&:destroy) if CategoryCode.where(name: "LRS ZIP",category: "DocumentType",reference_1: "Trip").present?
  end
end
