class RequestCancelReasons < ActiveRecord::Migration
  def up
  	cct_1 = CategoryCodeType.where(category: "ReasonForCancelRequest")
    return unless cct_1.present?
    
		ShipxCustomer.select(:company_id).map(&:company_id).each do |company_id|
			next if company_id.blank?
      ["Duplicate entry", "Customer canceled the request", "Could not verify the request", "Incorrect entry",  "Other"].each do |cc|
    	  CategoryCode.create(name:cc, category:"ReasonForCancelRequest", company_id: company_id) if CategoryCode.where(name:cc, company_id: company_id, category:"ReasonForCancelRequest").blank?
      end
    end
  end

  def down
    CategoryCode.where(category: 'ReasonForCancelRequest').map(&:destroy)
  end
end
