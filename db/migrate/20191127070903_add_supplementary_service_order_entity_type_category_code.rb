class AddSupplementaryServiceOrderEntityTypeCategoryCode < ActiveRecord::Migration
  def up
  	CategoryCode.create(name: "SupplementaryServiceOrder",category: "EntityType") if CategoryCode.where(name: "SupplementaryServiceOrder",category: "EntityType").blank?
  	["SupplementaryServiceOrder"].each do |et|
       CategoryCode.create(name: "GENERAL",category: "DocumentType",reference_1: et ) if CategoryCode.where(name: "General",category: "DocumentType",reference_1: et).blank?
    end
  end

  def down
  	CategoryCode.where(name: "SupplementaryServiceOrder",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "SupplementaryServiceOrder",category: "EntityType").present?
  end
end
