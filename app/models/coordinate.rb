require 'shipx/shipx'
class Coordinate < ActiveRecord::Base
  # stampable
  belongs_to              :coordinatable, :polymorphic => true
  # dependent destroy should be more intelligent
  #has_many                :outgoing_lanes, :class_name => 'Lane',  :foreign_key => 'origin_coordinate_id',   :dependent => :destroy
  #has_many                :incoming_lanes, :class_name => 'Lane',  :foreign_key => 'destination_coordinate_id',   :dependent => :destroy

  # Surprisingly before_validation does not work when coordinate is build
  # internally in parent model (ex, City) whereas before_create works. 
  # Reason is validations are not called when we build it internally.

  audited                 :associated_with => :coordinatable, allow_mass_assignment: true, if: :is_facility?
  before_update           :update_audit_comment_for_latlng 
  #before_save             :set_geocode  # works well for set_coordinate
  before_validation       :set_geocode  # works well for before_save in parent

  validates_presence_of   :lat,   :lng # these validations are not getting called properly from Facility, City etc.
  validates_inclusion_of  :state, :in =>  State.list, :allow_blank => true

  attr_accessor    :attr_lat, :attr_lng

  #validates_format_of     :pin,   :with => /\A\d{6}\Z/, :allow_blank => true, :if => Proc.new { |c| ShipxConfig::DEMO == false }

  def load(addr_hash)
    self.address_line1 = addr_hash[:address_line1]
    self.address_line2 = addr_hash[:address_line2]
    self.address_line3 = addr_hash[:address_line3]
    self.city = addr_hash[:city]
    self.district = addr_hash[:district]
    self.state = addr_hash[:state]
    self.pin = addr_hash[:pin]
    self.lat = addr_hash[:lat]
    self.lng = addr_hash[:lng]
  end
  
  def address_hash
    hash = Hash.new()
    hash[:address_line1] = self.address_line1
    hash[:address_line2] = self.address_line2
    hash[:address_line3] = self.address_line3
    hash[:city] = self.city
    hash[:district] = self.district
    hash[:state] = self.state
    hash[:pin] = self.pin
    unless self.lat.blank? && self.lng.blank?
      hash[:lat] = self.lat
      hash[:lng] = self.lng
    end
    return hash
  end

  def shipx_customer_id
    @shipx_customer_id ||=  case coordinatable_type
                              when "Facility" then coordinatable&.shipx_customer&.id
                              when "Region" then coordinatable&.company&.shipx_customer&.id
                              else nil
                            end
  end
  
  def reset_geocode
    self.lat, self.lng = geocode_from_input.presence || geocode_using_api.presence || geocode_from_city
  end

  def ensure_geocode
    if lat.blank? || lng.blank?
      set_geocode
      lat.present? ? save : false
    end
  end
  
  def geo_vector
    ensure_geocode
    if @geo_vector.nil?
      @geo_vector = ShipX::GeoVector.new({:lat => self.lat_f, :lng =>self.lng_f})
    end
    @geo_vector
  end

  def p2p_distance_to(coordinate_or_vector)
    if self && coordinate_or_vector.present?
      dest_vector = coordinate_or_vector.is_a?(Coordinate) ? coordinate_or_vector.geo_vector : coordinate_or_vector
      geoarc = ShipX::GeoArc.new(self.geo_vector, dest_vector)
      ShipX::round(geoarc.length, 2)
    else
      -1 # returning negative so that > conditions don't fail.
    end
  end
  
  def lat_f
    ShipX::round(lat, 7)
  end
  
  def lng_f
    ShipX::round(lng, 7)
  end

  def latlng
    return nil if lat_f.blank? || lng_f.blank?
    [lat_f, lng_f]
  end

  def facility
    return coordinatable if coordinatable.is_a?(Facility)
  end

  def area
    address_line3.presence || address_line2.presence
  end

  def area_and_city
    "#{area} #{city}"
  end

  def region?
    coordinatable_type == 'Region'
  end

  def region
    coordinatable if region?
  end

  def has_latlng?
    !latlng.include?(nil)
  end

  def update_audit_comment_for_latlng
    return true unless is_facility? || is_region?
    return true unless lat_changed? || lng_changed?
    new_lat = lat_change.try(:last).presence  || lat 
    new_lng = lng_change.try(:last).presence || lng
    distance = geoarc_distance(lat, lng, new_lat, new_lng)
    self.audits.last.update_attribute(:comment, "Revised latlng has the Geo-Arc distance about #{distance.to_i}Kms from the old") if distance.to_i > 0
  end

  def geoarc_distance(org_lat, org_lng, new_lat, new_lng)
    geo_vector_1 = ShipX::GeoVector.new({:lat => org_lat.to_f, :lng => org_lng.to_f})
    geo_vector_2 = ShipX::GeoVector.new({:lat => new_lat.to_f, :lng => new_lng.to_f})
    geoarc_distance = ShipX::GeoArc.new(geo_vector_1, geo_vector_2).length
  end 

  private

  def is_facility?
    coordinatable_type == "Facility"
  end

   def is_region?
    coordinatable_type == "Region"
  end

  def set_geocode
    if new_record? || changed? || lat.blank? || lng.blank? || (attr_lat.present? && attr_lng.present?)
      reset_geocode
    end
  end

  def geocode_using_api
    gv = ShipX::GeoVector.new(address_hash.merge(:lat => nil, :lng => nil), shipx_customer_id)
    [gv.lat, gv.lng] if gv.present? && gv.lat.present?
  end

  def geocode_from_input
    [attr_lat.to_f, attr_lng.to_f] if attr_lat.present? && attr_lng.present?
  end

  def geocode_from_city
    c_rec = City.find_by_name_and_state(city, state) if city.present? && state.present? && coordinatable_type != "City"
    return nil unless c_rec.present?
    c_rec.set_coordinate
    c_rec.coordinate.try(:latlng)
  end

end

# == Schema Information
#
# Table name: coordinates
#
#  id                     :integer          not null, primary key
#  address_line1          :string(255)
#  address_line2          :string(255)
#  address_line3          :string(255)
#  city                   :string(50)
#  state                  :string(50)
#  pin                    :string(8)
#  lat                    :decimal(10, 8)
#  lng                    :decimal(10, 8)
#  district               :string(35)
#  coordinatable_id       :integer
#  coordinatable_type     :string(100)
#  coordinatable_sub_type :string(50)
#  country_code           :string(2)
#  created_at             :datetime
#  updated_at             :datetime
#
# Indexes
#
#  index_coordinates_on_coordinatable_type_and_coordinatable_id  (coordinatable_type,coordinatable_id)
#
