class LrContent < ActiveRecord::Base
  include AdditionalRefConcern
  include FloatHelper
  # stampable
  belongs_to                :lr, inverse_of: :lr_contents
  belongs_to                :product
  has_many                  :lr_pick_details
  has_many                  :package_items, :dependent  => :destroy
  has_many                  :content_charge_lines, dependent: :destroy
  has_many                  :charge_line_items, through: :content_charge_lines
  delegate                  :source_inventory_facility, :source_inventory_owner, :track_inventory_by_location_at_source?, :to => :lr
  attr_accessor             :is_full_load,  :unit_weight, :unit_weight_measure, :weight, :b_weight

  validate                  :unit_type_matches_product, :if => Proc.new { |x| x.lr && x.lr.any_inventory_update_required? }
  validates_presence_of     :product_id, :if => Proc.new { |x| x.lr && x.lr.any_inventory_update_required? }, :message => "^Please select product from auto complete"
  validates_inclusion_of    :unit_type,:in => proc { |cc| ConsignmentContent.road_unit_types(cc.current_user.try(:shipx_customer) ) }  ,:if => Proc.new { |cc1| cc1.unit_type_changed? }
  validates_inclusion_of    :uom,       :in => ConsignmentContent::ROAD_DIMENSIONAL_UOM_TYPES, :unless => Proc.new {|c| c.is_full_load? || !c.dimensions_given? }
  validates_numericality_of :length,    :greater_than => 0, :allow_blank => true
  validates_numericality_of :width,     :greater_than => 0, :allow_blank => true
  validates_numericality_of :height,    :greater_than => 0, :allow_blank => true

  floatify                  :units_delivered, :units_damaged, :units_short, :units
  validates_numericality_of :units,  type: :integer,  :greater_than => 0
  validate                  :float_allowed_for_units?, :if => Proc.new { |x| x.product_id.present? && x.units.to_f >= 0 }
  [:units_delivered, :units_damaged, :units_short].each do |c_name|
    validates_numericality_of c_name, :greater_than_or_equal_to => 0, :allow_blank => true
    validate                  "float_allowed_for_#{c_name}?".to_sym, :if => Proc.new { |x| x.product_id.present? && x.read_attribute(c_name).present? }
  end

  configure_additional_ref [:shipper_id, :service_provider_id], 'LrContent', {manage_privileges: :manage_lr_content_additional_ref}
  accepts_nested_attributes_for :lr_pick_details, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs['units'].to_i <= 0 }
  after_destroy             :reset_lr_weight_if_required
  after_save :xapian_reindex_lr
  after_destroy :xapian_reindex_lr

  def product_category_id
    product.present? ? product.product_category_id : nil
  end

  def product_category
    product.present? ? product.product_category : nil
  end

  def product_category_name
     product.present? ? product.product_category.try(:name) : nil
  end

  def product_description
     product.present? ? product.description : nil
  end

  def actual_product_name
     product.present? ? product.name : nil
  end

  def inventory_reference_number
    inventory_reference
  end

  def total_picked_units
    lr_pick_details.map { |x| x.units }.sum
  end
  def current_user
    return unless ConsignmentContent.respond_to?(:stamper_class) && ConsignmentContent.stamper_class.respond_to?(:stamper)
    User.find_by_id(ConsignmentContent.stamper_class.stamper) if ConsignmentContent.stamper_class.stamper.present?
  end

  def pick_complete?
    product.blank? || !track_inventory_by_location_at_source? || total_picked_units == units
  end

  def over_pick?
    product.present? && track_inventory_by_location_at_source? && total_picked_units > units
  end

  def available_inventory_list
    _list = []
    return _list unless require_location_level_pick?

    inventories = Inventory.node_inventory(source_inventory_facility.id, product_id, source_inventory_owner.id, only_available=true)
    inventories = inventories.reject{ |i| !i.available_for_pick?(inventory_reference) }
    inventories.sort_by(&:availability_sorter).each { |i| _list << [i.availability_display_string, i.id] }

    _list.unshift(["Select Inventory", nil]) if _list.size != 1 # if only 1, auto select
    _list
  end

  def create_additional_ref_modified_event!(current_user=nil, notes=nil)
    return nil if notes.blank? || current_user.blank? || lr.blank?
    notes = "Lr Content Additional References Changed : " + notes
    lr.create_additional_ref_modified_event!(current_user, notes)
  end

  def require_location_level_pick?
    track_inventory_by_location_at_source? && product_id.present?
  end

  def unit_weight
    @unit_weight ||= product.try(:unit_weight)
  end
  
  def unit_weight_measure
    @unit_weight_measure ||= product.try(:unit_weight_measure)
  end

  def unit_weight_in_kgs
    return @unit_weight_in_kgs.presence || 0.0 if @unit_weight_in_kgs.present? || unit_weight_measure.blank? || unit_weight.blank?
    TranstechHelper.convert_weight(unit_weight_measure, unit_weight, Request::KGS)
  end

  def product_volumetric_weight
    @product_volumetric_weight ||= volume_in_cft_from_content * product.try(:unit_weight_per_cft) if volume_in_cft_from_content.present? && product.try(:unit_weight_per_cft).present?
  end

  def secondary_service_provider
  end

  def shipx_customer
    @shipx_customer ||= self.lr.try(:shipx_customer)
  end

  def weight_in_kgs
    return 0.0 if weight_measure.blank? || weight.blank?
    TranstechHelper.convert_weight(weight_measure, weight, Request::KGS)
  end

  def line_weight
    units * unit_weight if units && unit_weight
  end

  def dimensions_given?
    length.to_i > 0 ||  width.to_i > 0 || height.to_i > 0
  end

  def is_full_load?
    is_full_load.to_s == "true" || (lr && lr.is_full_load)
  end

  def temperature_controlled?
    return @temperature_controlled unless @temperature_controlled.nil?
    @temperature_controlled = product.try(:temperature_controlled?).present?
  end

  def set_dimension_by_product
    return if product.blank?
    self.uom = self.uom.presence || product.uom
    self.length = self.length.presence || product.length
    self.width = self.width.presence || product.width
    self.height = self.height.presence || product.height
  end

  def no_of_packages
    ConsignmentContent.discrete_package_unit_types(shipx_customer).include?(unit_type) ? units.to_i : 1
  end

 def volume_in_cft_from_content
    return 0.0 if units.to_f == 0

    lwh_entered = [uom, length, width, height].all?(&:present?)
    _length = lwh_entered ? length : product.try(:length)
    _width  = lwh_entered ? width : product.try(:width)
    _height = lwh_entered ? height : product.try(:height)
    _uom    = lwh_entered ? uom : product.try(:uom)

    return 0.0 if [_uom, _length, _width, _height].any?(&:blank?)
    volume_in_uom = units.to_f * _length.to_f * _width.to_f * _height.to_f
    TranstechHelper.convert_volume(_uom, volume_in_uom, 'feet', shipx_customer&.use_acft).to_f.round(3)
  end


  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    define_method("line_weight_in_#{to_measure.downcase}") {
      TranstechHelper.convert_weight(unit_weight_measure, line_weight, to_measure) if unit_weight_measure.present? && line_weight.present?
    }

    define_method("weight_input_in_#{to_measure.downcase}") {
      TranstechHelper.convert_weight(weight_measure, weight_input, to_measure) if weight_measure.present? && weight_input.present?
    }
  end

    def weight_in_kgs_from_content
    weight_input_in_kgs.presence || line_weight_in_kgs
  end

  
  def convert_length_to_new_uom(to_uom)
    return length if uom&.downcase.eql?(to_uom&.downcase)
    _length = length.present?  ? TranstechHelper.convert_dimension(uom&.downcase, length.to_f, to_uom&.downcase) : 0.0
    _length
  end
  def convert_width_to_new_uom(to_uom)
    return width if uom&.downcase.eql?(to_uom&.downcase)
    _width = width.present?  ? TranstechHelper.convert_dimension(uom&.downcase, width.to_f, to_uom&.downcase) : 0.0
    _width
  end
  def convert_height_to_new_uom(to_uom)
    return height if uom&.downcase.eql?(to_uom&.downcase)
    _height = height.present?  ? TranstechHelper.convert_dimension(uom&.downcase, height.to_f, to_uom&.downcase) : 0.0
    _height
  end

  def service_provider_id
    lr.service_provider_id
  end

  def shipper_id
    lr.original_shipper_id
  end

  def shipper
    Company.find_by_id(shipper_id)
  end

  private

    def unit_type_matches_product
      errors.add(:unit_type, "cannot be modified for the product") if product && product.unit_type != unit_type && !product.uom_can_be_overridden 
    end

    def reset_lr_weight_if_required
      return unless lr
      lr.create_attributes_modified_event!([product_name, units, unit_type].join(" ") + " is removed")
      lr.recompute_weight_if_required && lr.save!
    end

    def xapian_reindex_lr
      lr.try(:xapian_reindex)
    end

end

# == Schema Information
#
# Table name: lr_contents
#
#  id                              :integer          not null, primary key
#  lr_id                           :integer
#  product_name                    :string(255)
#  units                           :decimal(12, 3)
#  uom                             :string(20)
#  length                          :string(10)
#  width                           :string(10)
#  height                          :string(10)
#  units_delivered                 :decimal(12, 3)
#  units_damaged                   :decimal(12, 3)
#  units_short                     :decimal(12, 3)
#  creator_id                      :integer
#  updater_id                      :integer
#  created_at                      :datetime
#  updated_at                      :datetime
#  unit_type                       :string(20)
#  is_delivered                    :boolean
#  request_id                      :integer
#  product_id                      :integer
#  inventory_reference             :string(255)      default(""), not null
#  delivery_order_number           :string(255)
#  weight_input                    :decimal(12, 3)
#  weight_measure                  :string(255)
#  volumetric_weight_input         :decimal(12, 3)
#  volumetric_weight_input_measure :string(255)
#
# Indexes
#
#  index_lr_contents_on_lr_id  (lr_id)
#
