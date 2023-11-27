class AddCompanyContractEntityTypesToCategoryCode < ActiveRecord::Migration
  	def up
  	CategoryCode.create(name: "Company",category: "EntityType") if CategoryCode.where(name: "Company",category: "EntityType").blank?
  	CategoryCode.create(name: "Contract",category: "EntityType") if CategoryCode.where(name: "Contract",category: "EntityType").blank?
    ["Company","Contract"].each do |et|
       CategoryCode.create(name: "GENERAL",category: "DocumentType",reference_1: et ) if CategoryCode.where(name: "General",category: "DocumentType",reference_1: et).blank?
    end
   end

  def down
  	CategoryCode.where(name: "Company",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "Company",category: "EntityType").present?
  	CategoryCode.where(name: "Contract",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "Contract",category: "EntityType").present?
  end
end
