class AddPeriodicityForReport < ActiveRecord::Migration
    def up
  	   cc = CategoryCodeType.where(category: "ReportPeriodicity")
  	   CategoryCodeType.create(category: "ReportPeriodicity", managed_by_shipx_customer: true) unless cc.present?
      
      ShipxCustomer.select(:company_id).map(&:company_id).each do |company_id|
      	next if company_id.blank?
  	   ["none","daily","weekly","custom"].each do |cc|
  		 CategoryCode.create(name:cc, category:"ReportPeriodicity", company_id: company_id) if CategoryCode.where(name:cc, company_id: company_id, category:"ReportPeriodicity" ).blank?
		end
	  end
	end

  def down
  	if CategoryCodeType.where(category: "ReportPeriodicity").present?
  	   CategoryCode.where('name in (?)', ["none","daily","weekly","custom"]).map(&:destroy) 
       CategoryCodeType.where(category: "ReportPeriodicity").map(&:destroy)
    end
  end
end
