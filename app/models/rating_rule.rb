class RatingRule < ActiveRecord::Base

# Rating UOM
  ABSOLUTE                       = 'Absolute'
  KMS                            = 'Kms'
  PER_TON_KM                     = 'Ton Km'
  PER_CFT_KM                     = 'Cft Km'
  PERCENTAGE_OF_VALUE            = '% Value'
  PERCENTAGE_OF_FREIGHT          = '% Freight'
  PERCENTAGE_OF_TOTAL            = '% Total'
  PERCENTAGE_OF_FREIGHT_REVENUE  = '% Frgt Rev'
  PERCENTAGE_OF_TOTAL_REVENUE    = '% Ttl Rev'


  #DAYS
  #PER_LR
  #ADDITIONAL_STOPS
  #ADDITIONAL_KMS
  #HOURS
  #Request::ROAD_WEIGHT_MEASURES
  #ConsignmentContent.road_unit_types
# Backward compatibility uoms
  PERCENTAGE                  = 'Percentage'
  PRINCIPAL_KGS               = 'Sell Kgs'
  INVOICE_VALUE               = 'Invoice Value'
  INVOICE_VALUE_PER_KG        = 'Value/Kg'
  PICKUP_ATTEMPTS             = 'Pic Atmpts'
  DELIVERY_ATTEMPTS           = 'Del Atmpts'
  ATTEMPTS_UOM                = [PICKUP_ATTEMPTS, DELIVERY_ATTEMPTS]
  BACKWARD_COMPATIBILITY_UOMS = [PRINCIPAL_KGS] + ATTEMPTS_UOM

# Default Charge Types
  FREIGHT_CHARGE              = 'freight_charge'
  ADDITIONAL_KMS_CHARGE       = 'additional_kms_charge'
  ADDITIONAL_STOP_CHARGE      = 'additional_stop_charge'
  DETENTION_CHARGE            = 'detention_charge'
  ADDITIONAL_HOURS_CHARGE     = 'additional_hours_charge'
  SHIPMENT_MINIMUM_CHARGE     = 'shipment_minimum_charge_offset'
  TO_PAY_CHARGE               = 'to_pay_charge'

  FOHV_CHARGE                 = 'fohv_charge'
  ROV_CHARGE                  = 'rov_charge'
  MANAGEMENT_FEE              = 'management_fee'
  FUEL_SURCHARGE              = 'fuel_surcharge'

  SERVICE_TAX         = "service_tax"
  CGST_TAX            = "cgst_tax"
  SGST_TAX            = "sgst_tax"
  IGST_TAX            = "igst_tax"
  UTGST_TAX           = "utgst_tax"
  GST_TAXES = [CGST_TAX, SGST_TAX, IGST_TAX, UTGST_TAX]
  TAXES = GST_TAXES + [SERVICE_TAX]

  RATING_TAG_LR         = 'LR'
  RATING_TAG_INVOICE    = 'Invoice'
  RATING_TAG_AVO        = 'AVO'
  RATING_TAG_RESPONSE   = 'Response'
  RATING_TAG_SPECIAL    = 'Special'
  RATING_TAG_MINIMUM    = 'Minimum'
  RATING_TAG_SO         = 'SO'
  RATING_TAG_PICKUP     = 'Pickup'
  RATING_TAG_DROP       = 'Drop'

# ChargeType - UOM map
  CHARGE_TYPE_UOM_MAP         = {
                                  SHIPMENT_MINIMUM_CHARGE => [ABSOLUTE],
                                  ADDITIONAL_STOP_CHARGE => [ABSOLUTE, ADDITIONAL_STOPS],
                                  ADDITIONAL_KMS_CHARGE => [ADDITIONAL_KMS],
                                  DETENTION_CHARGE => [DAYS],
                                  ADDITIONAL_HOURS_CHARGE => [HOURS],
                                }

  NEW_ADDITIONAL_CHARGE_TYPE  = 'additional'
  #
#  FULL_LOAD_UNITS             = [ABSOLUTE, KMS, PERCENTAGE, PER_TON_KM] +  Request::ROAD_WEIGHT_MEASURES
#  CARTONS_AND_UNITS           = [ConsignmentContent::CARTONS, ConsignmentContent::UNITS, ConsignmentContent::WOODEN_BOX, ConsignmentContent::LTRS]
#  PARTIAL_LOAD_UNITS          = Request::ROAD_WEIGHT_MEASURES + CARTONS_AND_UNITS + [PERCENTAGE, PER_TON_KM]
#  FULL_LOAD_ADDNL_UNITS       = FULL_LOAD_UNITS + [PER_LR]
#  PARTIAL_LOAD_ADDNL_UNITS    = PARTIAL_LOAD_UNITS + [PER_LR]
#  PARTIAL_LOAD_UNITS_FOR_EDIT = [ABSOLUTE] + PARTIAL_LOAD_ADDNL_UNITS
#  ATTACHED_VEHICLE_UNITS      = [KMS, HOURS]
  
  # stampable
  audited                     :associated_with => :contract, allow_mass_assignment: true, except: :rating_rule_logic
  belongs_to                  :lane_service
  has_one                     :lane, through: :lane_service
  belongs_to                  :contract, inverse_of: :rating_rules
  belongs_to                  :serviced_truck_category
  belongs_to                  :facility_category, :class_name => 'CategoryCode'
  belongs_to                  :product_category,  :class_name => 'CategoryCode'
  belongs_to                  :response
  belongs_to                  :facility
  belongs_to                  :service_item

  attr_accessor               :vehilce_type

  validates_presence_of       :contract_id
  validates_presence_of       :lane_service_id, unless: Proc.new { |r| r.defined_by_attached_vehicle? || r.defined_by_supplementary_service? }
  validates_presence_of       :serviced_truck_category_id, :if => Proc.new { |r| r.truck_category_mandatory? }
  validates_numericality_of   :forward_transportation_charges_per_unit, greater_than_or_equal_to: 0, message:  '^Charge per unit / Charge % is invalid'
  validates_numericality_of   :lower_unit_limit,  :greater_than_or_equal_to => 0, :allow_blank => true, :message => '^From unit range is invalid'
  validates_numericality_of   :higher_unit_limit, :greater_than_or_equal_to => 0, :allow_blank => true, :message => '^To unit range is invalid'
  validates_numericality_of   :number_of_free_detention_days, :greater_than_or_equal_to => 0, :allow_blank => true, :message => '^Number of detention days should be a valid number'
  validate                    :should_be_a_valid_range
  validate                    :validate_max_and_min_charges
  validate                    :has_valid_product_and_facility_categories
  validate                    :has_valid_rating_category, if: Proc.new { |r| r.rating_category.present? }
  validate                    :validate_attached_vehicle_truck_uniqueness, if: Proc.new { |r| r.contract&.is_defined_by_attached_vehicle? }
  validate                    :freight_charge_disallowed_for_inherited_contract, if: Proc.new { |r| r.charge_type == RatingRule::FREIGHT_CHARGE }

  #before_save                 :remove_unit_limits_if_required
  before_save                 :define_rating_rule_logic
  before_save                 :set_range_uom_if_required
  scope  :valid_for_date, lambda { |date| where('rating_rules.start_date <= ? and rating_rules.end_date >= ?', date, date) }

  # acts_as_xapian              :texts => [:lane_name],
  #                             :terms => [[:contract_id_to_s, "W", "reference1"]]
                                        

  def self.charge_types
    return @charge_types if @charge_types_fetched_at.present? && @charge_types_fetched_at >= 10.minutes.ago
    @charge_types_fetched_at = Time.current
    @charge_types = RatingRule.cache_fetch(expires_in=6.hours) do
      charge_types = {}
      CategoryCode.code_objects_for(CategoryCode::CHARGE_TYPE, nil).each do |charge|
        charge_types[charge.name] = Hash.new.tap do |hash|
                                    hash[:description] = charge.description.presence || charge.name.to_s.humanize
                                    hash[:penalty] = charge.reference_1.to_s.upcase == "Y"
                                    hash[:tax] = charge.reference_2.to_s.upcase == "Y"
                                    hash[:tags] = charge.reference_4.to_s.split("|").select(&:present?)
                                    sequence = charge.reference_3.present? ? charge.reference_3.to_i : 99999
                                    sequence = 800000 + sequence if charge.reference_2.to_s.upcase == "Y"
                                    sequence = 600000 + sequence if charge.reference_1.to_s.upcase == "Y"
                                    hash[:sequence] = sequence 
                                    hash[:id] = charge.id
                                  end
      end
      charge_types
    end
  end

  def self.charge_type_descriptions
    RatingRule.charge_types.map { |charge_type, details| [charge_type, details[:description]] }.to_h
  end

  def self.charges_for_tag(tag, options={})
    RatingRule.charge_types.select do |type, details| 
      details[:tags].include?(tag.presence) ||
        (options[:include_freight].present? && type == RatingRule::FREIGHT_CHARGE) ||
        (options[:include_minimum].present? && details[:tags].include?(RatingRule::RATING_TAG_MINIMUM))
    end
  end

  def self.charge_types_for_tag(tag, options={})
    RatingRule.charges_for_tag(tag, options).keys
  end

  def self.pickup_charge_types
    RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_PICKUP)
  end

  def self.drop_charge_types
    RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_DROP)
  end

  def self.penalties
    RatingRule.charge_types.select { |charge_type, details| details[:penalty].present? }.keys
  end

  def self.facility_category_id_for(rateable, charge_type)
    RatingRule.pickup_charge_types.include?(charge_type) ?
      rateable.origin_facility_category_id :
      rateable.destination_facility_category_id
  end

  def self.facility_category_ids_for(rateable, charge_type)
    RatingRule.pickup_charge_types.include?(charge_type) ?
      rateable.origin_facility_category_ids :
      rateable.destination_facility_category_ids
  end

  def self.valid_item_uoms(shipx_customer=nil)
    ConsignmentContent.road_unit_types(shipx_customer)
  end

  def self.valid_service_order_item_uoms(shipx_customer=nil)
    SupplementaryServiceOrderLine.supplementary_service_unit_types(shipx_customer)
  end

  def valid_service_order_item_uoms
    @service_order_item_uoms ||= RatingRule.valid_service_order_item_uoms(shipx_customer)
  end

  def unit_is_valid_service_order_item_uom?
    valid_service_order_item_uoms.include?(unit)
  end

   def range_uom_is_valid_service_order_item_uom?
    valid_service_order_item_uoms.include?(range_uom)
  end

  def self.valid_weight_uoms
    Request::ROAD_WEIGHT_MEASURES
  end

  def self.valid_volume_uoms
    Request::ROAD_VOLUME_MEASURES
  end

  def self.valid_attempts_uoms
    [PICKUP_ATTEMPTS, DELIVERY_ATTEMPTS]
  end

  def self.valid_freight_uoms(shipx_customer=nil, defined_by=nil)
    if defined_by == Contract::DEFINED_BY_ATTACHED_VEHICLE
      [KMS, ABSOLUTE] # To store min kms
    else
      ([ABSOLUTE, KMS, PER_TON_KM, PER_CFT_KM, PERCENTAGE_OF_VALUE, PRINCIPAL_KGS, PERCENTAGE_OF_FREIGHT_REVENUE, PERCENTAGE_OF_TOTAL_REVENUE] +
        RatingRule.valid_weight_uoms +
        RatingRule.valid_volume_uoms +
        RatingRule.valid_item_uoms(shipx_customer)).uniq
    end
  end

  def self.default_additional_uoms(shipx_customer=nil, defined_by=nil)
    if defined_by == Contract::DEFINED_BY_ATTACHED_VEHICLE
      [ABSOLUTE]
    elsif defined_by == Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
      RatingRule.valid_supplementary_service_uoms(shipx_customer)
    else
      RatingRule.valid_freight_uoms(shipx_customer, defined_by) + RatingRule.valid_attempts_uoms + [PER_LR, PERCENTAGE_OF_FREIGHT]
    end
  end

  def self.valid_supplementary_service_uoms(shipx_customer=nil)
    RatingRule.valid_service_order_item_uoms(shipx_customer) +
      [ABSOLUTE, PERCENTAGE_OF_FREIGHT, PERCENTAGE_OF_TOTAL] +
      RatingRule.valid_weight_uoms +
      RatingRule.valid_volume_uoms
  end
    

