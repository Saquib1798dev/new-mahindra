# == Schema Information
#
# Table name: contracts
#
#  id                                             :integer          not null, primary key
#  name                                           :string(255)
#  start_date                                     :date
#  end_date                                       :date
#  provided_service_option_id                     :integer
#  created_at                                     :datetime
#  updated_at                                     :datetime
#  vendor_id                                      :integer
#  customer_id                                    :integer
#  creator_company_id                             :integer
#  gc_or_lr_charge                                :decimal(12, 3)
#  notes                                          :text
#  credit_days                                    :integer
#  is_shipper_risk                                :boolean          default(FALSE)
#  is_cost_plus_model                             :boolean          default(FALSE)
#  is_payment_passing_through                     :boolean
#  request_id                                     :integer
#  weight_per_cft                                 :decimal(12, 3)
#  cost_plus_percentage                           :decimal(12, 3)   default(0.0)
#  when_to_invoice                                :string(255)      default("delivered_with_pod")
#  invoice_group                                  :string(255)      default("")
#  billing_cycle_period                           :string(255)      default("monthly")
#  billing_cycle_number_of_invoices_in_the_period :integer          default(1)
#  billing_cycle_starting_day                     :integer          default(1)
#  billing_cycle_starting_date                    :integer          default(1)
#  defined_by                                     :string(255)      default("truck")
#  is_defined_by_consignment                      :boolean
#  set_by_fuel                                    :boolean          default(FALSE)
#  base_fuel_price                                :decimal(12, 3)
#  upper_rate_revision_point                      :decimal(12, 3)
#  lower_rate_revision_point                      :decimal(12, 3)
#  upper_rate_revision_val                        :decimal(12, 3)
#  lower_rate_revision_val                        :decimal(12, 3)
#  revision_unit                                  :string(255)
#  fuel_location_id                               :integer
#  invoice_from_id                                :integer
#  invoice_to_id                                  :integer
#  creator_id                                     :integer
#  updater_id                                     :integer
#  trip_level_charge_required                     :boolean          default(FALSE)
#  invoice_print_group                            :string(255)      default("")
#  cost_center                                    :string(255)
#  profit_center                                  :string(255)
#  business_area                                  :string(255)
#  is_taxable                                     :boolean
#
# Indexes
#
#  idx_contracts_on_customer_vendor_provided_service_op  (customer_id,vendor_id,provided_service_option_id)
#  index_contracts_on_request_id                         (request_id)
#

module ContractsHelper
  def shipper_or_carrier_risk(boolean)
    boolean == true ? 'Shipper Risk' : 'Carrier Risk'
  end

  def defined_by_humanized(contract, contract_type=VENDOR)
    case contract.defined_by
    when Contract::DEFINED_BY_CONSIGNMENT, Contract::DEFINED_BY_TRUCK, Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
      contract.defined_by.humanize
    when Contract::DEFINED_BY_ATTACHED_VEHICLE
      contract.is_adhoc? ? 'Daily Vehicle' : contract_type.eql?(VENDOR) ? 'Leased vehicle' : 'Provided vehicle'
    end
  end

  def contract_invoicing_info(cost_plus_percentage)
    "Cost plus + #{cost_plus_percentage}%"
  end

  def rating_rule_display_partial(rating_rule)
    case 
    when rating_rule.only_minimum? then 'edit_rates_additional_minimum' 
    when rating_rule.unit_is_additional_kms? && rating_rule.defined_by_truck? then 'edit_rates_additional_kms' 
    else 'edit_rates_additional_default' 
    end 
  end

  def company_name_title(contract_type)
    case contract_type
    when VENDOR then "Vendor Name"
    else "Customer Name"
    end
  end

  def company_name(contract, contract_type)
    case contract_type
    when VENDOR then contract.vendor_name
    else contract.customer_name
    end 
  end

  def contract_sub_type(contract, contract_type)
    case contract_type
    when VENDOR then VENDOR
    else contract.customer_contract_sub_type
    end 
  end

#  def attached_vehicle_additional_charge_unit(rating_rule, charge_type)
#    charge_types = RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_AVO)
#    charge_type = charge_types.include?(charge_type) ? charge_type : charge_types.first
#    RatingRule.valid_rating_uoms_for(charge_type, rating_rule.try(:shipx_customer), Contract::DEFINED_BY_ATTACHED_VEHICLE).first || RatingRule::ABSOLUTE
#  end

  def show_truck_type?(contract)
    contract.defined_by.eql?(Contract::DEFINED_BY_ATTACHED_VEHICLE) || (contract.is_for_full_load? && contract.defined_by.eql?(Contract::DEFINED_BY_TRUCK)) 
  end

  def product_header(contract)
    case contract.defined_by
    when Contract::DEFINED_BY_CONSIGNMENT
      "Product Category"
    when Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
      "Service Item"
    else
      nil
    end
  end

  def product_detail(contract, rating_rule)
    case contract.defined_by
    when Contract::DEFINED_BY_CONSIGNMENT
      rating_rule.product_category&.name
    when Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
      rating_rule.service_item&.display_name
    else
      ""
    end
  end

  def truck_facility_header(contract)
    return "Facility Category / Facility" if contract.is_for_supplementary_service?
    show_truck_type?(contract) ? "Vehicle / Facility Category" : "Facility Category"
  end

  def truck_facility_detail(contract, rating_rule)
    return "#{rating_rule.facility_category&.name} / #{rating_rule.facility&.full_name}" if contract.is_for_supplementary_service? && (rating_rule.facility_category.present? || rating_rule.facility.present?)
    show_truck_type?(contract) ?
      "#{rating_rule.serviced_truck_category.try(:name)} / #{rating_rule.facility_category.try(:name)}" :
      "#{rating_rule.facility_category.try(:name)}"
  end

  def inherited_from_contract_details(inherited_from, contract_type)
    return nil unless inherited_from.present?
    if inherited_from.customer.blank?
      "#{inherited_from.name} (ALL) -- #{inherited_from.provided_service_option&.name}"
    elsif contract_type == VENDOR
      "#{inherited_from.name} (#{inherited_from.vendor&.name}) -- #{inherited_from.provided_service_option&.name}"
    else
      "#{inherited_from.name} (#{inherited_from.customer&.name}) -- #{inherited_from.provided_service_option&.name}"
    end
  end

end
