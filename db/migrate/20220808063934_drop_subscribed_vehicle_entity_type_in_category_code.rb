class DropSubscribedVehicleEntityTypeInCategoryCode < ActiveRecord::Migration
  def up
    cc = CategoryCode.where(name: "SubscribedVehicle",category: "EntityType")
    CategoryCode.where(name: "SubscribedVehicle",category: "EntityType").destroy_all if cc.present?
  end

  def down
  end
end
