class UpdateManagedByShipxCustomerForHold < ActiveRecord::Migration
  def up
    CategoryCodeType.where(category: "Hold").map{|cct| cct.update_attributes(managed_by_shipx_customer: true)}
  end

  def down
    CategoryCodeType.where(category: "Hold").map{|cct| cct.update_attributes(managed_by_shipx_customer: false)}
  end
end
