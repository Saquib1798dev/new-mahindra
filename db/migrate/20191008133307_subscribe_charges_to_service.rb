class SubscribeChargesToService < ActiveRecord::Migration
  def up
    ftl_charges = ["lr_charge", "miscellaneous_charge", "brokerage_charge", "additional_stop_charge", "loading_charge", "unloading_charge", "handling_charge", "pod_charge", "demurrage_charge", "night_halt_charge", "late_delivery_charge", "documentation_charge", "fuel_surcharge", "fohv_charge", "pickup_charge", "rov_charge", "mamool_charge", "delivery_charge", "oda_charge", "additional_kms_charge", "additional_hours_charge", "management_fee", "toll_charge", "green_tax_charge", "hsd_charge", "food_charge", "r_and_m_charge", "enroute_charge", "parking_charge", "driver_charge", "union_charge", "head_load_charge", "loading_charge_equipment", "insurance_charge", "discount", "delayed_pickup_penalty", "delayed_placement_penalty", "other_penalty", "pod_delivery_delay_penalty", "damage_penalty", "shortage_penalty", "to_pay_charge", "dacc_charge", "cod_charge"].uniq
    ptl_charges = ["lr_charge", "door_collection_charge", "door_delivery_charge", "miscellaneous_charge", "brokerage_charge", "handling_charge", "loading_charge", "pod_charge", "demurrage_charge", "night_halt_charge", "late_delivery_charge", "unloading_charge", "statistical_charge", "documentation_charge", "fuel_surcharge", "value_collect_charge", "out_of_delivery_area_charge", "holiday_delivery_charge", "holiday_pickup_charge", "fohv_charge", "pickup_charge", "rov_charge", "mamool_charge", "delivery_charge", "oda_charge", "additional_kms_charge", "additional_hours_charge", "management_fee", "toll_charge", "green_tax_charge", "additional_stop_charge", "hsd_charge", "food_charge", "r_and_m_charge", "enroute_charge", "parking_charge", "driver_charge", "union_charge", "head_load_charge", "loading_charge_equipment", "insurance_charge", "discount", "delayed_pickup_penalty", "delayed_placement_penalty", "other_penalty", "pod_delivery_delay_penalty", "damage_penalty", "shortage_penalty", "to_pay_charge", "dacc_charge", "cod_charge"].uniq

    Service.all.select(&:transportation_service?).map do |service|
      next if service.subscribed_charges.present? # avoid duplicates
      charge_types = service.is_full_load ? ftl_charges : ptl_charges
      charge_types.map do |charge_type|
        service.subscribed_charges.create!(charge_type: charge_type)
      end
    end
  end

  def down
  end
end
