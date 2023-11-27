class AddSystemRequestTypesToCategory < ActiveRecord::Migration
  def up
  	CategoryCode.create(name: "VEHICLE",category: "SystemRequestType") if CategoryCode.where(name: "VEHICLE",category: "SystemRequestType").blank?
  	CategoryCode.create(name: "CONSIGNMENT",category: "SystemRequestType") if CategoryCode.where(name: "CONSIGNMENT",category: "SystemRequestType").blank?
  end

  def down
  	CategoryCode.where(name: "VEHICLE",category: "SystemRequestType").map(&:destroy) if CategoryCode.where(name: "VEHICLE",category: "SystemRequestType").present?
  	CategoryCode.where(name: "CONSIGNMENT",category: "SystemRequestType").map(&:destroy) if CategoryCode.where(name: "CONSIGNMENT",category: "SystemRequestType").present?
  end
end
