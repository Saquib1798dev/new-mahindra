class Waypoint < ActiveRecord::Base
  has_one                       :coordinate, :as => :coordinatable, :dependent => :destroy
  validates_presence_of         :name, :city, :state
  before_save                   :normalize_names
  after_save                    :create_or_update_coordinate
  validates_uniqueness_of       :city, :scope => [:state], :message => '^Waypoint already defined for city'

  attr_accessor :attr_lat, :attr_lng

  def self.find_like(str)
    return [] if str.blank? || str.size < 3 # don't suggest anything for less than 3 letters

    query = where('name LIKE ? or city LIKE ? or state like ?', "#{str}%","#{str}%","#{str}%")
    query.limit(10)
  end

  def autocomplete_data
    { id: id, label: display_name, value: display_name }
  end

  def create_or_update_coordinate
    if coordinate.blank?
      self.create_coordinate(city: city, state: state, lat: nil, lng: nil, attr_lat: attr_lat, attr_lng: attr_lng)
    elsif address_updated?
      self.coordinate.update_attributes!(city: city, state: state, lat: nil, lng: nil, attr_lat: attr_lat, attr_lng: attr_lng)
    end
  end

  def display_name
    "#{name} (#{city}, #{state})"
  end
  
  def set_coordinate
    create_or_update_coordinate if coordinate.blank?
  end

  def lat
    coordinate.try(:lat_f)
  end

  def lng
    coordinate.try(:lng_f)
  end

  private

  def address_updated?
    return true unless coordinate.present?
    [:city, :state, :attr_lat, :attr_lng].each do |key| 
      return true if self.send(key) != self.coordinate.send(key)
    end
    false
  end

  def normalize_names
    self.city = TranstechHelper.normalize_name(city) if city.present?
    self.state = TranstechHelper.normalize_name(state) if state.present?
  end

end

# == Schema Information
#
# Table name: waypoints
#
#  id               :integer          not null, primary key
#  name             :string(256)
#  address          :string(512)
#  city             :string(50)
#  state            :string(50)
#  creator_id       :integer
#  updater_id       :integer
#  created_at       :datetime
#  updated_at       :datetime
#  geo_fence_radius :integer
#