#  def self.valid_rating_uoms(shipx_customer=nil, defined_by=nil)
#    RatingRule.default_additional_uoms(shipx_customer, defined_by) + 
#      [DAYS, HOURS, PER_LR, ADDITIONAL_KMS, ADDITIONAL_STOPS]
#  end

  def self.valid_rating_uoms_for(charge_type, shipx_customer=nil, defined_by=nil)
    if charge_type == FREIGHT_CHARGE
      RatingRule.valid_freight_uoms(shipx_customer, defined_by)
    elsif CHARGE_TYPE_UOM_MAP[charge_type].present?
      CHARGE_TYPE_UOM_MAP[charge_type]
    else
      RatingRule.default_additional_uoms(shipx_customer, defined_by)
    end
  end

  def self.unit_types_with_ranges(shipx_customer=nil, defined_by=nil, charge_type=nil )
    if defined_by == Contract::DEFINED_BY_ATTACHED_VEHICLE
      return charge_type.present? && CHARGE_TYPE_UOM_MAP[charge_type].present? ? CHARGE_TYPE_UOM_MAP[charge_type] : [ADDITIONAL_KMS, HOURS]
    elsif defined_by != Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE
      return (RatingRule.valid_weight_uoms +
        RatingRule.valid_volume_uoms +
        RatingRule.valid_attempts_uoms +
        RatingRule.valid_item_uoms(shipx_customer) +
        [KMS, PRINCIPAL_KGS, INVOICE_VALUE, INVOICE_VALUE_PER_KG]).uniq
    else 
      # returning all supplementary service order unit types. We should make this based on one of reference
      return (RatingRule.valid_service_order_item_uoms(shipx_customer) +
              RatingRule.valid_weight_uoms +
              RatingRule.valid_volume_uoms).uniq
    end
  end

  def self.unit_types_with_minimum_units(shipx_customer = nil)
    RatingRule.valid_weight_uoms + RatingRule.valid_volume_uoms + RatingRule.valid_attempts_uoms + [KMS, PRINCIPAL_KGS] +  RatingRule.valid_item_uoms(shipx_customer)
  end

  def self.allow_range?(charge_type, defined_by, unit=nil, shipx_customer=nil)
    return true if Contract::DEFINED_BY_ATTACHED_VEHICLE == defined_by && [FREIGHT_CHARGE, ADDITIONAL_KMS_CHARGE, ADDITIONAL_HOURS_CHARGE].include?(charge_type)
    return false unless [Contract::DEFINED_BY_CONSIGNMENT, Contract::DEFINED_BY_TRUCK, Contract::DEFINED_BY_SUPPLEMENTARY_SERVICE].include?(defined_by)
    return false if charge_type == DETENTION_CHARGE
    unit.blank? ||
      ((RatingRule.valid_rating_uoms_for(charge_type, shipx_customer, defined_by).include?(unit) || [INVOICE_VALUE].include?(unit) || [INVOICE_VALUE_PER_KG].include?(unit)) &&
        RatingRule.unit_types_with_ranges(shipx_customer, defined_by).include?(unit))
  end

  def self.allow_minimum_units?(unit, shipx_customer = nil)
    unit.present? && RatingRule.unit_types_with_minimum_units(shipx_customer).include?(unit)
  end

  def self.allow_free_units?(unit)
    unit.present? && RatingRule.unit_types_with_ranges.include?(unit)
  end

  def self.percentage_unit_types
    [PERCENTAGE, PERCENTAGE_OF_VALUE, PERCENTAGE_OF_FREIGHT, PERCENTAGE_OF_TOTAL, PERCENTAGE_OF_TOTAL_REVENUE, PERCENTAGE_OF_FREIGHT_REVENUE]
  end
  
  # for defaulting purpose alone
  def self.percentage_by_value_charge_types
    [FOHV_CHARGE, ROV_CHARGE, FREIGHT_CHARGE]
  end

  def self.percentage_by_freight_charge_types
    [MANAGEMENT_FEE, FUEL_SURCHARGE]
  end

  def self.base_value_for_percentage(charge_type, rateable, unit=PERCENTAGE)
    RatingRule.new(charge_type: charge_type, unit: unit).base_value_for_percentage(rateable)
  end

  RatingRule.valid_weight_uoms.each do |to_measure|
    define_method("lower_unit_limit_in_#{to_measure.downcase}") {
      _unit = range_uom_is_principal_kgs? ? Quote::KGS : range_uom
      unit_break_is_defined? ? TranstechHelper.convert_weight(_unit, lower_unit_limit_or_zero, to_measure) : 0
    }

    define_method("higher_unit_limit_in_#{to_measure.downcase}") {
      _unit = range_uom_is_principal_kgs? ? Quote::KGS : range_uom
      unit_break_is_defined? ? TranstechHelper.convert_weight(_unit, higher_unit_limit_or_a_big_value, to_measure) : 0
    }
  end

  RatingRule.valid_volume_uoms.each do |to_measure|
    define_method("lower_unit_limit_in_#{to_measure.downcase}") {
      unit_break_is_defined? ? TranstechHelper.convert_volume(range_uom, lower_unit_limit_or_zero, to_measure, shipx_customer&.use_acft) : 0
    }

    define_method("higher_unit_limit_in_#{to_measure.downcase}") {
      unit_break_is_defined? ? TranstechHelper.convert_volume(range_uom, higher_unit_limit_or_a_big_value, to_measure, shipx_customer&.use_acft) : 0
    }
  end

  def lane_name
    lane.try(:name)
  end

  def contract_id_to_s
    contract_id.to_s
  end

  def min_charges
    [read_attribute(:min_charges).to_f, min_charges_from_units.to_f].max
  end

  def min_charges_from_units
    return 0.0 unless minimum_units.to_f > 0.0 && RatingRule.allow_minimum_units?(unit, shipx_customer)
    charge_per_unit * minimum_units + fixed_charges.to_f
  end

  def fixed_charges_per_unit
    read_attribute(:fixed_charges_per_unit).to_f
  end

  def transportation_charges_per_unit
    forward_transportation_charges_per_unit
  end

  def fixed_charges
    read_attribute(:fixed_charges).to_f
  end

  def forward_transportation_charges_per_unit
    read_attribute(:forward_transportation_charges_per_unit).to_f
  end

  def origin_name
    @origin_name ||= lane.try(:origin_name)
  end

  def destination_name
    @destination_name ||= lane.try(:destination_name)
  end

  def lane_is_selectable?(arc, origin_data=nil, destination_data=nil)
    arc.present? && lane.present? && lane.is_selectable?(arc, origin_data, destination_data)
  end

  def meditator_id
    response.try(:meditator_id)
  end

  def unit_is_principal_kgs?
    unit == PRINCIPAL_KGS
  end

  def range_uom_is_principal_kgs?
    range_uom == PRINCIPAL_KGS
  end

  def unit_is_a_distance_measure?
    unit == KMS
  end

  def range_uom_is_a_distance_measure?
    range_uom == KMS
  end

  def range_uom_is_a_additional_kms?
    range_uom == ADDITIONAL_KMS
  end

  def range_uom_is_a_additional_hours?
    range_uom == HOURS
  end

  def unit_is_absolute?
    unit == ABSOLUTE
  end

  def unit_is_percentage?
    RatingRule.percentage_unit_types.include?(unit)
  end

  def unit_is_percentage_of_value?
    unit == PERCENTAGE_OF_VALUE
  end

  def unit_is_percentage_of_freight?
    unit == PERCENTAGE_OF_FREIGHT
  end

  def unit_is_percentage_of_freight_revenue?
    unit == PERCENTAGE_OF_FREIGHT_REVENUE
  end

  def unit_is_percentage_of_total_revenue?
    unit == PERCENTAGE_OF_TOTAL_REVENUE
  end

  def unit_is_percentage_of_total?
    unit == PERCENTAGE_OF_TOTAL
  end

  def unit_is_per_lr?
    unit == PER_LR
  end

  def unit_is_additional_stops?
    unit == ADDITIONAL_STOPS
  end

  def unit_is_additional_kms?
    unit == ADDITIONAL_KMS
  end

  def unit_is_additional_hours?
    unit == HOURS
  end

  def unit_is_a_weight_measure?
    RatingRule.valid_weight_uoms.include?(unit)
  end

  def range_uom_is_a_weight_measure?
    RatingRule.valid_weight_uoms.include?(range_uom)
  end

  def unit_is_a_volume_measure?
    RatingRule.valid_volume_uoms.include?(unit)
  end

  def range_uom_is_a_volume_measure?
    RatingRule.valid_volume_uoms.include?(range_uom)
  end

  def unit_is_pertonkm?
    unit == PER_TON_KM
  end

  def unit_is_percftkm?
    unit == PER_CFT_KM
  end

  def unit_is_pickup_attempts?
    unit == PICKUP_ATTEMPTS
  end

  def range_uom_is_pickup_attempts?
    range_uom == PICKUP_ATTEMPTS
  end

  def unit_is_delivery_attempts?
    unit == DELIVERY_ATTEMPTS
  end

  def range_uom_is_delivery_attempts?
    range_uom == DELIVERY_ATTEMPTS
  end

  def range_uom_is_invoice_value?
    range_uom == INVOICE_VALUE
  end

  def range_uom_is_invoice_value_per_kg?
    range_uom == INVOICE_VALUE_PER_KG
  end

  def valid_item_uoms
    return @item_uoms if @item_uoms.present?
    cache = Thread.current[:contract_uoms_map]
    cache_key = "#{contract_id}" if cache.is_a?(Hash)
    @item_uoms = cache[cache_key] if cache_key.present? && cache.keys.include?(cache_key)
    if @item_uoms.blank?
      @item_uoms = RatingRule.valid_item_uoms(shipx_customer)
      cache[cache_key] = @item_uoms if cache_key.present?
    end
    @item_uoms
  end

  def unit_is_item_uom?
    valid_item_uoms.include?(unit)
  end

  def range_uom_is_item_uom?
    valid_item_uoms.include?(range_uom)
  end

  def unit_is_rateable_item_uom?(rateable_unit_type)
    unit_is_item_uom? && unit == rateable_unit_type
  end

  def unit_break_is_defined?
    lower_unit_limit.present? || higher_unit_limit.present?
  end

  def addnl_km_constraint_met?(distance)
    return true unless range_uom_is_a_additional_kms? && unit_break_is_defined?
    return false unless distance.present?
    lower_unit_limit_or_zero <= distance && higher_unit_limit_or_a_big_value >= distance
  end

  def addnl_hours_constraint_met?(hours)
    return true unless range_uom_is_a_additional_hours? && unit_break_is_defined?
    return false unless hours.present?
    lower_unit_limit_or_zero <= hours && higher_unit_limit_or_a_big_value >= hours
  end

  def matches_truck_category?(truck_category_id)
    serviced_truck_category_id.blank? || serviced_truck_category.try(:truck_category_id) == truck_category_id
  end

  def matches_facility_category?(rateable)
    facility_category_id.blank? || facility_category_id == RatingRule.facility_category_id_for(rateable, charge_type)
  end

  def matches_product_category?(input_product_category_id)
    product_category_id.blank? || product_category_id == input_product_category_id
  end

  def matches_rating_category?(rateable)
    rating_category.blank? || !rateable.respond_to?(:rating_category) || rating_category == rateable.rating_category
  end

  def matches_service_item?(input_service_item_id)
    service_item_id.blank? || service_item_id == input_service_item_id
  end

  def matches_product?(input_product_category_id, input_service_item_id)
    #(product_category_id.blank? && service_item_id.blank?) || product_category_id == input_product_category_id || service_item_id == input_service_item_id
    #Below will work because rule will have only one of product category or service item configured. So, other will be always true. So, test is only for one of two.
    matches_product_category?(input_product_category_id) && matches_service_item?(input_service_item_id)
  end

  def range_uom
    return nil unless unit_break_is_defined?
    read_attribute(:range_uom).presence || unit
  end

  def weight_constraint_met?(rateable)
    return true unless range_uom_is_a_weight_measure? && unit_break_is_defined?
    weight = rateable_units_ignoring_free_units(rateable, nil, true)
    self.send(("lower_unit_limit_in_" + range_uom.downcase).to_sym).to_f <= weight && self.send(("higher_unit_limit_in_" + range_uom.downcase).to_sym).to_f >= weight
  end

  def volume_constraint_met?(rateable)
    return true unless range_uom_is_a_volume_measure? && unit_break_is_defined?
    volume = rateable_units_ignoring_free_units(rateable, nil, true)
    self.send(("lower_unit_limit_in_" + range_uom.downcase).to_sym).to_f <= volume && self.send(("higher_unit_limit_in_" + range_uom.downcase).to_sym).to_f >= volume
  end

  def distance_constraint_met?(rateable)
    return true unless range_uom_is_a_distance_measure? && unit_break_is_defined?
    distance = rateable_units_ignoring_free_units(rateable, nil, true)
    return false unless distance.present?
    lower_unit_limit_or_zero <= distance && higher_unit_limit_or_a_big_value >= distance
  end

  def principal_kgs_contraint_met?(rateable)
    return true unless range_uom_is_principal_kgs? && unit_break_is_defined?
    principal_kgs = rateable_units_ignoring_free_units(rateable, nil, true)
    lower_unit_limit_in_kgs <= principal_kgs && higher_unit_limit_in_kgs >= principal_kgs
  end

  def attempts_contraint_met?(rateable)
    return true unless rateable.is_a?(Lr)
    pickup_attempts_contraint_met?(rateable) && delivery_attempts_contraint_met?(rateable)
  end

  def pickup_attempts_contraint_met?(rateable)
    return true unless range_uom_is_pickup_attempts? && unit_break_is_defined?
    pickup_attempts = rateable_units_ignoring_free_units(rateable, nil, true)
    lower_unit_limit_or_zero <= pickup_attempts && higher_unit_limit_or_a_big_value >= pickup_attempts
  end

  def delivery_attempts_contraint_met?(rateable)
    return true unless range_uom_is_delivery_attempts? && unit_break_is_defined?
    delivery_attempts = rateable_units_ignoring_free_units(rateable, nil, true)
    lower_unit_limit_or_zero <= delivery_attempts && higher_unit_limit_or_a_big_value >= delivery_attempts
  end

  def contents_for_unit_type(rateable, input_product_category_id, criteria='default_prouduct_category', input_service_item_id=nil,  not_to_be_rated_contents=[], check_for_range_uom = false)
    _contents = rateable.contents if rateable.respond_to?(:contents)
    _contents = rateable.display_lr_contents if _contents.blank? && rateable.respond_to?(:display_lr_contents)
    _contents = _contents.to_a - [not_to_be_rated_contents].flatten
    return [] if _contents.blank?
    _contents = ChargeHelperMethods.contents_for(input_product_category_id, _contents) unless criteria == 'default_prouduct_category'
    _contents = ChargeHelperMethods.contents_for_service_item(input_service_item_id, _contents) unless criteria == 'default_prouduct_category'
    _unit = check_for_range_uom ? range_uom : unit
    _contents = ChargeHelperMethods.contents_for_unit_type(_unit, _contents)
  end

  def units_constraint_met?(rateable, input_product_category_id, criteria='default_prouduct_category', input_service_item_id=nil, not_to_be_rated_contents=[])
    return true unless can_be_split_by_product_category?(rateable, true) || can_be_split_by_service_item?(rateable, true)
    _contents = contents_for_unit_type(rateable, input_product_category_id, criteria, input_service_item_id, not_to_be_rated_contents, true)
    return false if _contents.blank?
    return true unless unit_break_is_defined?
    number_of_packages = rateable_units_ignoring_free_units(rateable, _contents, true)
    lower_unit_limit_or_zero <= number_of_packages && higher_unit_limit_or_a_big_value >= number_of_packages
  end

  def invoice_value_constraint_met?(rateable)
    return true unless range_uom_is_invoice_value? && unit_break_is_defined?
    consignment_value = rateable_units_ignoring_free_units(rateable, nil, true)
    lower_unit_limit_or_zero <= consignment_value.to_f && higher_unit_limit_or_a_big_value >= consignment_value.to_f
  end

  def invoice_value_per_kgs_constraint_met?(rateable)
    return true unless range_uom_is_invoice_value_per_kg? && unit_break_is_defined?
    ret_value = rateable_units_ignoring_free_units(rateable, nil, true)
    lower_unit_limit_or_zero <= ret_value.to_f && higher_unit_limit_or_a_big_value >= ret_value.to_f
  end

  def absolute_constraint_met?(rateable)
    return true unless unit_is_absolute?
    ret_value = rateable_units_ignoring_free_units(rateable, nil, false)
    ret_value > 0
  end

  def can_be_split_by_service_item?(rateable, check_for_range_uom = false)
    rateable.is_a?(SuppServiceOrderBill) &&
      (check_for_range_uom ?
        range_uom_is_valid_service_order_item_uom? :
        unit_is_valid_service_order_item_uom?)
  end

  def is_selectable?(rateable, input_charge_type=FREIGHT_CHARGE, input_product_category_id=nil, criteria='default_prouduct_category', input_service_item_id=nil, not_to_be_rated_contents=[] )
    charge_type == input_charge_type && 
      matches_product?(input_product_category_id, input_service_item_id) &&
      matches_facility_category?(rateable) &&
      matches_rating_category?(rateable) &&
      matches_truck_category?(rateable.truck_category_id) &&
      weight_constraint_met?(rateable) &&
      volume_constraint_met?(rateable) &&
      distance_constraint_met?(rateable_by_heaviest(rateable)) &&
      principal_kgs_contraint_met?(rateable) &&
      attempts_contraint_met?(rateable) &&
      units_constraint_met?(rateable, input_product_category_id,  criteria, input_service_item_id, not_to_be_rated_contents) &&
      invoice_value_constraint_met?(rateable) &&
      invoice_value_per_kgs_constraint_met?(rateable) &&
      absolute_constraint_met?(rateable) &&
      geo_is_selectable(rateable_by_heaviest(rateable)) &&
      pickup_charge_applicable?(rateable) &&
      drop_charge_applicable?(rateable)
  end

  def pickup_charge?
    RatingRule.pickup_charge_types.include?(charge_type)
  end

  def drop_charge?
    RatingRule.drop_charge_types.include?(charge_type)
  end

  def pickup_distance_applicable?(obj)
    pickup_charge? && obj.is_a?(Lr)
  end

  def drop_distance_applicable?(obj)
    drop_charge? && obj.is_a?(Lr)
  end

  def pickup_charge_applicable?(obj)
    return true unless pickup_charge? && obj.is_a?(Lr)
    obj&.is_pickup_from_door?
  end

  def drop_charge_applicable?(obj)
    return true unless drop_charge? && obj.is_a?(Lr)
    obj&.is_drop_to_door?
  end

  def origin_data_for_lane_matching(obj)
    drop_distance_applicable?(obj) ? obj.origin_data_for_lane_matching_for_delivery : obj.origin_data_for_lane_matching
  end

  def destination_data_for_lane_matching(obj)
    pickup_distance_applicable?(obj) ? obj.destination_data_for_lane_matching_for_pickup : obj.destination_data_for_lane_matching
  end

  def arc(obj)
    case
    when pickup_distance_applicable?(obj) && obj.respond_to?(:pickup_arc) then obj.pickup_arc
    when drop_distance_applicable?(obj) && obj.respond_to?(:delivery_arc) then obj.delivery_arc
    else obj.arc
    end
  end

  def geo_is_selectable(rateable)
    return geo_matched_externally?(rateable) if is_lane_match_external?
    if rateable.is_a?(SuppServiceOrderBill)
      [rateable.facility_id, rateable.executed_facility_id, nil].include?(self.facility_id)
    else
      lane_is_selectable?(arc(rateable), origin_data_for_lane_matching(rateable), destination_data_for_lane_matching(rateable))
    end
  end

  def geo_matched_externally?(rateable)
    return false unless is_lane_match_external?
    ret_val = ExtensionManager.call_extension(:rating_external_lane_match, participants_for(rateable), rating_rule: self, rateable: rateable)
    [ret_val].flatten.compact.include?(true)
  end

  def participants_for(rateable)
    rateable.respond_to?(:participants) && rateable.participants || []
  end

  def rate_by_heaviest_load?
    contract.try(:rate_by_heaviest_load?) && !can_be_split_by_product_category?
  end

  def lower_unit_limit_or_zero
    read_attribute(:lower_unit_limit).presence || 0
  end

  def higher_unit_limit_or_a_big_value
    read_attribute(:higher_unit_limit).presence || 9999999999
  end

  def chargable_principal_kgs_with_rounding(rateable)
    weight_method = "chargable_weight_in_kgs"
    _rateable = rateable.requestable_for_billing if rateable.respond_to?(:requestable_for_billing)
    _rateable = rateable.requestable if _rateable.blank? && rateable.respond_to?(:requestable)
    _rateable = rateable if _rateable.blank? || !_rateable.respond_to?(weight_method)
    _contract = _rateable.respond_to?(:contract) && _rateable.contract || contract
    weight = _rateable.send(weight_method, _contract.try(:weight_per_cft)).to_f

    case _contract.try(:rounding_logic)
    when Contract::ROUND_DOWN then weight.floor
    when Contract::ROUND_UP   then weight.ceil
    when Contract::ROUND_OFF  then weight.round(0)
    else weight
    end
  end

  def chargable_weight_with_rounding(rateable, weight_method=nil, skip_rounding=false, use_range_uom = false)
    _unit = use_range_uom ? range_uom : unit
    weight_method = ("chargable_weight_in_" + _unit.downcase).to_sym if weight_method.blank?
    weight = rateable.send(weight_method, contract.try(:weight_per_cft)).to_f

    return weight if skip_rounding

    case contract.try(:rounding_logic)
    when Contract::ROUND_DOWN then weight.floor
    when Contract::ROUND_UP   then weight.ceil
    when Contract::ROUND_OFF  then weight.round(0)
    else weight
    end
  end

  def volume_with_rounding(rateable, volume_method=nil, skip_rounding=false, use_range_uom = false)
    if volume_method.blank?
      volume_method = case
                      when use_range_uom && range_uom_is_a_volume_measure? then ("volume_in_" + self.range_uom.downcase).to_sym
                      when unit_is_a_volume_measure? then ("volume_in_" + self.unit.downcase).to_sym 
                      when unit_is_percftkm? then :volume_in_cft
                      else :volume_in_cft
                      end
    end

    volume = rateable.send(volume_method).to_f

    return volume if skip_rounding

    case contract.try(:rounding_logic)
    when Contract::ROUND_DOWN then volume.floor
    when Contract::ROUND_UP   then volume.ceil
    when Contract::ROUND_OFF  then volume.round(0)
    else volume
    end
  end

  def fetch_pickup_attempts(rateable)
    _rateable = rateable.requestable_for_billing if rateable.respond_to?(:requestable_for_billing)
    _rateable = rateable.requestable if _rateable.blank? && rateable.respond_to?(:requestable)
    _rateable = rateable if _rateable.blank? || !_rateable.respond_to?(:pickup_attempt_count)
    _rateable.pickup_attempt_count.to_i
  end

  def fetch_delivery_attempts(rateable)
    _rateable = rateable.requestable_for_billing if rateable.respond_to?(:requestable_for_billing)
    _rateable = rateable.requestable if _rateable.blank? && rateable.respond_to?(:requestable)
    _rateable = rateable if _rateable.blank? || !_rateable.respond_to?(:delivery_attempt_count)
    _rateable.delivery_attempt_count.to_i
  end

  def fetch_rateable_units_for_pertonkm(_obj)
    _units    = nil
    _distance = corrected_distance(_obj)
    _units    = _distance.to_f * chargable_weight_with_rounding(_obj, 'chargable_weight_in_tonnes', skip_rounding=true) if _distance.present?
    _units
  end

  def fetch_rateable_units_for_percftkm(_obj)
    _units    = nil
    _distance = corrected_distance(_obj)
    _units    = _distance.to_f * volume_with_rounding(_obj, 'volume_in_cft', skip_rounding=true) if _distance.present?
    _units.to_f
  end

  def fetch_additional_kms(_obj)
    _distance = corrected_distance(_obj)
    return 0 if _distance.to_f.zero? || _distance.to_f < higher_unit_limit.to_f
    (_distance.to_f - higher_unit_limit.to_f).to_i
  end

  def fetch_additional_hours(_obj)
    _hours = corrected_hours(_obj)
    return 0 if _hours.to_f.zero? || _hours.to_f < contract.try(:free_hours_per_day).to_f
    (_hours.to_f - contract.try(:free_hours_per_day).to_f).ceil
  end

  def rateable_by_heaviest(rateable)
    heaviest_load = rateable.heaviest_load if rate_by_heaviest_load? && rateable.respond_to?(:heaviest_load)
    heaviest_load.presence || rateable
  end

  def rateable_units_ignoring_free_units(rateable, _contents=nil, use_range_uom=false)
    custom_rateable_units(rateable, _contents, use_range_uom).presence ||
      (use_range_uom ?
        actual_rateable_units_in_range_uom(rateable, _contents) :
        actual_rateable_units(rateable, _contents))
  end

  def rateable_units(rateable, _contents=nil)
    _rateable_units = rateable_units_ignoring_free_units(rateable, _contents)
    
    _rateable_units = _rateable_units.to_f - free_units.to_f if RatingRule.allow_free_units?(unit) && free_units.present?
    _rateable_units = 0.0 if _rateable_units.to_f < 0
    
    _rateable_units
  end

  def actual_rateable_units(rateable, _contents=nil)
    case 
    when rateable.is_a?(SuppServiceOrderBill)
      if unit_is_absolute?
        1
      elsif unit_is_percentage?
        base_value_for_percentage(rateable)
      elsif unit_is_per_lr?
        rateable.lr_count
      elsif unit_is_a_weight_measure?
        chargable_weight_with_rounding(rateable)
      elsif unit_is_a_volume_measure?
        volume_with_rounding(rateable)
      elsif unit_is_valid_service_order_item_uom?
        _contents = rateable.contents if _contents.nil?
        ChargeHelperMethods.number_of_packages_in(_contents)
      else
        0
      end
    else
      if unit_is_absolute?
        1
      elsif charge_type_detention_charge?
        rateable.respond_to?(:detention_days) ? rateable.detention_days : 0
      elsif unit_is_percentage?
        base_value_for_percentage(rateable)
      elsif unit_is_per_lr?
        rateable.lr_count
      elsif unit_is_additional_stops?
        rateable.additional_stops
      elsif unit_is_additional_kms?
        fetch_additional_kms(rateable).to_f
      elsif unit_is_pertonkm?
        fetch_rateable_units_for_pertonkm(rateable).to_f
      elsif unit_is_percftkm?
        fetch_rateable_units_for_percftkm(rateable).to_f
      elsif unit_is_a_distance_measure?
        corrected_distance(rateable_by_heaviest(rateable)).to_f.round
      elsif unit_is_a_weight_measure?
        chargable_weight_with_rounding(rateable)
      elsif unit_is_a_volume_measure?
        volume_with_rounding(rateable)
      elsif unit_is_additional_hours?
        fetch_additional_hours(rateable).to_f
      elsif unit_is_principal_kgs?
        chargable_principal_kgs_with_rounding(rateable)
      elsif unit_is_pickup_attempts?
        fetch_pickup_attempts(rateable)
      elsif unit_is_delivery_attempts?
        fetch_delivery_attempts(rateable)
      elsif unit_is_item_uom?
        _contents = rateable.contents if _contents.nil?
        ChargeHelperMethods.number_of_packages_in(_contents)
      else
        0
      end
    end
  end

  def actual_rateable_units_in_range_uom(rateable, _contents=nil)
    case
    when rateable.is_a?(SuppServiceOrderBill)
      if range_uom_is_a_weight_measure?
        chargable_weight_with_rounding(rateable, nil, false, true)
      elsif range_uom_is_a_volume_measure?
        volume_with_rounding(rateable, nil, false, true)
      elsif range_uom_is_valid_service_order_item_uom?
        _contents = rateable.contents if _contents.nil?
        ChargeHelperMethods.number_of_packages_in(_contents)
      else
        0
      end
    else
      if range_uom_is_a_distance_measure?
        corrected_distance(rateable_by_heaviest(rateable)).to_f.round
      elsif range_uom_is_a_weight_measure?
        chargable_weight_with_rounding(rateable, nil, false, true)
      elsif range_uom_is_a_volume_measure?
        volume_with_rounding(rateable, nil, false, true)
      elsif range_uom_is_principal_kgs?
        chargable_principal_kgs_with_rounding(rateable)
      elsif range_uom_is_pickup_attempts?
        fetch_pickup_attempts(rateable)
      elsif range_uom_is_delivery_attempts?
        fetch_delivery_attempts(rateable)
      elsif range_uom_is_item_uom?
        _contents = rateable.contents if _contents.nil?
        ChargeHelperMethods.number_of_packages_in(_contents)
      elsif range_uom_is_invoice_value?
        rateable.consignment_value if rateable.respond_to?(:consignment_value)
      elsif range_uom_is_invoice_value_per_kg?
        if rateable.respond_to?(:consignment_value) && rateable.respond_to?(:chargable_weight_in_kgs)
          chargeable_weight = chargable_weight_with_rounding(rateable, "chargable_weight_in_kgs").to_f
          chargeable_weight <= 0.0 ? 0 : (rateable.consignment_value.to_f / chargeable_weight)
        end
      else
        0
      end
    end
  end

  def custom_rateable_units(rateable, _contents, use_range_uom=false)
    return unless is_rateable_units_external?
    retVal = ExtensionManager.call_extension(:rating_rule_custom_rateable_units, participants_for(rateable), rating_rule: self, rateable: rateable, contents: _contents, use_range_uom: use_range_uom, unit: unit).try(:last) if ExtensionManager.extensions_implemented?(:rating_rule_custom_rateable_units, participants_for(rateable))
    if retVal.present? && !use_range_uom && unit_is_absolute?
      retVal = TranstechHelper.int_value(retVal).to_i > 0 ? 1 : 0
    end
    retVal
  end

  def penalty?
    ChargeHelperMethods.is_penalty?(charge_type)
  end

  def charge_per_unit
    unit_is_percentage? ? transportation_charges_per_unit.to_f / 100.0 : unit_charge
  end

  def can_rate?(_units)
    return false if _units.to_f < 0
    _units > 0 || !charge_type_freight? || unit_is_percentage? || (defined_by_truck? && unit_is_a_distance_measure?) # backward compatibility
  end

  def rate(rateable, input_product_category_id=nil, criteria='default_prouduct_category', input_service_item_id=nil, not_to_be_rated=[] )
    _contents = can_be_split_by_product_category?(rateable) || can_be_split_by_service_item?(rateable) ? contents_for_unit_type(rateable, input_product_category_id, criteria, input_service_item_id, not_to_be_rated) : rateable.contents
    _units = rateable_units(rateable, _contents)
    raise ShipxException.new("Could not rate #{rateable.class.name} #{rateable.id} - rating rule #{id}",self) unless can_rate?(_units)
    _amount = [(_units * charge_per_unit) + fixed_charges.to_f, min_charges.to_f].max.round(2)
    _amount = [_amount, max_charges.to_f].min.round(2) if max_charges.to_f > 0.0
    _amount = -1 * _amount if penalty?
    [_amount, _contents, _units]
  end

  def min_charges?(c)
    min_charges.to_f > 0.0 && min_charges.to_f.round(2) == c.to_f.round(2)
  end

  def max_charges?(c)
    max_charges.to_f > 0.0 && max_charges.to_f.round(2) == c.to_f.round(2)
  end

  def is_for_partial_load?
    !is_for_full_load
  end

  def is_for_additional_charge?
    !charge_type_freight?
  end

  def defined_by_consignment?
    contract.try(:defined_by_consignment?)
  end

  def defined_by_truck?
    contract.try(:defined_by_truck?)
  end

  def defined_by_attached_vehicle?
    contract.try(:defined_by_attached_vehicle?)
  end

  def defined_by_supplementary_service?
    contract&.defined_by_supplementary_service?
  end

  def truck_category_mandatory?
    !defined_by_consignment? && charge_type_freight?
  end

  def should_be_a_valid_range
    if (lower_unit_limit.to_i > 0 || higher_unit_limit.to_i > 0) && !RatingRule.allow_range?(charge_type, contract.try(:defined_by), range_uom, shipx_customer)
      errors.add(:base, 'Cannot specify range for this Charge Type - Unit combination')
    elsif lower_unit_limit.present? && higher_unit_limit.present? && (higher_unit_limit - lower_unit_limit) < 0.0
      errors.add(:base, 'Not a valid range, From Unit Range must be smaller than To Unit Range')
    end
  end

  def validate_max_and_min_charges
    if min_charges.to_f > 0.0 && max_charges.to_f > 0.0 && min_charges.to_f > max_charges.to_f
      errors.add(:base, 'Maximum charge should be greater than Minimum charge.')
    end
  end

  def self.find_rating_rules_for_service_bills(charge_type, contract_ids, rateable_obj=nil, facility_category_ids=[nil], facility_ids = [], service_item_ids=[nil])
    selected_rules = where(charge_type: charge_type, contract_id: contract_ids, facility_category_id: (facility_category_ids + [nil]).uniq, facility_id: [facility_ids, nil].flatten.uniq, service_item_id:  (service_item_ids + [nil]).uniq )
    
    rating_category = rateable_obj.rating_category if rateable_obj.respond_to?(:rating_category)
    selected_rules = selected_rules.where(rating_category: [rating_category.presence, nil, ""].uniq)

    transaction_date = rateable_obj.respond_to?(:transaction_date) && rateable_obj.transaction_date
    selected_rules = selected_rules.valid_for_date(transaction_date.to_date) if transaction_date.present?
    selected_rules = selected_rules.select { |r| r.service_item_id.present? } +
                            selected_rules.select { |r| r.service_item_id.blank? }
    selected_rules = selected_rules.select { |r| r.facility_category_id.present? } +
                            selected_rules.select { |r| r.facility_category_id.blank? }
    selected_rules = selected_rules.select { |r| r.rating_category.present? } +
                        selected_rules.select { |r| r.rating_category.blank? }
    if rateable_obj.is_a?(SuppServiceOrderBill)
      selected_rules = selected_rules.select { |r| r.facility_id.present? && r.facility_id == rateable_obj.executed_facility_id } +
                          selected_rules.select { |r| r.facility_id.present? && r.facility_id != rateable_obj.executed_facility_id} +
                          selected_rules.select { |r| r.facility_id.blank? }
    else
      selected_rules = selected_rules.select { |r| r.facility_id.present? } +
                            selected_rules.select { |r| r.facility_id.blank? }
    end
    selected_rules 
  end



  def self.find_rating_rules(charge_type, contract_ids, lane_service_ids, rateable_obj=nil, facility_category_ids=[nil], product_category_ids=[nil], truck_category_id=[nil])
    selected_rules = where(:charge_type => charge_type, :contract_id => contract_ids, :lane_service_id => lane_service_ids).preload(:contract, :serviced_truck_category, :lane_service,  lane: [{origin_coordinate: :coordinatable}, {destination_coordinate: :coordinatable}, :lane_addnl_attrs])
    selected_rules = selected_rules.where(facility_category_id: (facility_category_ids + [nil]).uniq, product_category_id: (product_category_ids + [nil]).uniq)

    rating_category = rateable_obj.rating_category if rateable_obj.respond_to?(:rating_category)
    selected_rules = selected_rules.where(rating_category: [rating_category.presence, nil, ""].uniq)

    transaction_date = rateable_obj.respond_to?(:transaction_date) && rateable_obj.transaction_date
    selected_rules = selected_rules.valid_for_date(transaction_date.to_date) if transaction_date.present?

    selected_rules = selected_rules.select{ |r| r.matches_truck_category?(truck_category_id) }

    selected_rules = selected_rules.sort_by { |r| r.lane.try(:lane_priority).to_s }

    selected_rules = selected_rules.select { |r| r.product_category_id.present? } + 
                    selected_rules.select { |r| r.product_category_id.blank? }

    selected_rules = selected_rules.select { |r| r.facility_category_id.present? } +
                    selected_rules.select { |r| r.facility_category_id.blank? }

    selected_rules = selected_rules.select{ |r| r.rating_category.present? } + 
                       selected_rules.select { |r| r.rating_category.blank? }

    rules = selected_rules.select { |r| r.serviced_truck_category_id.present? } +
                    selected_rules.select { |r| r.serviced_truck_category_id.blank? }

    rules = rules.select { |a| a.lane_id_matches?(rateable_obj) } + 
              rules.select { |a| !a.lane_id_matches?(rateable_obj) } if rateable_obj 
    rules
  end


  def charge_type_detention_charge?
    charge_type == DETENTION_CHARGE
  end

  def charge_type_freight?
    charge_type == FREIGHT_CHARGE
  end

  def charge_type_shipment_minimum?
    charge_type == SHIPMENT_MINIMUM_CHARGE
  end

  def base_value_for_percentage(rateable)
    base_field_method = nil

    if unit_is_percentage_of_freight_revenue?
      base_field_method  = :revenue_freight_charge
    elsif unit_is_percentage_of_total_revenue?
      base_field_method  = :revenue_total_charge
    elsif unit_is_percentage_of_freight?
      base_field_method = :freight_charge
    elsif unit_is_percentage_of_total? && rateable.is_a?(SuppServiceOrderBill)
      # Keeping this only applicable for service order bills right now.
      base_field_method = :total_charge_minus_tax_for_rating
    elsif unit_is_percentage_of_value?
      base_field_method = :consignment_value
    elsif unit_is_percentage? # backward compatible
      if RatingRule.percentage_by_value_charge_types.include?(charge_type)
        base_field_method = :consignment_value
      elsif RatingRule.percentage_by_freight_charge_types.include?(charge_type)
        base_field_method = :freight_charge
      end
    end
    (rateable.send(base_field_method) if base_field_method.present? && rateable.respond_to?(base_field_method)).to_f.round(2)
  end

  def only_minimum?
    charge_type_shipment_minimum?
  end

  def lane_id_matches?(rateable_obj)
    rateable_obj.respond_to?(:lane_id_for_rating) && 
            rateable_obj.lane_id_for_rating == self.lane.id
  end

  def can_be_split_by_product_category?(rateable=nil, check_for_range_uom = false)
    if check_for_range_uom
      range_uom_is_item_uom? && !range_uom_is_a_weight_measure? &&
        !range_uom_is_a_distance_measure? && !range_uom_is_a_volume_measure? &&
        (rateable.blank? || !rateable.is_a?(SuppServiceOrderBill))
    else
      unit_is_item_uom? && !unit_is_a_weight_measure? &&
        !unit_is_a_distance_measure? && !unit_is_a_volume_measure? &&
        (rateable.blank? || !rateable.is_a?(SuppServiceOrderBill))
    end
  end

  def new_rating_rule_for_revision(attrs)
    new_rr = self.contract.rating_rules.new(self.attributes)
    new_rr.forward_transportation_charges_per_unit = attrs[:forward_transportation_charges_per_unit].to_f
    new_rr.min_charges = attrs[:min_charges].to_f
    new_rr.fixed_charges = attrs[:fixed_charges].to_f
    new_rr.higher_unit_limit = attrs[:higher_unit_limit].to_f if attrs[:higher_unit_limit].present?
    new_rr.start_date = attrs[:start_date].to_date
    new_rr.fixed_charges_per_unit = attrs[:fixed_charges_per_unit].to_f
    new_rr
  end


  def revise_and_create_rating_rule(attrs)
    if !self.revised && contract.present?
      RatingRule.transaction do
        new_rr = new_rating_rule_for_revision(attrs)
        new_rr.end_date = self.contract.end_date
        self.update_attributes!(:end_date => (attrs[:start_date].to_date - 1), :revised => true)
        new_rr.revised = false
	Rails.logger.info("Pakistan--------------------> new_rr before: #{new_rr}")
	new_rr.save!
	Rails.logger.info("Pakistan--------------------> new_rr after : #{new_rr}")
      end
    else
      raise 'Rule already revised in the past'
    end
  end

  def rerevise_and_create_rating_rule(attrs)
    if self.revised && contract.present?
      RatingRule.transaction do
        new_rr = new_rating_rule_for_revision(attrs)
        new_rr.end_date = self.end_date
        self.update_attributes!(:end_date => (attrs[:start_date].to_date - 1), :revised => true)
        new_rr.revised = true
        new_rr.save!
      end
    else
      raise 'Rule not revised. Cannot re-revise'
    end
  end

  def rate_revision_attributes
    attr = Hash.new
    attr = {:id => attributes["id"], :is_for_full_load => attributes["is_for_full_load"], :charge_type => attributes["charge_type"],
            :min_charges => attributes["min_charges"], :forward_transportation_charges_per_unit => attributes["forward_transportation_charges_per_unit"],
            :start_date => attributes["start_date"], :fixed_charges => attributes["fixed_charges"]}
    rr = RatingRule.find(attributes["id"])
    rr.revise_and_create_rating_rule(attr) unless attr.empty?
  end


  def distance_plus_percentage(_distance, _percent)
    _distance += ((_distance*_percent)/100.0)
  end

  def distance(obj)
    return nil unless obj.present?
    case
    when pickup_distance_applicable?(obj) && obj.respond_to?(:distance_for_pickup) then obj.distance_for_pickup
    when drop_distance_applicable?(obj) && obj.respond_to?(:distance_for_drop) then obj.distance_for_drop
    else obj.distance
    end
  end

  def distance_ran(obj)
    return nil unless obj.present? && obj.respond_to?(:distance_ran)
    case
    when pickup_distance_applicable?(obj) && obj.respond_to?(:distance_ran_for_pickup) then obj.distance_ran_for_pickup
    when drop_distance_applicable?(obj) && obj.respond_to?(:distance_ran_for_drop) then obj.distance_ran_for_drop
    else obj.distance_ran
    end
  end

  def facility_pair_distance(obj)
    return nil unless obj.present? && obj.respond_to?(:facility_pair_distance)
    case
    when pickup_distance_applicable?(obj) && obj.respond_to?(:facility_pair_distance_for_pickup) then obj.facility_pair_distance_for_pickup
    when drop_distance_applicable?(obj) && obj.respond_to?(:facility_pair_distance_for_drop) then obj.facility_pair_distance_for_drop
    else obj.facility_pair_distance
    end
  end

  def geoarc_distance(obj)
    return nil unless obj.present? && obj.respond_to?(:geoarc_distance)
    case
    when pickup_distance_applicable?(obj) && obj.respond_to?(:geoarc_distance_for_pickup) then obj.geoarc_distance_for_pickup
    when drop_distance_applicable?(obj) && obj.respond_to?(:geoarc_distance_for_drop) then obj.geoarc_distance_for_drop
    else obj.geoarc_distance
    end
  end

  def google_api_distance(obj)
    return nil unless obj.present? && obj.respond_to?(:google_api_distance)
    case
    when pickup_distance_applicable?(obj) && obj.respond_to?(:google_api_distance_for_pickup) then obj.google_api_distance_for_pickup
    when drop_distance_applicable?(obj) && obj.respond_to?(:google_api_distance_for_drop) then obj.google_api_distance_for_drop
    else obj.google_api_distance
    end
  end

  def corrected_distance(obj)
    return distance(obj) if contract.try(:contract_distances_hash).blank?
    _dist = nil
    contract.contract_distances_hash.each do |k,v|
      case k
        when ContractDistance::CONTRACT_ACTUAL_DISTANCE        then _dist = distance_ran(obj)
        when ContractDistance::CONTRACT_FACILITY_PAIR_DISTANCE then _dist = facility_pair_distance(obj)
        when ContractDistance::CONTRACT_LATLNG_DISTANCE        then _dist = geoarc_distance(obj)
        when ContractDistance::CONTRACT_GOOGLE_DISTANCE        then _dist = google_api_distance(obj)
      end
      _dist = distance_plus_percentage(_dist.to_f, v.to_f) if _dist.present? 
      return _dist if _dist.present?
    end
    _dist
  end

  def corrected_hours(obj)
    return 0.0 unless obj.is_a?(TransportOrder)
    return obj.extra_hours if obj.extra_hours.to_f > 0
    if contract.try(:free_hours_per_day).to_f > 0
      obj.transport_order_extension.try(:total_hours_ran).to_f
    elsif contract.try(:calendar).present?
      obj.transport_order_extension.try(:over_time_in_hours).to_f
    else
      0.0
    end        
  end

  def set_notes(_obj)
    return nil unless unit_is_additional_kms?
    "Free: #{higher_unit_limit.to_f} Kms, Used: #{corrected_distance(_obj).to_f.round(2)} kms"
  end

  def shipx_customer
    contract.try(:shipx_customer)
  end

  def shipx_customer_id
    contract.try(:shipx_customer_id)
  end

  def unit_charge
    forward_transportation_charges_per_unit + fixed_charges_per_unit
  end

