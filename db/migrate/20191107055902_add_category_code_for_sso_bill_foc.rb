class AddCategoryCodeForSsoBillFoc < ActiveRecord::Migration
  def up
  	cct_1 = CategoryCodeType.where(category: "ReasonForMarkingSSOBillAsFOC")
  	CategoryCodeType.create(category: "ReasonForMarkingSSOBillAsFOC", managed_by_shipx_customer: true) unless cct_1.present?
  	
  	["Incorrect entry","Other"].each do |cc|
  		CategoryCode.create(name:cc,category:"ReasonForMarkingSSOBillAsFOC" ) if CategoryCode.where(name:cc,category:"ReasonForMarkingSSOBillAsFOC" ).blank?
		end
	end

  def down
      CategoryCode.where('name in (?)', ["Incorrect entry","Other"]).map(&:destroy) 
      CategoryCodeType.where('category in (?)', ["ReasonForMarkingSSOBillAsFOC"]).map(&:destroy) 
  end
 
end
