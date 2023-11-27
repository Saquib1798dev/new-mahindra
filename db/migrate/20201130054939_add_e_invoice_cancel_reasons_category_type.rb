class AddEInvoiceCancelReasonsCategoryType < ActiveRecord::Migration
  def up
    CategoryCodeType.create(:category=>"EInvoiceCancelReasons", :managed_by_shipx_customer => true) if CategoryCodeType.find_by_category("EInvoiceCancelReasons").blank?
  end

  def down
    CategoryCodeType.where(:category=>"EInvoiceCancelReasons", :managed_by_shipx_customer => true).map(&:destroy)
  end
end
