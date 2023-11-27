class RollbackCategoryCodeCreationLocationGstin < ActiveRecord::Migration
  def up
    CategoryCodeType.where(category: "LocationGSTIN").map(&:destroy)
  end
end
