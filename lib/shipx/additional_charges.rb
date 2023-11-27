module AdditionalCharges
  X_PICKUP_CHARGE = "pickup_charge"

  FREIGHT_CHARGE_DESCRIPTION = 'freight_charge'

  PAYMENT   = {:description => "payment", :fixed => true, :applicable_tax_rate => 0}


  FREIGHT_CHARGE = {:description => 'freight_charge', :fixed => false, :applicable_tax_rate => 0}
  ROAD_LR_CHARGE     = {:description => "lr_charge", :fixed => true, :applicable_tax_rate => 0, :display => 'LR charge'}
  DETENTION_CHARGE = {:description => 'detention_charge', :fixed => true, :applicable_tax_rate => 0, :unit_measure => DAYS}
  MISCELLANEOUS_CHARGE = {:description => 'miscellaneous_charge', :fixed => true, :applicable_tax_rate => 0, :unit_measure => ABSOLUTE}
  FOHV_CHARGE = {:description => 'fohv_charge', :fixed => true, :applicable_tax_rate => 0, :unit_measure => PERCENTAGE, :on => :consignment_value, :display => 'FOHV Charge'}
  ROV_CHARGE = {:description => 'rov_charge', :fixed => true, :applicable_tax_rate => 0, :unit_measure => PERCENTAGE, :on => :consignment_value, :display => 'ROV Charge'}

  SERVICE_TAX         = {:description => "service_tax", :fixed => true, :applicable_tax_rate => 0, :display => 'Service Tax' }
  CGST_TAX            = {:description => "cgst_tax", :fixed => true, :applicable_tax_rate => 0, :display => 'CGST Tax' }
  SGST_TAX            = {:description => "sgst_tax", :fixed => true, :applicable_tax_rate => 0, :display => 'SGST Tax' }
  IGST_TAX            = {:description => "igst_tax", :fixed => true, :applicable_tax_rate => 0, :display => 'IGST Tax' }
  UTGST_TAX           = {:description => "utgst_tax", :fixed => true, :applicable_tax_rate => 0, :display => 'UTGST Tax' }

  PICKUP_CHARGE     = {:description => X_PICKUP_CHARGE, :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0}
  INSURANCE_CHARGE  = {:description => "insurance_charge", :fixed => false, :applicable_tax_rate => 0}


  ROAD_PICKUP_CHARGE = {:description => "door_collection_charge", :fixed => true, :applicable_tax_rate => 0}
  ROAD_DROP_CHARGE   = {:description => "door_delivery_charge", :fixed => true, :applicable_tax_rate => 0}

  LOADING_CHARGE = {:description => 'loading_charge', :fixed => true, :applicable_tax_rate => 0}
  UNLOADING_CHARGE = {:description => 'unloading_charge', :fixed => true, :applicable_tax_rate => 0}
  FUEL_SURCHARGE = {:description => 'fuel_surcharge', :fixed => true, :applicable_tax_rate => 0, :unit_measure => PERCENTAGE, on: :freight_charge }
  MANAGEMENT_FEE = {:description => 'management_fee', :fixed => true, :applicable_tax_rate => 0, :unit_measure => PERCENTAGE, on: :freight_charge }

  LASHING_CHARGE = {:description => 'lashing_charge', :fixed => true, :applicable_tax_rate => 0}
  MAMOOL_CHARGE = {:description => 'mamool_charge', :fixed => true, :applicable_tax_rate => 0, :unit_measure => ABSOLUTE}


  STATISTICAL_CHARGE = {:description => 'statistical_charge', :fixed => true, :applicable_tax_rate => 0}
  HANDLING_CHARGE = {:description => 'handling_charge', :fixed => true, :applicable_tax_rate => 0, :unit_measure => ABSOLUTE}
  DOCUMENTATION_CHARGE = {:description => 'documentation_charge', :fixed => true, :applicable_tax_rate => 0}

  VALUE_COLLECT_CHARGE        = {:description => 'value_collect_charge', :fixed => true, :applicable_tax_rate => 0}
  TO_PAY_CHARGE               = {:description => 'to_pay_charge', :fixed => true, :applicable_tax_rate => 0, :unit_measure => ABSOLUTE}
  OUT_OF_DELIVERY_AREA_CHARGE = {:description => 'out_of_delivery_area_charge', :fixed => true, :applicable_tax_rate => 0}
  HOLIDAY_DELIVERY_CHARGE     = {:description => 'holiday_delivery_charge', :fixed => true, :applicable_tax_rate => 0}
  HOLIDAY_PICKUP_CHARGE       = {:description => 'holiday_pickup_charge', :fixed => true, :applicable_tax_rate => 0}
  SHIPMENT_MINIMUM_CHARGE     = {:description => 'shipment_minimum_charge_offset', :fixed => true, :applicable_tax_rate => 0, :unit_measure => ABSOLUTE, :only_minimum => true, :display => 'Shipment Minimum Charge'}
  STORAGE_CHARGE              = {:description => 'storage_charge', :fixed => true, :applicable_tax_rate => 0, :display => 'Storage Charge'}
  BROKERAGE_CHARGE            = {:description => 'brokerage_charge', :fixed => true, :applicable_tax_rate => 0, :unit_measure => ABSOLUTE}
  DELIVERY_CHARGE             = {:description => 'delivery_charge', :fixed => true, :applicable_tax_rate => 0}
  ODA_CHARGE                  = {:description => 'oda_charge', :fixed => true, :applicable_tax_rate => 0, :display => 'ODA Charge'}
  DACC_CHARGE                 = {:description => 'dacc_charge', :fixed => true, :applicable_tax_rate => 0, :display => 'DACC Charge'}
  ADDITIONAL_KMS_CHARGE       = {:description => 'additional_kms_charge', :fixed => true, :applicable_tax_rate => 0, :unit_measure => ADDITIONAL_KMS, :display => 'Additional KMs Charge'}
  ADDITIONAL_HOURS_CHARGE     = {:description => 'additional_hours_charge', :fixed => true, :applicable_tax_rate => 0, :unit_measure => HOURS, :display => 'Additional Hours Charge'}

  TOLL_CHARGE     = {:description => 'toll_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0}
  GREEN_TAX_CHARGE     = {:description => 'green_tax_charge', :fixed => false, :applicable_tax_rate => 0}
  HSD_CHARGE     = {:description => 'hsd_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'HSD Charge'}
  FOOD_CHARGE    = {:description => 'food_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Food Charge'}
  R_AND_M_CHARGE = {:description => 'r_and_m_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'R & M Charge'}
  ENROUTE_CHARGE = {:description => 'enroute_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Enroute Charge'}
  PARKING_CHARGE = {:description => 'parking_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Parking CHGS'}
  DRIVER_CHARGE  = {:description => 'driver_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Driver charge'}
  ADDITIONAL_STOP_CHARGE     = {:description => 'additional_stop_charge', :fixed => false, :unit_measure => ADDITIONAL_STOPS, :applicable_tax_rate => 0}
  UNION_CHARGE               = {:description => 'union_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0}
  HEAD_LOAD_CHARGE           = {:description => 'head_load_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0}
  LOADING_CHARGE_EQUIPMENT   = {:description => 'loading_charge_equipment', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => "Loading/Unloading Charge - Equipment"}
  COD_CHARGE                 = {:description => 'cod_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'COD Charge'}
  POD_CHARGE                 = {:description => 'pod_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'POD Charge'}
  DEMURRAGE_CHARGE           = {:description => 'demurrage_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Demurrage Charge'}
  HALTING_CHARGE            = {:description => 'night_halt_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Night Halt Charge'}
  LATE_DELIVERY_CHARGE       = {:description => 'late_delivery_charge', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Late Delivery Charge'}

# Penalties
  DISCOUNT                   = {:description => 'discount', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Discount', penalty: true}
  DELAYED_DELIVERY_PENALTY   = {:description => 'delayed_delivery_penalty', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Delayed Delivery Penalty', penalty: true}
  DELAYED_PICKUP_PENALTY     = {:description => 'delayed_pickup_penalty', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Delayed Pickup Penalty', penalty: true}
  DELAYED_PLACEMENT_PENALTY  = {:description => 'delayed_placement_penalty', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Delayed Placement Penalty', penalty: true}
  OTHER_PENALTY              = {:description => 'other_penalty', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Other Penalty', penalty: true}
  POD_DELIVERY_DELAY_PENALTY = {:description => 'pod_delivery_delay_penalty', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'POD Delivery Delay Penalty', penalty: true}
  DAMAGE_PENALTY             = {:description => 'damage_penalty', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Damage Penalty', penalty: true}
  SHORTAGE_PENALTY           = {:description => 'shortage_penalty', :fixed => false, :unit_measure => ABSOLUTE, :applicable_tax_rate => 0, :display => 'Shortage Penalty', penalty: true}

  PENALTIES = [DISCOUNT, DELAYED_PICKUP_PENALTY, DELAYED_PLACEMENT_PENALTY, OTHER_PENALTY, POD_DELIVERY_DELAY_PENALTY, DAMAGE_PENALTY, SHORTAGE_PENALTY]
  #ATTACHED_VEHICLE_ADDITIONAL_CHARGES = [ADDITIONAL_KMS_CHARGE, ADDITIONAL_HOURS_CHARGE, LOADING_CHARGE, UNLOADING_CHARGE, TOLL_CHARGE, HANDLING_CHARGE, MISCELLANEOUS_CHARGE, PARKING_CHARGE, DRIVER_CHARGE] + PENALTIES

  MEDIATOR_CHARGES         = [BROKERAGE_CHARGE, SERVICE_TAX].map{|x| x[:description]}
  ALL_CHARGE_COMPONENTS    =  [FREIGHT_CHARGE, DETENTION_CHARGE, ROAD_LR_CHARGE, FOHV_CHARGE, ROV_CHARGE,
                               ROAD_PICKUP_CHARGE, ROAD_DROP_CHARGE, LOADING_CHARGE, UNLOADING_CHARGE,
                               FUEL_SURCHARGE, STATISTICAL_CHARGE, HANDLING_CHARGE, DOCUMENTATION_CHARGE, 
                               VALUE_COLLECT_CHARGE, TO_PAY_CHARGE, OUT_OF_DELIVERY_AREA_CHARGE, HOLIDAY_DELIVERY_CHARGE,
                               HOLIDAY_PICKUP_CHARGE, LASHING_CHARGE, MAMOOL_CHARGE, PICKUP_CHARGE, INSURANCE_CHARGE, 
                               STORAGE_CHARGE, BROKERAGE_CHARGE, DELIVERY_CHARGE, ODA_CHARGE, DACC_CHARGE, TOLL_CHARGE, GREEN_TAX_CHARGE,
                               MANAGEMENT_FEE ,HALTING_CHARGE,LATE_DELIVERY_CHARGE,
                               ADDITIONAL_STOP_CHARGE, ADDITIONAL_KMS_CHARGE, ADDITIONAL_HOURS_CHARGE, HSD_CHARGE, FOOD_CHARGE, R_AND_M_CHARGE,
                               ENROUTE_CHARGE, PARKING_CHARGE, UNION_CHARGE, HEAD_LOAD_CHARGE, LOADING_CHARGE_EQUIPMENT, COD_CHARGE,POD_CHARGE,DEMURRAGE_CHARGE,
                               DRIVER_CHARGE, MISCELLANEOUS_CHARGE, SHIPMENT_MINIMUM_CHARGE] + PENALTIES + [SERVICE_TAX, IGST_TAX, CGST_TAX, SGST_TAX, UTGST_TAX]

#  MY_ABBREVIATION_HASH = Hash.new(false)
#  my_abbreviation_array = ["lr", "fohv", "rov", "ihc"]
#  my_abbreviation_array.each { |word|; MY_ABBREVIATION_HASH[word] = true}

  #CHARGE_TYPE_DISPLAY_DESCRIPTION = (ALL_CHARGE_COMPONENTS).inject({}) { |hash, cc| hash[cc[:description]] = cc[:display] || cc[:description].try(:humanize); hash }


  #Currently all charge types and service are taxable and taxed at fixed rate. This will change
#  TAXABALE_SERVICES = Service.all
#  TAX_CHARGES     = [SERVICE_TAX, CGST_TAX, SGST_TAX, IGST_TAX, UTGST_TAX]
#  TAXABLE_CHARGES = ALL_CHARGE_COMPONENTS - TAX_CHARGES
#  #Tax rate hash is { "Service Name" => { "ChargeType" => "Rate"}}
#  TAX_RATE = {}
#  TAXABALE_SERVICES.each do |service|
#    tax_rate = {} ;
#    tax_rate[service.effective_start1] = service.tax_rate_hash(1) if service.effective_start1.present?
#    tax_rate[service.effective_start2] = service.tax_rate_hash(2) if service.effective_start2.present?
#    TAX_RATE[service.name] = Hash[*TAXABLE_CHARGES.map{|ch| [ch[:description], tax_rate]}.flatten]
#  end
#  TAX_RATE[nil] = Hash[*TAXABLE_CHARGES.map{|ch| [ch[:description], {} ]}.flatten]

end
