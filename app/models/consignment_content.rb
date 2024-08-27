# TODO modify length, width, height column type from string to integer.
class ConsignmentContent < ActiveRecord::Base
  include FloatHelper
  # stampable
  
  CARTONS                     = 'Cartons'
  UNITS                       = 'Units'
  BAGS                        = 'Bags'
  WOODEN_BOX                  = 'Wooden Box'
  GALLONS                     = 'Gallons'
  KGS                         = Request::KGS
  TONNES                      = 'Tonnes'
  WOODEN_CRATES               = 'Wooden Crates'
  MACHINERY                   = 'Machinery'
  PALLETS                     = 'Pallets'
  SHEETS                      = 'Sheets'
  LTRS                        = 'Litres'
  GMS                         = 'Grams'
  # ROAD_UNIT_TYPES           = ['Bags', 'Bundles', CARTONS, WOODEN_CRATES, PALLETS, MACHINERY, SHEETS, 'Others']
  #ROAD_UNIT_TYPES             = [CARTONS, UNITS, BAGS, WOODEN_BOX, KGS, TONNES, LTRS, GMS, PALLETS]
  ROAD_DIMENSIONAL_UOM_TYPES  = ['cms', 'inches', 'meters', 'feet', 'mms', 'dms']
  ROAD_UNIT_TYPES_WITH_DECIMALS = [KGS, TONNES, LTRS]

  belongs_to                  :request, :counter_cache => :consignment_contents_count
  belongs_to                  :product
  attr_accessor               :is_full_load, :unit_weight, :unit_weight_measure ,:skip_unit_validation, :pickup_request_only

  # validates_presence_of     :description, :units, :unit_type, :length, :width, :height
  validates_inclusion_of      :unit_type,:in => proc { |cc| ConsignmentContent.road_unit_types(cc.current_user.try(:shipx_customer) ) },
                              :if => Proc.new { |cc1| cc1.unit_type_changed?}
  validate                    :unit_type_matches_product
  validates_inclusion_of      :dimensional_uom, in: ROAD_DIMENSIONAL_UOM_TYPES, if: Proc.new { |c| c.dimensional_uom.present? }, message: "^Invalid dimension UOM"
  validates_numericality_of   :length, :greater_than => 0, :allow_blank => true, :unless => Proc.new { |x| x.skip_unit_validation.to_s == "true"}
  validates_numericality_of   :width, :greater_than => 0, :allow_blank => true, :unless => Proc.new { |x| x.skip_unit_validation.to_s == "true"}
  validates_numericality_of   :height, :greater_than => 0, :allow_blank => true, :unless => Proc.new { |x| x.skip_unit_validation.to_s == "true"}

  floatify                    :units
  validates_presence_of       :units, :unless => Proc.new { |x| x.skip_unit_validation.to_s == "true" || x.pickup_request_only.to_s == "true"}
  validates_numericality_of   :units, :greater_than => 0, :unless => Proc.new { |x| x.skip_unit_validation.to_s == "true" || x.pickup_request_only.to_s == "true"}
  validate                    :float_allowed_for_units?, :if => Proc.new { |x| x.units.to_f > 0 }

  after_destroy               :reset_request_weight_if_required

  def self.dimensional_uom_list
    @dimensional_uoms ||= [['Select', nil]] + ROAD_DIMENSIONAL_UOM_TYPES
  end

  def self.unit_type_category_codes(company=nil)
    shipx_customer = CategoryCode.shipx_customer_for(company)
    key = ConsignmentContent.key_for_unit_type_cache(shipx_customer)

    ConsignmentContent.cache_fetch(expires_in = 6.hours, key) do
      CategoryCode.code_objects_for(CategoryCode::UNIT_TYPE, company)
    end
  end

  def self.road_unit_types(company=nil)
    #company = current_user.try(:shipx_customer) if company.blank?
    ConsignmentContent.unit_type_category_codes(company).map(&:name).compact
  end

  def current_user
    return unless ConsignmentContent.respond_to?(:stamper_class) && ConsignmentContent.stamper_class.respond_to?(:stamper)
    User.find_by_id(ConsignmentContent.stamper_class.stamper) if ConsignmentContent.stamper_class.stamper.present?
  end

   def self.unit_list(company)
    @units ||= ConsignmentContent.road_unit_types(company).unshift(['Select',nil])
   end

  def self.weight_measure_list
    @weight_measures ||= [['Select', nil]] + Quote::ROAD_WEIGHT_MEASURES
  end

  def self.road_unit_types_with_decimals(company=nil)
    ConsignmentContent.unit_type_category_codes(company).select{ |cc| ["y", "yes"].include?(cc.reference_1.to_s.downcase) }.map(&:name).compact
  end

  def self.discrete_package_unit_types(company=nil)
    ConsignmentContent.unit_type_category_codes(company).select{ |cc| ["Y", "yes"].include?(cc.reference_2.to_s.downcase) }.map(&:name).compact
  end

  def self.allow_float_quantity?(unit_type,company=nil)
    ConsignmentContent.road_unit_types_with_decimals(company).include?(unit_type)
  end

  def weight
    (units.present? && product.present? && product.unit_weight.present?) ? product.unit_weight * units : 0
  end

  def product_category_id
    product.present? ? product.product_category_id : nil
  end

  def product_category
    product.present? ? product.product_category : nil
  end

  def reset_request_weight_if_required
    request.recompute_weight_if_required && request.save!  if request
  end

  def unit_weight
    @unit_weight ||= product.try(:unit_weight)
  end

  def unit_weight_measure
    @unit_weight_measure ||= product.try(:unit_weight_measure)
  end

  def product_name
    description
  end

   def volume_in_cft
    return 0.0 if units.to_f == 0

    lwh_entered = [dimensional_uom, length, width, height].all?(&:present?)
    _length = lwh_entered ? length : product.try(:length)
    _width  = lwh_entered ? width : product.try(:width)
    _height = lwh_entered ? height : product.try(:height)
    _uom    = lwh_entered ? dimensional_uom : product.try(:uom)

    return 0.0 if [_uom, _length, _width, _height].any?(&:blank?)
    volume_in_uom = units.to_f * _length.to_f * _width.to_f * _height.to_f
    TranstechHelper.convert_volume(_uom, volume_in_uom, 'feet', request&.shipx_customer&.use_acft).to_f.round(3)
  end

  def self.key_for_unit_type_cache(shipx_customer=nil)
    "road_unit_types_#{shipx_customer&.id || 0}_"
  end
  
  def self.clear_unit_type_cache(company=nil)
    companies = company.blank? ?
      ShipxCustomer.includes(:company).map(&:company) :
      [CategoryCode.shipx_customer_for(company)]

    companies.push(nil)
    companies.uniq.map { |c| ConsignmentContent.cache_delete('unit_type_category_codes', ConsignmentContent.key_for_unit_type_cache(c)) }
  end

  private 

  def unit_type_matches_product
    errors.add(:unit_type, "cannot be modified for the product") if product && product.unit_type != unit_type && !product.uom_can_be_overridden
  end

end

# == Schema Information
#
# Table name: consignment_contents
#
#  id                    :integer          not null, primary key
#  description           :string(255)
#  units                 :decimal(12, 3)
#  unit_type             :string(255)
#  created_at            :datetime
#  updated_at            :datetime
#  creator_id            :integer
#  updater_id            :integer
#  request_id            :integer
#  length                :string(255)
#  width                 :string(255)
#  height                :string(255)
#  dimensional_weight    :decimal(12, 3)
#  dimensional_uom       :string(255)
#  original_request_id   :integer
#  product_id            :integer
#  inventory_reference   :string(255)
#  delivery_order_number :string(255)
#  weight                :decimal(12, 3)
#  weight_measure        :string(10)
#
# Indexes
#
#  index_consignment_contents_on_quote_id  (request_id)
#
