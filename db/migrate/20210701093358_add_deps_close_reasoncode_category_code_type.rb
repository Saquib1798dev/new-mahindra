class AddDepsCloseReasoncodeCategoryCodeType < ActiveRecord::Migration
  def up
    CategoryCodeType.create(category: "DEPSCloseReasonCode",managed_by_shipx_customer: true) if CategoryCodeType.find_by_category("DEPSCloseReasonCode").blank?
    ["D - Damage", "D Data -  Damage shipment Data short", "E -  Excess", "E Data S-   Excess shipment data short", "S - Shortage", "S Data - Only data received material short", "S No Split - Shortage received and no Split used", "S Part - Shortage received but split option used", "P - Pilferage", "P Inner – Inner pieces pilferage", "Interchange"].each do |ref|
       CategoryCode.create(name: ref ,category: "DEPSCloseReasonCode") if CategoryCode.where(name: ref,category: "DEPSCloseReasonCode").blank?
    end

    add_column :deps_incidents, :reason_for_closing, :integer unless column_exists?(:deps_incidents, :reason_for_closing)
  end

  def down
    CategoryCodeType.find_by_category("DEPSCloseReasonCode").destroy if CategoryCodeType.find_by_category("DEPSCloseReasonCode").present?
    
    remove_column :deps_incidents, :reason_for_closing if column_exists?(:deps_incidents, :reason_for_closing)
  end
end
