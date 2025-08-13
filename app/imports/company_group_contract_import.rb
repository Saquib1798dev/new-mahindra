require 'shipx/company_group_contract_import_helper'

class CompanyGroupContractImport < BaseImport

  attr_accessor :customer_code, :original_customer_code, :service_name, :origin_company_code, :origin_facility_code, :origin_city, :origin_state, :destination_company_code, 
                :destination_facility_code, :destination_city, :destination_state,  :vehicle_type, :humanized_charge_type, :lower_unit_limit,
                :higher_unit_limit, :min_charges, :max_charges, :forward_transportation_charges_per_unit, :humanized_unit, :product_category, :fixed_charges,
                :invoice_from, :invoice_to, :origin_region_name, :destination_region_name, :attached_vehicle_contract, :attachment_period, :calendar, 
                :minimum_units,:payment_mode, :internal_order_number, :payment_terms, :category, :priority

  FIELDS = {'name'                                     => { title: 'ContractName', mandatory: true},
            'company_id'                               => { modifier: proc{|i,x,v| i.creator_company_id} },
            'creator_id'                               => { modifier: proc{|i,x,v| i.file_upload_user_id} },
            'customer_code'                            => { title: 'ServiceReceiver', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'original_customer_code'                   => { title: 'OriginalCustomer', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'original_customer_group_code'             => { title: 'OriginalCustomerGroup', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'company_group'                            => { title: 'CompanyGroup'},
            'billing_logic_type'                       => { title: 'BillingLogicType'},
            'category'                                 => { title: 'Category', modifier: proc{|i,x,v| i.get_category(x, CategoryCode::CONTRACT, i.creator_company_id)}},
            'priority'                                 => { title: 'Priority', modifier: proc{|i,x,v| v['priority'].presence || 10 }},
            'service_name'                             => { title: 'ServiceName', mandatory: true},
            'origin_company_code'                      => { title: 'OriginCompanyCode',  modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'origin_facility_code'                     => { title: 'OriginFacilityCode', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'origin_city'                              => { title: 'OriginCity'},
            'origin_state'                             => { title: 'OriginState'},
            'destination_company_code'                 => { title: 'DestinationCompanyCode', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'destination_facility_code'                => { title: 'DestinationFacilityCode', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'destination_city'                         => { title: 'DestinationCity'},
            'destination_state'                        => { title: 'DestinationState'},
            'vehicle_type'                             => { title: 'VehicleType'},
            'humanized_charge_type'                    => { title: 'ChargeType'},
            'lower_unit_limit'                         => { title: 'LowerUnit'},
            'higher_unit_limit'                        => { title: 'HigherUnit'},
            'min_charges'                              => { title: 'MinCharge'},
            'max_charges'                              => { title: 'MaxCharge'},
            'minimum_units'                            => { title: 'MinimumUnits'},
            'forward_transportation_charges_per_unit'  => { title: 'Charges'},
            'humanized_unit'                           => { title: 'ChargeUOM'},
            'humanized_range_uom'                      => { title: 'RangeUOM'},
            'product_category'                         => { title: 'ProductCategory'},
            'lane_id'                                  => { title: 'Lane Id'},
            'fixed_charges'                            => { title: 'FixedCharge'},
            'free_units'                               => { title: 'Free Units'},
            'invoice_from'                             => { title: 'InvoiceFrom'},
            'invoice_to'                               => { title: 'InvoiceTo'},
            'origin_region_name'                       => { title: 'OriginRegionName'},
            'destination_region_name'                  => { title: 'DestinationRegionName'},
            'free_hours'                               => { title: 'FreeHours'},
            'calendar'                                 => { title: 'CalendarName'},
            'is_taxable'                               => { title: 'TaxApplicable', type: :boolean},
            'when_to_invoice'                          => { title: 'WhenToInvoice'},
            'when_to_provision'                        => { title: 'WhenToProvision'},
            'billing_cycle_period'                     => { title: 'BillingCyclePeriod'},
            'attached_vehicle_contract'                => { title: 'AttachedVehicleContract'},
            'free_km_period'                           => { title: 'FreeKmsPeriod'},
            'attachment_period'                        => { title: 'AttachmentPeriod'},
            'is_adhoc'                                 => { title: 'DailyAdhocVehicle', type: :boolean},
            'rounding_logic'                           => { title: 'RoundingLogic', modifier: proc{|i,x,v| i.get_rounding_logic(x)}},
            'is_cost_plus_model'                       => { title: 'CostPlusModel', type: :boolean},
            'start_date'                               => { title: 'StartDate', type: :date},
            'end_date'                                 => { title: 'EndDate', type: :date},
            'invoice_group'                            => { title: 'InvoiceGroup'},
            'is_shipper_risk'                          => { title: 'ShipperRisk', type: :boolean},
            'billing_cycle_number_of_invoices_in_the_period' => { title: 'NumberOfInvoicesInThePeriod'},
            'cost_center'                              => { title: 'CostCenter'},
            'profit_center'                            => { title: 'ProfitCenter'},
            'business_area'                            => { title: 'BusinessArea'},
            'credit_days'                              => { title: 'CreditDays'},
            'notes'                                    => { title: 'Notes'},
            'invoice_print_group'                      => { title: 'InvoicePrintLayout'},
            'billing_cycle_starting_day'               => { title: 'StartingDay', modifier: proc{|i,x,v| i.get_billing_cycle_start_day(x) }},
            'billing_cycle_starting_date'              => { title: 'StartingDate'},
            'weight_per_cft'                           => { title: 'WeightPerCFT', type: :float},
            'base_fuel_price'                          => { title: 'FuelPrice'},
            'fuel_location_type'                       => { title: 'FuelLocationType'},
            'fuel_location_id'                         => { title: 'FuelLocation'},
            'average_revision_cycle_period'            => { title: 'AveragingRevisionPeriod'},
            'fuel_effective_date'                      => { title: 'FuelEffectiveDate', type: :date},
            'lane_name'                                => { title: 'LaneName'},
            'payment_mode'                             => { title: 'Payment Mode', modifier: proc{|i,x,v| i.get_payment_mode(x)}},
            'internal_order_number'                    => { title: 'InternalOrderNumber', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)}},
            'payment_terms'                            => { title: 'payment_terms'},
            'facility_category'                        => { title: 'FacilityCategory'},
            'rating_category'                          => { title: 'RatingCategory'},
            'origin_region_radius'                     => { title: 'OriginRegionRadius'},
            'destination_region_radius'                => { title: 'DestinationRegionRadius'},
            'facility_name'                            => { title: 'Facility'},
            'service_item_name'                        => { title: 'ServiceItem'},
            'is_lane_match_external'                   => { title: 'LaneMatchingExtended'},
            'is_rateable_units_external'               => { title: 'RateableUnitsExtended'},
            'pod_destination_facility'                 => { title: 'PodDestinationFacility'},
            'bill_processing_facility'                 => { title: 'BillProcessingFacility'},
            'accounting_facility'                      => { title: 'AccountingFacility'}
           }

   GROUP_FIELDS = {
    'name'                         => { title: 'Contract Name', mandatory: true },
    'original_customer_group_code' => { title: 'Original Customer Group Code', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)} },
    'shipper'                      => { title: 'Shipper', mandatory: true },
    'internal_order_number'        => { title: 'Internal Order Number', modifier: proc{|i,x,v| i.sanitize_xlsx_str(x)} },
    'billing_logic_type'           => { title: 'Billing Logic Type' },
    'invoice_from'                 => { title: 'Invoice From' },
    'invoice_to'                   => { title: 'Invoice To' }
  }


  CONFIG = { model:                Contract,
             dbaction:             :transaction,
             custom_update_action: :freight_contract_create_or_update,
             row_modifiers: [proc {|i, v| i.assign_fuel_location_data(v)}]
           }

  def freight_contract_create_or_update(primary_hash, data_object, live_run, sheet_name = nil)
    Rails.logger.info "freight_contract_create_or_update bhartee sahare #{sheet_name}"
    if sheet_name.eql? "CompanyGroup"
      attrs   = data_object[:header].except(:missing_value_fields).with_indifferent_access
      pc      = ServiceProvider.find_by_code(attrs[:customer_code]) if !@service_provider.shipx_customer? && 
                                                                         ServiceProvider.find_by_code(attrs[:customer_code]).present? &&
                                                                         ServiceProvider.find_by_code(attrs[:customer_code]).shipx_customer?
      creator = User.find_by_id(attrs[:creator_id])
      contract_type = attrs[:customer_code].present? ? nil : GENERAL_CONTRACT
      CompanyGroupContractImportHelper.update_company_group_on_contract(attrs, creator, @service_provider, pc, file_upload_user_id, contract_type)
    else
      Rails.logger.info "Logger 0 -> freight_contract_create_or_update #{primary_hash.inspect}---#{data_object.inspect}"
      attrs   = data_object[:header].except(:missing_value_fields).with_indifferent_access
      pc      = ServiceProvider.find_by_code(attrs[:customer_code]) if !@service_provider.shipx_customer? && 
                                                                         ServiceProvider.find_by_code(attrs[:customer_code]).present? &&
                                                                         ServiceProvider.find_by_code(attrs[:customer_code]).shipx_customer?
      creator = User.find_by_id(attrs[:creator_id])
      Rails.logger.info "Logger 1 -> freight_contract_create_or_update #{attrs.inspect}"
      contract_type = attrs[:customer_code].present? ? nil : GENERAL_CONTRACT
      Rails.logger.info "Logger 2 -> freight_contract_create_or_update #{contract_type.inspect}"
      CompanyGroupContractImportHelper.create_or_update_freight_contract(attrs, creator, @service_provider, pc, file_upload_user_id, contract_type)
    end
  end


  def get_rounding_logic(str)
    case 
    when str.nil?                                                  then nil
    when ['u', 'up','round up'].include?(str.try(:downcase))       then "U"
    when ['d', 'down', 'round down'].include?(str.try(:downcase))  then "D"
    when ['o', 'off', 'round off'].include?(str.try(:downcase))    then "O"
    when ['n', 'none'].include?(str.try(:downcase))                then nil
    else false
    end
  end

  def get_billing_cycle_start_day(str)
    return 1 if str.nil?
    val = 7
    fetched_val = Contract::BILLING_CYCLE_STARTING_DAY.map{|k,v| v if k.downcase == str.downcase}.compact.first
    fetched_val.nil? ? val : fetched_val  
  end

  def assign_fuel_location_data(values)
    fuel_locn_type, fuel_locn_id = nil, nil
    if values['fuel_location_id'].present?
      in_fuel_locn_type, in_fuel_locn_id = values['fuel_location_type'], values['fuel_location_id']
      c_id = values['company_id']

      fuel_locn_type = case in_fuel_locn_type.to_s.strip.downcase
                       when FuelLocation::FUEL_LOCATION_MULTIPLE.downcase then FuelLocation::FUEL_LOCATION_MULTIPLE
                       when "", FuelLocation::FUEL_LOCATION_SINGLE.downcase then FuelLocation::FUEL_LOCATION_SINGLE
                       else in_fuel_locn_type
                       end

      fuel_locn_id = case fuel_locn_type
                     when FuelLocation::FUEL_LOCATION_MULTIPLE
                       FuelLocation.get_list_for(c_id).map{ |k,v| v if k.downcase == in_fuel_locn_id.downcase + " (m)"}.compact.first
                     when FuelLocation::FUEL_LOCATION_SINGLE
                       get_category(in_fuel_locn_id, 'FuelLocation', c_id, true)
                     else
                       in_fuel_locn_id
                     end
    end
    values['fuel_location_type'], values['fuel_location_id'] = fuel_locn_type, fuel_locn_id
  end

  def get_category(str, category_code, c_id, with_id=false)
    return nil if str.nil?
    CategoryCode.list_for(category_code, false, c_id, with_id).map{|k,v| v if k.downcase == str.downcase}.compact.first
  end

  def get_payment_mode(in_value)
    return if in_value.blank?
    _payment_mode = Lr::PAYMENT_MODE.detect { |pm| pm.downcase == in_value.try(:downcase).try(:underscorize) }
    if _payment_mode.nil?
      return false
    else
      return _payment_mode
    end
  end
end
