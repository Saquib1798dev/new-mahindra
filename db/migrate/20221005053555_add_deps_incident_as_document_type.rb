class AddDepsIncidentAsDocumentType < ActiveRecord::Migration
  def up
    cc = CategoryCode.where(name: "DepsIncident",category: "EntityType")
    CategoryCode.create(name: "DepsIncident",category: "EntityType") unless cc.present?
  end

  def down
    cc = CategoryCode.where(name: "DepsIncident",category: "EntityType")
    CategoryCode.where(name: "DepsIncident",category: "EntityType").destroy if cc.present?
  end
end