# TODO: delete

#  def charge_type_additional_stops?
#    charge_type == ADDITIONAL_STOP_CHARGE
#  end
#
#  def charge_type_additional_kms?
#    charge_type == ADDITIONAL_KMS_CHARGE
#  end
#
#  def charge_type_additional_hours?
#    charge_type == ADDITIONAL_HOURS_CHARGE
#  end
#
#  def self.valid_rating_units(charge_type, defined_by)
#    rr = RatingRule.new(charge_type: charge_type)
#    Array.new.tap do |arr|
#      if rr.charge_type_freight?
#        if defined_by.eql?(Contract::DEFINED_BY_CONSIGNMENT)
#          arr.push(*RatingRule::PARTIAL_LOAD_UNITS)
#        elsif defined_by.eql?(Contract::DEFINED_BY_TRUCK)
#          arr.push(*RatingRule::FULL_LOAD_UNITS)
#        elsif defined_by.eql?(Contract::DEFINED_BY_ATTACHED_VEHICLE)
#          arr.push(*RatingRule::ATTACHED_VEHICLE_UNITS)
#        end
#      elsif rr.charge_type_detention_charge?
#        arr.push(RatingRule::ABSOLUTE, RatingRule::PERCENTAGE)
#      elsif rr.charge_type_additional_stops?
#        arr.push(ADDITIONAL_STOPS)
#      elsif rr.charge_type_additional_kms?
#        arr.push(ADDITIONAL_KMS)
#      elsif rr.charge_type_additional_hours?
#        arr.push(HOURS)
#      else
#        if defined_by.eql?(Contract::DEFINED_BY_CONSIGNMENT)
#          arr.push(*RatingRule::PARTIAL_LOAD_ADDNL_UNITS)
#        elsif defined_by.eql?(Contract::DEFINED_BY_TRUCK)
#          arr.push(*RatingRule::FULL_LOAD_ADDNL_UNITS)
#        elsif defined_by.eql?(Contract::DEFINED_BY_ATTACHED_VEHICLE)
#          charge = TransportOrder::ATTACHED_VEHICLE_ADDITIONAL_CHARGES.find { |c| c[:description] == charge_type }
#          arr.push(charge[:unit_measure].presence || RatingRule::ABSOLUTE)
#        end
#      end
#    end
#  end
#
#  def self.default_rating_unit(charge_type, defined_by)
#    rr = RatingRule.new(charge_type: charge_type)
#
#    if rr.charge_type_freight?
#      if defined_by.eql?(Contract::DEFINED_BY_CONSIGNMENT)
#        Quote::KGS
#      elsif defined_by.eql?(Contract::DEFINED_BY_TRUCK)
#        RatingRule::FULL_LOAD_ADDNL_UNITS.first
#      end
#    elsif rr.charge_type_detention_charge?
#      RatingRule::ABSOLUTE
#    elsif rr.charge_type_additional_stops?
#      ADDITIONAL_STOPS
#    elsif rr.charge_type_additional_kms?
#      ADDITIONAL_KMS
#    elsif rr.charge_type_additional_hours?
#      HOURS
#    else
#      if defined_by.eql?(Contract::DEFINED_BY_CONSIGNMENT)
#        Quote::KGS
#      elsif defined_by.eql?(Contract::DEFINED_BY_TRUCK)
#        RatingRule::FULL_LOAD_ADDNL_UNITS.first
#      elsif defined_by.eql?(Contract::DEFINED_BY_ATTACHED_VEHICLE)
#        charge = TransportOrder::ATTACHED_VEHICLE_ADDITIONAL_CHARGES.find { |c| c[:description] == charge_type }
#        charge[:unit_measure].presence || RatingRule::ABSOLUTE
#      end
#    end
#  end
#  def charge_type_hash
#    return @charge_type_hash if @charge_type_hash.present?
#    @charge_type_hash = AdditionalCharges::ALL_CHARGE_COMPONENTS.select { |x| x[:description] == charge_type }.try(:first) if charge_type.present?
#  end
#
#  def is_in_unit_range?(lr)
#    if unit_break_is_defined?
#      if unit_is_rateable_item_uom?(lr.line_item_unit_type)
#        number_of_packages = lr.number_of_packages
#        return lower_unit_limit_or_zero <= number_of_packages && higher_unit_limit_or_a_big_value >= number_of_packages
#      elsif unit_is_a_weight_measure?
#        weight_in_kgs = chargable_weight_with_rounding(lr, 'chargable_weight_in_kgs')
#        return lower_unit_limit_in_kgs <= weight_in_kgs && higher_unit_limit_in_kgs >= weight_in_kgs
#      end
#    end
#    false
#  end
#
#  def can_consider_enroute_locations?
#    @can_consider_enroute_locations ||= lane && lane.should_consider_enroute_locations
#  end
#
#  alias should_consider_enroute_locations can_consider_enroute_locations?
#
#  def units_for_rateable(quote, input_units=nil)
#    if unit_is_percentage?
#      base_value_for_percentage(quote)
#    elsif unit_is_per_lr?
#      quote.lr_count
#    elsif unit_is_additional_stops?
#      quote.additional_stops
#    elsif unit_is_additional_kms?
#      fetch_additional_kms(quote).to_f
#    elsif unit_is_additional_hours?
#      fetch_additional_hours(quote).to_f
#    elsif unit_is_pertonkm?
#      fetch_rateable_units_for_pertonkm(quote).to_f
#    elsif rule_is_defined_by_consignment_or_rateable_is_partial_load?(quote)
#      units_for_partial_rateable(quote, input_units)
#    elsif unit_is_a_weight_measure?
#      chargable_weight_with_rounding(quote)
#    else
#      corrected_distance(quote).to_f.round
#    end
#  end
#
#  # Refactor, confusing as hell
#  def units_for_partial_rateable(quote, input_units=nil)
#    if unit_is_a_weight_measure?
#      chargable_weight_with_rounding(quote)
#    elsif input_units.present?
#      # input_units makes sense for product_category_id == nil rules
#      # ie, to make them default rule
#      return input_units
#    elsif unit_is_rateable_item_uom?(quote.line_item_unit_type)
#      quote.number_of_packages_for(product_category_id)
#    end
#  end
#
#  def rate_old(quote, input_units=nil)
#    rateable = ShipX::Proxy.new(quote,
#      [:origin, :destination, :arc, :origin_data_for_lane_matching, :destination_data_for_lane_matching],
#      [:charges, :rateable_units, :distance]
#    )
#
#    rateable.distance = corrected_distance(quote).to_f.round 
#    if unit_is_absolute?
#      rateable.rateable_units = 1
#    elsif unit_is_percentage? || unit_is_per_lr? || unit_is_additional_stops? || unit_is_pertonkm? || unit_is_additional_kms? || unit_is_additional_hours?
#      rateable.rateable_units = units_for_rateable(quote)
#    elsif rule_is_defined_by_consignment_or_rateable_is_partial_load?(quote)
#      rateable.rateable_units = units_for_partial_rateable(quote, input_units)
#    elsif unit_is_a_weight_measure? # ftl with weight measure
#      rateable.rateable_units = chargable_weight_with_rounding(quote)
#    else
#      rateable.rateable_units = 1
#    end
#
#    ruleset = instance_eval(self.rating_rule_logic)
#    if ruleset.assert(rateable, self)
#      return rateable.charges
#    else
#      raise ShipxException.new("Could not rate quote #{quote.id} - rating rule #{id}",self)
#    end
#  end
#
#  def rule_is_defined_by_consignment_or_rateable_is_partial_load?(quote)
#    @status ||= (quote.is_partial_load? || is_for_additional_charge? || defined_by_consignment?)
#  end
#
#  def unit_charge(is_partial_load=false)
#    if is_defined_by_consignment?
#      transportation_charges_per_unit.to_f + fixed_charges_per_unit.to_f
#    else
#      transportation_charges_per_unit.to_f
#    end
#  end
#
#  def is_defined_by_consignment?
#    @is_defined_by_consignment ||= (is_for_partial_load? || is_for_additional_charge? || defined_by_consignment?)
#  end
#
#  def is_for_full_load_base_charge?
#    @is_for_full_load_base_charge ||= (!is_defined_by_consignment?)
#  end
#
  def new_rating_rule_logic
    if is_for_additional_charge?
      if unit_is_percentage?
        self.rating_rule_logic = "ShipX::Rules::OrderedRuleSet.new do
          rule 'Additional Charge: Percentage' do
            condition do |rateable, rating_rule|
              true #rateable.rateable_units > 0
            end
            action do |rateable, rating_rule|
              rateable.charges = rateable.rateable_units * (rating_rule.fixed_charges_per_unit +
                                 rating_rule.transportation_charges_per_unit) / 100.0
              rateable.charges += rating_rule.fixed_charges
              rateable.charges = [rateable.charges, rating_rule.min_charges].max.round(2)
            end
          end
        end"
      else
        self.rating_rule_logic = "ShipX::Rules::OrderedRuleSet.new do
          rule 'Additional Charge' do
            condition do |rateable, rating_rule|
              true #rateable.rateable_units > 0
            end
            action do |rateable, rating_rule|
              rateable.charges = rateable.rateable_units * (rating_rule.fixed_charges_per_unit +
                                 rating_rule.transportation_charges_per_unit)
              rateable.charges += rating_rule.fixed_charges
              rateable.charges = [rateable.charges, rating_rule.min_charges].max.round(2)
            end
          end
        end"
      end
    elsif defined_by_consignment?
      if unit_is_percentage?
        self.rating_rule_logic = "ShipX::Rules::OrderedRuleSet.new do
          rule 'LTL: percentage of value' do
            condition do |rateable, rating_rule|
              rateable.rateable_units >= 0
            end
            action do |rateable, rating_rule|
              rateable.charges = rateable.rateable_units * (rating_rule.fixed_charges_per_unit +
                                 rating_rule.transportation_charges_per_unit) / 100.0
              rateable.charges += rating_rule.fixed_charges
              rateable.charges = [rateable.charges, rating_rule.min_charges].max.round(2)
            end
          end
        end"
      else
        self.rating_rule_logic = "ShipX::Rules::OrderedRuleSet.new do
          rule 'Partial || Defined by consignment: inside region, no pro-rating' do
            condition do |rateable, rating_rule|
              rating_rule.lane.is_inside_region?(rateable.arc, rateable.origin_data_for_lane_matching, rateable.destination_data_for_lane_matching) &&
              rateable.rateable_units > 0
            end
            action do |rateable, rating_rule|
              rateable.charges = rateable.rateable_units * (rating_rule.fixed_charges_per_unit +
                                 rating_rule.transportation_charges_per_unit)
              rateable.charges += rating_rule.fixed_charges
              rateable.charges = [rateable.charges, rating_rule.min_charges].max.round(2)
            end
          end\n"
        if false #can_consider_enroute_locations?
          self.rating_rule_logic << "rule 'Partial || Defined by consignment: outside region, pro-rated' do
            condition do |rateable, rating_rule|
              rating_rule.lane.should_consider_enroute_locations == true &&
              rateable.rateable_units > 0 &&
              rating_rule.lane.distance > 0
            end
            action do |rateable, rating_rule|
              rateable.charges = rateable.rateable_units *
                  (rating_rule.fixed_charges_per_unit +
                    rating_rule.transportation_charges_per_unit * rateable.distance.round/rating_rule.lane.distance.round)
              rateable.charges += rating_rule.fixed_charges
              rateable.charges = [rateable.charges, rating_rule.min_charges].max.round(2)
            end
          end\n"
        end
        self.rating_rule_logic << "end"
      end
    else # is for full load?
      if unit_is_percentage? # rateable_units * unit_charge / 100.0
        self.rating_rule_logic = "ShipX::Rules::OrderedRuleSet.new do
          rule 'FTL: percentage of value' do
            condition do |rateable, rating_rule|
              rateable.rateable_units >= 0
            end
            action do |rateable, rating_rule|
              rateable.charges = rateable.rateable_units * (rating_rule.fixed_charges_per_unit +
                                 rating_rule.transportation_charges_per_unit) / 100.0
              rateable.charges += rating_rule.fixed_charges
              rateable.charges = [rateable.charges, rating_rule.min_charges].max.round(2)
            end
          end
        end"
      elsif unit_is_a_distance_measure? # rateable_distance * number_of_trucks * rate
        self.rating_rule_logic = "ShipX::Rules::OrderedRuleSet.new do
          rule 'FTL: per km rate' do
            condition do |rateable, rating_rule|
              rateable.rateable_units > 0
            end
            action do |rateable, rating_rule|
              rateable.charges = rateable.rateable_units * rating_rule.transportation_charges_per_unit * rateable.distance.round
              rateable.charges += rating_rule.fixed_charges
              rateable.charges = [rateable.charges, rating_rule.min_charges].max.round(2)
            end
          end
        end"
      elsif unit_is_absolute?
        # if inside region: number_of_trucks * absolute_rate
        self.rating_rule_logic = "ShipX::Rules::OrderedRuleSet.new do
          rule 'FTL: Absolute inside region, no pro-rating' do
            condition do |rateable, rating_rule|
              rating_rule.lane.is_inside_region?(rateable.arc, rateable.origin_data_for_lane_matching, rateable.destination_data_for_lane_matching) &&
              rateable.rateable_units > 0
            end
            action do |rateable, rating_rule|
              rateable.charges = rateable.rateable_units * rating_rule.transportation_charges_per_unit
              rateable.charges += rating_rule.fixed_charges
              rateable.charges = [rateable.charges, rating_rule.min_charges].max.round(2)
            end
          end\n"
        if false #can_consider_enroute_locations?
          # if outside region: number_of_trucks * absolute_rate *
          # (rateable_distance/lane.distance)
          self.rating_rule_logic << "rule 'FTL: outside region, pro-rated' do
            condition do |rateable, rating_rule|
              rating_rule.lane.should_consider_enroute_locations == true &&
              rateable.rateable_units > 0 &&
              rating_rule.lane.distance > 0
            end
            action do |rateable, rating_rule|
              rateable.charges = rateable.rateable_units *
                    rating_rule.transportation_charges_per_unit * (rateable.distance.round/rating_rule.lane.distance.round)
              rateable.charges += rating_rule.fixed_charges
              rateable.charges = [rateable.charges, rating_rule.min_charges].max.round(2)
            end
          end\n"
        end
        self.rating_rule_logic << "end"
      elsif unit_is_a_weight_measure? || unit_is_a_volume_measure?
        self.rating_rule_logic = "ShipX::Rules::OrderedRuleSet.new do
          rule 'FTL || By weight range' do
            condition do |rateable, rating_rule|
              rateable.rateable_units > 0
            end
            action do |rateable, rating_rule|
              rateable.charges = rateable.rateable_units * (rating_rule.fixed_charges_per_unit +
                                 rating_rule.transportation_charges_per_unit)
              rateable.charges += rating_rule.fixed_charges
              rateable.charges = [rateable.charges, rating_rule.min_charges].max.round(2)
            end
          end
        end"
      elsif unit_is_pertonkm? || unit_is_percftkm?
        self.rating_rule_logic = "ShipX::Rules::OrderedRuleSet.new do
          rule 'Ftl || By PertonOrCftKm' do
            condition do |rateable, rating_rule|
              rating_rule.lane.is_inside_region?(rateable.arc, rateable.origin_data_for_lane_matching, rateable.destination_data_for_lane_matching) &&
              rateable.rateable_units > 0
            end
            action do |rateable, rating_rule|
              rateable.charges = rateable.rateable_units * (rating_rule.fixed_charges_per_unit +
                                 rating_rule.transportation_charges_per_unit)
              rateable.charges += rating_rule.fixed_charges
              rateable.charges = [rateable.charges, rating_rule.min_charges].max.round(2)
            end
          end
        end\n"
      end
    end
  end
