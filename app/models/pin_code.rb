class PinCode < ActiveRecord::Base
  has_one                 :coordinate,  :as => :coordinatable, :dependent => :destroy

  validates_presence_of   :code,        :name,  :country_code
  validates_uniqueness_of :code,        :scope => [:name, :country_code]
  # TODO Comment format validation for Australia
  #validates_format_of     :code,        :with => /\A\d{6}\Z/
  validates_inclusion_of  :state,       :in => State.list
  validate                :city_valid?, :if => Proc.new{|x| x.city.present? && x.state.present?}
  before_validation             :populate_country_code

 
  # NOTE For pincodes we don't want to store coordinates unless required.
  # before_create         :build_new_coordinate

  # acts_as_xapian :texts =>  [:code, :name, :taluk, :city]

  def self.find_like(str, countries=[], query_state=nil, sanitize_state = true)
    return [] if str.length < 3 || str == Quote::PICKUP_PROMPT_TEXT # don't suggest anything for less than 2 letters
    # sanitize_state will use extra database query, so use it only when input
    # data is coming from user.
    state_to_query = query_state.present? ? (sanitize_state == true ? State.get_state_name(query_state, countries) : query_state) : nil
    query = where('code LIKE ? OR name LIKE ?', "#{str}%", "#{str}%")
    query = query.where(:state => state_to_query) if state_to_query.present?
    query = query.where(:country_code => countries) if countries.present?
    query.limit(15)
  end

  def self.get_city_state_for(pin)
    pincode, city, state = PinCode.pin_with_city_state(pin)
    city.present? && state.present? ? [city, state] : [nil, nil]
  end

  def self.pin_with_city_state(pin)
    pincodes = PinCode.where(code: pin).all
      
    pincodes.select { |code| code.city.present? && code.state.present? }.each do |code|
      state = State.get_state_name(code.state)
      city = City.get_matching_city_by_alias(code.city, state) if state.present?
      return [code, city, state] if city.present? && state.present?
    end

    pincodes.select { |code| code.district.present? && code.state.present? }.each do |code|
      state = State.get_state_name(code.state)
      city = City.get_matching_city_by_alias(code.district, state) if state.present?
      return [code, city, state] if city.present? && state.present?
    end

    [pincodes.first, pincodes.first.try(:city), pincodes.first.try(:state)]
  end

  def self.get_code_and_city_state(pin)
    pincode, city, state = PinCode.pin_with_city_state(pin)
    city.present? && state.present? ? [pincode.code, city, state] : [nil, nil, nil]
  end


  # Used in Quote (for lazy loading of coordinates)
  def set_coordinate
    if coordinate.blank? || coordinate.lat.blank?
      self.create_coordinate(:address_line1 => name, :pin => code, :state => state, :city => city||taluk, :district => district)
    end
  end

  def description
    @description if @description.present?
    @description = @description.to_s + name.to_s + ", " if name.present?
    @description = @description.to_s + city.to_s + ", " if city.present?
    @description = @description.to_s + state.to_s if state.present?
    @description
  end

  def autocomplete_data
    { id: id, value: code, area: area, name: name, city: city, state: state, description: description }.tap do |hash|
      hash[:label] = "#{name} [#{code}] [District: #{district}]"
    end
  end

  def autocomplete_pc_data
    { id: id, value: code, area: area, name: name, city: city, state: state, description: description, city_state: (city.to_s + ", " + state.to_s) }.tap do |hash|
      hash[:label] = "#{name} [#{code}] [District: #{district}]"
    end
  end

  private

  def build_new_coordinate
    self.build_coordinate(:address_line1 => name, :pin => code, :state => state, :city => city||taluk, :district => district)
  end
  
  def city_valid?
    if city.present? && state.present?
      city_record = City.find_by_state_and_name(state, city)
      errors.add(:city) if city_record.blank?
    end
  end

  def populate_country_code
    self.country_code = State.country_code_for(state)
  end

  def area
    "#{name} [#{code}]"
  end
end

# == Schema Information
#
# Table name: pin_codes
#
#  id           :integer          not null, primary key
#  code         :string(255)
#  name         :string(255)
#  created_at   :datetime
#  updated_at   :datetime
#  taluk        :string(50)
#  district     :string(50)
#  state        :string(50)
#  city         :string(50)
#  country_code :string(2)
#
# Indexes
#
#  index_pin_codes_on_code           (code)
#  index_pin_codes_on_code_and_name  (code,name)
#  index_pin_codes_on_name           (name)
#  index_pin_codes_on_state          (state)
#
