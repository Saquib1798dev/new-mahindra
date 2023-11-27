class AddPririotyAsCategoryType < ActiveRecord::Migration
  def up
    CategoryCodeType.create(:category=>"Priority", :managed_by_shipx_customer => true) if CategoryCodeType.where(:category=>"Priority").blank?
  end

  def down
    CategoryCodeType.where(:category=>"Priority").map(&:destroy)
  end
end
