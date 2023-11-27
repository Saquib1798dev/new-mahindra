class AddAsyncRequestEntityTypeCategoryCode < ActiveRecord::Migration
  def up
  	CategoryCode.create(name: "AsyncRequest",category: "EntityType") if CategoryCode.where(name: "AsyncRequest",category: "EntityType").blank?
  	["AsyncRequest"].each do |et|
       CategoryCode.create(name: "POD ZIP",category: "DocumentType",reference_1: et ) if CategoryCode.where(name: "POD ZIP",category: "DocumentType",reference_1: et).blank?
    end
  end

  def down
  	CategoryCode.where(name: "AsyncRequest",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "AsyncRequest",category: "EntityType").present?
  end
end
