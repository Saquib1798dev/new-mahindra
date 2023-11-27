class AddEntityTypeToFacilityTypeCategoryCode < ActiveRecord::Migration
  def up
    ["Pickup Branch", "Delivery Branch", "Corporate Office", "Pickup Area Office", "Delivery Area Office", "Pickup Regional Office", "Delivery Regional Office", "Pickup Parent Branch", "Delivery Parent Branch", 
      "Bill From/ Bill To", "Bill Processing", "POD Branch", "Event Facility", "Service Facility", "Customer Facility"].each do |f_type|
        cc = CategoryCode.where(name:f_type, category: "FacilityType", description: f_type).last
        cc = CategoryCode.create(name: f_type, category: 'FacilityType', description: f_type) if cc.blank?
        case cc.name
        when "Pickup Branch"            then cc.update_attributes(reference_1: "Lr, Quote, Request")
        when "Delivery Branch"          then cc.update_attributes(reference_1: "Lr, Quote, Request")
        when "Corporate Office"         then cc.update_attributes(reference_1: "Lr")
        when "Pickup Area Office"       then cc.update_attributes(reference_1: "Lr, Quote, Request")
        when "Delivery Area Office"     then cc.update_attributes(reference_1: "Lr, Quote, Request")
        when "Pickup Regional Office"   then cc.update_attributes(reference_1: "Lr, Quote, Request")
        when "Delivery Regional Office" then cc.update_attributes(reference_1: "Lr, Quote, Request")
        when "Pickup Parent Branch"     then cc.update_attributes(reference_1: "Lr, Quote, Request")
        when "Delivery Parent Branch"   then cc.update_attributes(reference_1: "Lr, Quote, Request")
        when "Bill From/ Bill To"       then cc.update_attributes(reference_1: "Contract, Invoice, Lr, SupplementaryServiceOrder")
        when "Bill Processing"          then cc.update_attributes(reference_1: "Contract, Invoice, Lr, SupplementaryServiceOrder")
        when "POD Branch"               then cc.update_attributes(reference_1: "Lr")
        when "Service Facility"         then cc.update_attributes(reference_1: "SupplementaryServiceOrder")
        when "Customer Facility"        then cc.update_attributes(reference_1: "SupplementaryServiceOrder")
        else
        end
      end
  end

  def down
  end
end
