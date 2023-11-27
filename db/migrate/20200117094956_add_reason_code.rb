class AddReasonCode < ActiveRecord::Migration
  def up
  	CategoryCodeType.create(:category=>"OverrideInvoiceServce", :managed_by_shipx_customer => true)
  end

  def down
  	CategoryCodeType.where(:category=>"OverrideInvoiceServce").last.try(:destroy)
  end
end
