class ReasonForCanceling < ActiveRecord::Migration
  def up
  	cct_1 = CategoryCodeType.where(category: "ReasonForCanceling")
  	CategoryCodeType.create(category: "ReasonForCanceling", managed_by_shipx_customer: true) unless cct_1.present?
  	
  	["Duplicate entry","Customer canceled request","Incorrect entry","Lost Intransit","Can not reach Customer","Lost in Warehouse","Other"].each do |cc|
  		CategoryCode.create(name:cc,category:"ReasonForCanceling" ) if CategoryCode.where(name:cc,category:"ReasonForCanceling" ).blank?
	end
end


  def down
      CategoryCode.where('name in (?)', ["Duplicate entry","Customer canceled request","Incorrect entry","Lost Intransit","Can not reach Customer","Lost in Warehouse","Other"]).map(&:destroy) 
      CategoryCodeType.where('category in (?)', ["ReasonForCanceling"]).map(&:destroy) 
    end
  end