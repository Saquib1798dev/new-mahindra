class EditCategoryCodeDocumentTypes < ActiveRecord::Migration
  def up
    CategoryCode.where(name: "General", category: 'DocumentType').each do |cc|
      cc.update_attribute(:name, "GENERAL")
    end

     ShipxCustomer.select(:company_id).map(&:company_id).each do |company_id|
      next if company_id.blank?
	      ["LR","Challan", "Trip"].each do |ref|
	        CategoryCode.where(name: "Lr Copy",category: "DocumentType",company_id: company_id,reference_1: ref).map(&:destroy) if CategoryCode.where(name: "Lr Copy",category: "DocumentType",company_id: company_id,reference_1: ref).present?
	      	CategoryCode.where(name: "Pod Zip",category: "DocumentType",company_id: company_id,reference_1: ref).map(&:destroy) if CategoryCode.where(name: "Pod Zip",category: "DocumentType",company_id: company_id,reference_1: ref).present?
	        CategoryCode.where(name: "Pod zip",category: "DocumentType",company_id: company_id,reference_1: ref).map(&:destroy) if CategoryCode.where(name: "Pod zip",category: "DocumentType",company_id: company_id,reference_1: ref).present?
	      end
     end
 
	["LR","Challan", "Trip"].each do |ref|
	    CategoryCode.create(name: "POD ZIP",category: "DocumentType",reference_1: ref) if CategoryCode.where(name: "POD ZIP",category: "DocumentType",reference_1: ref).blank?
	    CategoryCode.create(name: "LR Copy",category: "DocumentType",reference_1: ref) if CategoryCode.where(name: "LR Copy",category: "DocumentType",reference_1: ref).blank?
	end
  end

  def down
  end
end
