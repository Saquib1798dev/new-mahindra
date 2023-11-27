class EnableTaskForChallan < ActiveRecord::Migration
  def up
    if EventMasterRecord.where(name: "HOLD", entity_type: "Challan").blank?
      EventMasterRecord.create(name: "HOLD", entity_type: "Challan", is_selectable_from_ui: false)
    end
    if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "Challan").blank?
      EventMasterRecord.create(name: "RELEASED_FROM_HOLD", entity_type: "Challan", is_selectable_from_ui: false)
    end
    if EventMasterRecord.where(name: "REJECTED", entity_type: "Challan").blank?
      EventMasterRecord.create(name: "REJECTED", entity_type: "Challan", is_selectable_from_ui: false)
    end

    ["Pickup Branch", "Delivery Branch", "Corporate Office", "Pickup Area Office", "Delivery Area Office", "Pickup Regional Office", "Delivery Regional Office", "Pickup Parent Branch", "Delivery Parent Branch", 
      "Bill From/ Bill To", "Bill Processing"].each do |f_type|
        cc = CategoryCode.where(name:f_type, category: "FacilityType", description: f_type).last
        next if cc.blank?
        case cc.name
        when "Pickup Branch"            then cc.update_attributes(reference_1: "Lr, Quote, Request, Challan")
        when "Delivery Branch"          then cc.update_attributes(reference_1: "Lr, Quote, Request, Challan")
        when "Corporate Office"         then cc.update_attributes(reference_1: "Lr, Challan")
        when "Pickup Area Office"       then cc.update_attributes(reference_1: "Lr, Quote, Request, Challan")
        when "Delivery Area Office"     then cc.update_attributes(reference_1: "Lr, Quote, Request, Challan")
        when "Pickup Regional Office"   then cc.update_attributes(reference_1: "Lr, Quote, Request, Challan")
        when "Delivery Regional Office" then cc.update_attributes(reference_1: "Lr, Quote, Request, Challan")
        when "Pickup Parent Branch"     then cc.update_attributes(reference_1: "Lr, Quote, Request, Challan")
        when "Delivery Parent Branch"   then cc.update_attributes(reference_1: "Lr, Quote, Request, Challan")
        when "Bill From/ Bill To"       then cc.update_attributes(reference_1: "Contract, Invoice, Lr, SupplementaryServiceOrder, Challan")
        when "Bill Processing"          then cc.update_attributes(reference_1: "Contract, Invoice, Lr, SupplementaryServiceOrder, Challan")
        else
        end
      end

    CompanyPrivilege.create(name: "add_challan_hold", description: "Put Challan on Hold", privilege_classification: "Holds") unless CompanyPrivilege.where(name: "add_challan_hold", description: "Put Challan on Hold", privilege_classification: "Holds").present?
    CompanyPrivilege.create(name: "remove_challan_hold", description: "Remove Challan from Hold", privilege_classification: "Holds") unless CompanyPrivilege.where(name: "remove_challan_hold", description: "Remove Challan from Hold", privilege_classification: "Holds").present?
  end

  def down
    if EventMasterRecord.where(name: "HOLD", entity_type: "Challan").present?
       EventMasterRecord.where(name: "HOLD", entity_type: "Challan").delete_all
    end
    if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "Challan").present?
       EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "Challan").delete_all
    end
    if EventMasterRecord.where(name: "REJECTED", entity_type: "Challan").present?
       EventMasterRecord.where(name: "REJECTED", entity_type: "Challan").delete_all
    end
  end
end
