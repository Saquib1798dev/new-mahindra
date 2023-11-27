class AddExemptEwayProcessCategoryCode < ActiveRecord::Migration
  def up
    CategoryCodeType.create(:category=>"EwayBillProcessExemptReason", :managed_by_shipx_customer => true)
  end

  def down
    CategoryCodeType.where(:category=>"EwayBillProcessExemptReason", :managed_by_shipx_customer => true).map(&:destroy)
  end
end
