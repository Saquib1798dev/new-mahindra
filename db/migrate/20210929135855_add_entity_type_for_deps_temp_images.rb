class AddEntityTypeForDepsTempImages < ActiveRecord::Migration
  def up
    CategoryCode.create(name: "ManifestLrDepsImage",category: "EntityType") if CategoryCode.where(name: "ManifestLrDepsImage",category: "EntityType").blank?
    ["ManifestLrDepsImage"].each do |et|
       CategoryCode.create(name: "DEPS",category: "DocumentType",reference_1: et) if CategoryCode.where(name: "DEPS",category: "DocumentType",reference_1: et).blank?
    end
  end

  def down
    CategoryCode.where(name: "ManifestLrDepsImage",category: "EntityType").map(&:destroy) if CategoryCode.where(name: "ManifestLrDepsImage",category: "EntityType").present?
  end

end
