class AddCancelReasonCodeForCancel < ActiveRecord::Migration
  def up
  	CategoryCodeType.create(:category=>"ReasonForCancelInvoice", :managed_by_shipx_customer => true)
  end

  def down
  	CategoryCodeType.where(:category=>"ReasonForCancelInvoice").last.try(:destroy)
  end
end
