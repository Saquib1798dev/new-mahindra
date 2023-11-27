class ServiceItemCategory < ActiveRecord::Migration
  def up
    CategoryCodeType.create(category:"ServiceItem", managed_by_shipx_customer: true) if CategoryCodeType.find_by_category("ServiceItem").blank?
  end

  def down
      CategoryCodeType.find_by_category("ServiceItem")&.destroy if CategoryCodeType.find_by_category("ServiceItem").present?
  end
end