# end delete

  private

  def has_valid_product_and_facility_categories
    if product_category_id.present? && (product_category.blank? || product_category.category != PRODUCT)
      errors.add(:base, "Not a valid product category")
    end

    if facility_category_id.present? && (facility_category.blank? || facility_category.category != FACILITY)
      errors.add(:base, "Not a valid facility category")
    end
  end

  def has_valid_rating_category
    return unless rating_category.present?
    _cat = CategoryCode.code_names_for(RATING_CATEGORY, shipx_customer_id).detect { |c| c.to_s.downcase == rating_category.downcase }
    _cat.present? ? self.rating_category = _cat : errors.add(:base, "Not a valid rating category")
  end

  def validate_attached_vehicle_truck_uniqueness
    exists = RatingRule.where(contract_id: contract_id).where(charge_type: self.charge_type).
                        where(serviced_truck_category_id: self.serviced_truck_category_id).
                        where(start_date: self.start_date).where('end_date >= start_date').
                        where(range_uom: self.range_uom, lower_unit_limit: self.lower_unit_limit).
                        where(higher_unit_limit: self.higher_unit_limit).
                        where('id <> ?', self.id).exists?
    errors.add(:base, 'Charge for this truck type is already defined') if exists
  end

  def freight_charge_disallowed_for_inherited_contract
    errors.add(:base, "Freight charge rules cannot be added to a contract inheriting freight charges") if contract&.inherited_from_contract_id.present?
  end

  def define_rating_rule_logic
    new_rating_rule_logic if changed?
  end

  # def remove_unit_limits_if_required
  #   if charge_type_freight?  && unit_is_percentage?
  #     self.lower_unit_limit = nil
  #     self.higher_unit_limit = nil
  #   end
  # end

  def set_range_uom_if_required
    if unit_break_is_defined?
      self.range_uom = unit if read_attribute(:range_uom).blank?
    else
      self.range_uom = nil
    end
  end

