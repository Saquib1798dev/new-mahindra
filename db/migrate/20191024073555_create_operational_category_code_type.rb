class CreateOperationalCategoryCodeType < ActiveRecord::Migration
  def up
	CategoryCodeType.create(:category=>"OperationalEventReason", :managed_by_shipx_customer => true)
  end

  def down
	CategoryCodeType.where(:category=>"OperationalEventReason", :managed_by_shipx_customer => true).map(&:destroy)
  end
end
