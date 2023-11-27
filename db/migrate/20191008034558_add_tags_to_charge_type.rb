class AddTagsToChargeType < ActiveRecord::Migration
  def up
    CategoryCodeType.where(category: 'ChargeType').update_all(reference_4_desc: 'Tags')

    # Remove unused charge types
    CategoryCode.where(name: ["base_charge", "hamali_charge", "gc_charge", "administrative_charge", "docket_charge", "drop_charge"], category: 'ChargeType').delete_all

    # Tag Response Charge types
    CategoryCode.where(name: ["additional_stop_charge", "brokerage_charge", "loading_charge", "miscellaneous_charge", "door_delivery_charge", "lr_charge", "door_collection_charge", "unloading_charge"], category: 'ChargeType').update_all("reference_4 = CONCAT(IFNULL(reference_4, ''), '|Response')")

    # Tag Attached Vehicle Charge types
    CategoryCode.where(name: ["additional_kms_charge", "additional_hours_charge", "loading_charge", "unloading_charge", "toll_charge", "handling_charge", "miscellaneous_charge", "parking_charge", "driver_charge", "discount", "delayed_pickup_penalty", "delayed_placement_penalty", "other_penalty", "pod_delivery_delay_penalty", "damage_penalty", "shortage_penalty"], category: 'ChargeType').update_all("reference_4 = CONCAT(IFNULL(reference_4, ''), '|AVO')")
    
    # Tag LR/Challan/TripOrder Charge types
    CategoryCode.where(name: ["lr_charge", "miscellaneous_charge", "brokerage_charge", "additional_stop_charge", "loading_charge", "unloading_charge", "handling_charge", "pod_charge", "demurrage_charge", "night_halt_charge", "late_delivery_charge", "documentation_charge", "fuel_surcharge", "fohv_charge", "pickup_charge", "rov_charge", "mamool_charge", "delivery_charge", "oda_charge", "additional_kms_charge", "additional_hours_charge", "management_fee", "toll_charge", "green_tax_charge", "hsd_charge", "food_charge", "r_and_m_charge", "enroute_charge", "parking_charge", "driver_charge", "union_charge", "head_load_charge", "loading_charge_equipment", "insurance_charge", "discount", "delayed_pickup_penalty", "delayed_placement_penalty", "other_penalty", "pod_delivery_delay_penalty", "damage_penalty", "shortage_penalty", "door_collection_charge", "door_delivery_charge", "statistical_charge", "value_collect_charge", "out_of_delivery_area_charge", "holiday_delivery_charge", "holiday_pickup_charge"], category: 'ChargeType').update_all("reference_4 = CONCAT(IFNULL(reference_4, ''), '|LR')")

    # Tag Invoice Charge types
    CategoryCode.where(name: ["storage_charge", "loading_charge", "miscellaneous_charge", "lr_charge", "unloading_charge"], category: 'ChargeType').update_all("reference_4 = CONCAT(IFNULL(reference_4, ''), '|Invoice')")
    
    # Tag Special Services Charge types
    CategoryCode.where(name: ["to_pay_charge", "dacc_charge", "cod_charge"], category: 'ChargeType').update_all("reference_4 = CONCAT(IFNULL(reference_4, ''), '|Special')")
    # Tag Shipment Minimum Charge types
    CategoryCode.where(name: ["shipment_minimum_charge_offset"], category: 'ChargeType').update_all("reference_4 = CONCAT(IFNULL(reference_4, ''), '|Minimum')")
  end

  def down
    CategoryCode.where(category: 'ChargeType').update_all(reference_4: nil)
    CategoryCodeType.where(category: 'ChargeType').update_all(reference_4_desc: nil)
  end
end