end

# == Schema Information
#
# Table name: rating_rules
#
#  id                                      :integer          not null, primary key
#  lane_service_id                         :integer
#  contract_id                             :integer
#  min_charges                             :decimal(12, 3)
#  fixed_charges_per_unit                  :decimal(12, 3)
#  forward_transportation_charges_per_unit :decimal(12, 3)
#  unit                                    :string(255)
#  rating_rule_logic                       :text
#  created_at                              :datetime
#  updated_at                              :datetime
#  is_for_full_load                        :boolean          default(FALSE)
#  serviced_truck_category_id              :integer
#  lower_unit_limit                        :decimal(12, 3)
#  higher_unit_limit                       :decimal(12, 3)
#  detention_charges                       :decimal(12, 3)
#  number_of_free_detention_days           :integer
#  facility_category_id                    :integer
#  charge_type                             :string(30)
#  response_id                             :integer
#  product_category_id                     :integer
#  start_date                              :date
#  end_date                                :date
#  revised                                 :boolean          default(FALSE)
#  fixed_charges                           :decimal(12, 3)
#  facility_id                             :integer
#  is_review_required                      :boolean
#  minimum_units                           :decimal(12, 3)
#  service_item_id                         :integer
#  rating_category                         :string(255)
#  is_lane_match_external                  :boolean
#  is_rateable_units_external              :boolean
#  free_units                              :decimal(12, 3)
#  max_charges                             :decimal(12, 3)
#  range_uom                               :string(255)
#
# Indexes
#
#  index_rating_rules_on_charge_type      (charge_type)
#  index_rating_rules_on_contract_id      (contract_id)
#  index_rating_rules_on_lane_service_id  (lane_service_id)
#
