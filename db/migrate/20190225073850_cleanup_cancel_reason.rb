class CleanupCancelReason < ActiveRecord::Migration
  def up
    cct_1 = CategoryCodeType.where(category: "ReasonForCanceling")
    return unless cct_1.present?
    
		ShipxCustomer.select(:company_id).map(&:company_id).each do |company_id|
			next if company_id.blank?
      ["Duplicate entry", "Customer canceled request", "Incorrect entry", "Lost Intransit", "Can not reach Customer", "Lost in Warehouse", "Other"].each do |cc|
    	  CategoryCode.create(name:cc, category:"ReasonForCanceling", company_id: company_id) if CategoryCode.where(name:cc, company_id: company_id, category:"ReasonForCanceling").blank?
      end
    end
		CategoryCode.where(category: 'ReasonForCanceling', company_id: nil).map(&:destroy)
  end

  def down
  end
end
