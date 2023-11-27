class AddEntityTypesToCategoryCode < ActiveRecord::Migration
  def up
  	CategoryCode.create(name: "Invoice",category: "EntityType") if CategoryCode.where(name: "Invoice",category: "EntityType").blank?
  	CategoryCode.create(name: "LR",category: "EntityType") if CategoryCode.where(name: "LR",category: "EntityType").blank?
   	CategoryCode.create(name: "Challan",category: "EntityType") if CategoryCode.where(name: "Challan",category: "EntityType").blank?
  	CategoryCode.create(name: "Trip",category: "EntityType") if CategoryCode.where(name: "Trip",category: "EntityType").blank?
  	CategoryCode.create(name: "Request",category: "EntityType") if CategoryCode.where(name: "Request",category: "EntityType").blank?
    CategoryCode.create(name: "Vehicle",category: "EntityType") if CategoryCode.where(name: "Vehicle",category: "EntityType").blank?
    CategoryCode.create(name: "Driver",category: "EntityType") if CategoryCode.where(name: "Driver",category: "EntityType").blank?
    CategoryCode.create(name: "RFP",category: "EntityType") if CategoryCode.where(name: "RFP",category: "EntityType").blank?
    CategoryCode.create(name: "Response",category: "EntityType") if CategoryCode.where(name: "Response",category: "EntityType").blank?
    CategoryCode.create(name: "Template",category: "EntityType") if CategoryCode.where(name: "Template",category: "EntityType").blank?
  end

  def down
  	CategoryCode.where(name: "Invoice",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "Invoice",category: "EntityType").present?
  	CategoryCode.where(name: "LR",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "LR",category: "EntityType").present?
   	CategoryCode.where(name: "Challan",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "Challan",category: "EntityType").present?
  	CategoryCode.where(name: "Trip",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "Trip",category: "EntityType").present?
  	CategoryCode.where(name: "Request",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "Request",category: "EntityType").present?
    CategoryCode.where(name: "Vehicle",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "Vehicle",category: "EntityType").present?
    CategoryCode.where(name: "Driver",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "Driver",category: "EntityType").present?
    CategoryCode.where(name: "RFP",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "RFP",category: "EntityType").present?
    CategoryCode.where(name: "Response",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "Response",category: "EntityType").present?
    CategoryCode.where(name: "Template",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "Template",category: "EntityType").present?
  end
end
