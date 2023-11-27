class LocationSizeCode < ActiveRecord::Base
  include FloatHelper

  ALLOWED_WEIGHT_MEASURES = Request::ROAD_WEIGHT_MEASURES - [Request::TONNES]
  ALLOWED_DIMENSION_UOMS = ConsignmentContent::ROAD_DIMENSIONAL_UOM_TYPES
  belongs_to :facility
  validates_presence_of     :name, :facility_id
  validates_uniqueness_of   :name, :scope => [:facility_id], :on => :create,
                            :message => '^Duplicate Size Code'

  validates_numericality_of :length,  greater_than_or_equal_to: 0, allow_blank: false
  validates_numericality_of :width,  greater_than_or_equal_to: 0, allow_blank: false
  validates_numericality_of :height,  greater_than_or_equal_to: 0, allow_blank: false
  validates_numericality_of :max_weight,  greater_than_or_equal_to: 0, allow_blank: false

  validates_inclusion_of    :dimension_uom, :in => ALLOWED_DIMENSION_UOMS
  validates_inclusion_of    :weight_uom, :in => ALLOWED_WEIGHT_MEASURES

  def capacity
    length * width * height
  end

  def capacity_in_cft
    TranstechHelper.convert_volume(dimension_uom, capacity, 'feet',shipx_customer&.use_acft)
  end

  ALLOWED_WEIGHT_MEASURES.each do |to_measure|
    define_method("max_weight_in_#{to_measure.downcase}") {
      TranstechHelper.convert_weight(weight_uom, max_weight, to_measure)
    }
  end
  
  def locations
    Location.where(facility_id: facility_id, size_code: name)
  end

  def empty_locations
    locations.select(&:empty_location?)
  end

  def shipx_customer
    @shipx_customer ||= self.facility.try(:shipx_customer)
  end

  def display_dimensions
    "#{length.to_f.round(3)} x #{width.to_f.round(3)} x #{height.to_f.round(3)} #{dimension_uom}"
  end

  def display_max_weight
    "#{max_weight.to_f.round(3)} #{weight_uom}"
  end
end

# == Schema Information
#
# Table name: location_size_codes
#
#  id            :integer          not null, primary key
#  facility_id   :integer
#  name          :string(24)
#  description   :string(100)
#  length        :decimal(12, 3)
#  width         :decimal(12, 3)
#  height        :decimal(12, 3)
#  dimension_uom :string(10)
#  max_weight    :decimal(12, 3)
#  weight_uom    :string(10)
#  creator_id    :integer
#  updater_id    :integer
#  created_at    :datetime
#  updated_at    :datetime
#
# Indexes
#
#  index_location_size_codes_on_facility_id_and_name  (facility_id,name) UNIQUE
#
