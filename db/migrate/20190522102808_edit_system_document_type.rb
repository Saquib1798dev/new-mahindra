class EditSystemDocumentType < ActiveRecord::Migration
  def up
   ShipxCustomer.select(:company_id).map(&:company_id).each do |company_id|
      next if company_id.blank?
       CategoryCode.where(name: "Packing slip",category: "DocumentType",reference_1: "LR",company_id: company_id).map(&:destroy) if CategoryCode.where(name: "Packing slip",category: "DocumentType",reference_1: "LR",company_id: company_id).present?
       CategoryCode.create(name: "Packing Slip",category: "DocumentType",reference_1: "LR" ,company_id: company_id) if CategoryCode.where(name: name,category: "DocumentType",reference_1: "LR",company_id: company_id).blank?
  end
  end

  def down
  end
end
