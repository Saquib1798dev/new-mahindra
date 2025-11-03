class City < ActiveRecord::Base
  has_one                 :coordinate,          :as => :coordinatable, :dependent => :destroy
  after_save              :create_or_update_coordinate_offline
  validates_presence_of   :name,                :state
  validates_inclusion_of  :state,               :in => State.list, :message => "^State must be selected"
  validates_uniqueness_of :name,                :scope => [:state]
  before_validation       :populate_country_code 
  validates :country_code, presence: true
  before_destroy          :check_for_lane_records
  before_save             :sanitize_city_name

  def print_name
    [name, state.present? ? state : ''].reject { |e| e.blank? }.join(', ')
  end
  alias :city_name :print_name

  def city
    name
  end

  def check_for_lane_records
    return true if coordinate.blank?
    lane_exist = Lane.coordinate_lane_record_exists?(coordinate)
    return true unless lane_exist    
    errors.add(:base, "City in use, cannot be deleted")
    return false 
  end

  def self.find_like(str, countries=[], state=nil)
    return [] if str.blank? || str.size < 3 # don't suggest anything for less than 3 letters

    query = where('name LIKE ?', "#{str}%")
    query = query.where(:state => state) if state.present?
    query = query.where(:country_code => countries) if countries.present?
    query.limit(10)
  end

  def self.get_city_by_alias(city_str, state)
    City.get_matching_city_by_alias(city_str, state).presence || city_str
  end

  def self.get_matching_city_by_alias(city_str, state)
    return city_str if city_str.blank? || state.blank?
    city = find_by_name_and_state(city_str,state)
    city = CityAlias.find_by_alias_and_state(city_str,state) unless city.present?
    return (city.respond_to?(:name) && city.name.presence) || (city.respond_to?(:city) && city.city.presence) || nil
  end

  def self.city_for(str)
    return nil unless str.present?
    city_s, state_s = str.split(",").map(&:strip).select(&:present?)
    state = State.get_state_name(state_s) if state_s.present?
    find_by_state_and_name(state, city_s) if state.present? && city_s.present?
  end

  def set_coordinate
    if coordinate.blank? || coordinate.lat.blank?
      self.create_coordinate(:city => name, :state => state)
    end
  end

  def show_name(c_id=nil)
    @show_name ||= "#{name}, #{state}"
  end

  def create_or_update_coordinate
    if coordinate.blank?
      self.create_coordinate(:city => name, :state => state)
    elsif address_updated?
      self.coordinate.update_attributes!(:city => name, :state => state)
    end
  end

  def autocomplete_data
    { id: id, label: "#{name}, #{state}", value: name, state: state }
  end

  def autocomplete_cs_data
    { id: id, label: "#{name}, #{state}", value: "#{name}, #{state}", state: state, city: name }
  end

  def sanitize_city_name
      self.name = TranstechHelper.sanitize_str(name) unless self.name.nil?
  end

  private

  def create_or_update_coordinate_offline
    if SidekiqWorker.is_worker_active?(CreateOrUpdateCoordinateWorker)
      Rails.logger.info("City---create_or_update_coordinate_offline---CreateOrUpdateCoordinateWorker---")
      CreateOrUpdateCoordinateWorker.perform_in(10.seconds, self.id, self.class.name)
    else
      Rails.logger.info("City---create_or_update_coordinate_offline---DelayJob---")
      self.send_later(:create_or_update_coordinate)
    end
  end


  def address_updated?
    (name != coordinate.city || state != coordinate.state) if coordinate.present?
  end

  def populate_country_code
    self.country_code = State.country_code_for(state)
  end

end

# == Schema Information
#
# Table name: cities
#
#  id           :integer          not null, primary key
#  name         :string(50)
#  state        :string(50)
#  created_at   :datetime
#  updated_at   :datetime
#  country_code :string(2)
#  active       :boolean          default(TRUE)
#  is_capital   :boolean          default(FALSE)
#
# Indexes
#
#  index_cities_on_name  (name)
#
