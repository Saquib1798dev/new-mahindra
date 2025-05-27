class Region < ActiveRecord::Base

  CITY = 'city'
  STATE = 'state'
  PIN = 'pincode'
  PINCODE_REGION_ODA = 'oda'
  PINCODE_REGION_NSL = 'nsl'
  PINCODE_REGION_NONE = nil


  belongs_to   :company
  has_many  :region_details, :dependent => :delete_all
  has_one   :coordinate, as: :coordinatable, :dependent => :delete

  attr_accessor                 :attr_lat, :attr_lng

  validates_presence_of :name,:region_type
  validates_uniqueness_of :name, :scope=>:company_id
  validate :get_state_name
  validate :extended_validation_on_create_region, on: :create
  validate :extended_validation_on_update_region, on: :update
  before_update :validate_state_change, :if => :state_changed?
  after_update  :update_lanes, :if => :state_previously_changed?
  before_destroy  :check_for_lane_records
  after_save      :create_or_update_coordinate

  def get_state_name
    return true unless state.present?
    self.state = State.get_state_name(state)
    errors.add(:base,"Invalid State") if state.nil?
  end

  def create_coordinate_if_required
    return if region_details.blank? || coordinate.present?
    city, state, pin, lat, lng = region_details.first.coordinate_data
    create_coordinate(city: city, state: State.get_state_name(state), pin: pin, attr_lat: lat, attr_lng: lng) if city.present? && state.present?
  end

  def create_or_update_coordinate
    return if region_details.blank?
    city, state, pin, _lat, _lng = region_details.first.coordinate_data if coordinate.blank?
    _lat, _lng = [attr_lat.to_f, attr_lng.to_f] if attr_lat.present? && attr_lng.present?
    if coordinate.blank?
      create_coordinate(city: city, state: State.get_state_name(state), pin: pin, attr_lat: _lat, attr_lng: _lng) if city.present? && state.present?
    elsif attr_lat.present? && attr_lng.present? && (lat != _lat || lng != _lng)
      self.coordinate.update_attributes!(attr_lat: _lat, attr_lng: _lng)
    end
  end

  def check_for_lane_records
    return true if coordinate.blank?
    lane_exist = Lane.coordinate_lane_record_exists?(coordinate)
    return true unless lane_exist
    errors.add(:base, "Region in use, cannot be deleted")
    return false 
  end

  def create_coordinate_if_required_offline
    if coordinate.blank?
      if SidekiqWorker.is_worker_active?(CreateCoordinateIfRequiredWorker)
        Rails.logger.info("Region---create_coordinate_if_required_offline---CreateCoordinateIfRequiredWorker---")
        CreateCoordinateIfRequiredWorker.perform_async(self.id, self.class.name)
      else
        Rails.logger.info("Region---create_coordinate_if_required_offline---DelayedJob---")
        self.send_later(:create_coordinate_if_required)
      end
    end
  end

  def extended_validation_on_create_region
    ExtensionManager.call_extension(:validate_region_on_create, participants, region: self)
  end

  def extended_validation_on_update_region
    ExtensionManager.call_extension(:validate_region_on_update, participants, region: self)
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :service_provider, :company_id => company_id}
    end
  end

  def set_coordinate
    region_details.first.send(:set_coordinate) if region_details.present?
  end

  def cities?
    region_type == CITY
  end

  def states?
    region_type == STATE
  end

  def code
    name
  end

  def pins?
    region_type == PIN
  end

  def show_name(c_id)
    c_id == company_id ? name : "#{company.try(:name)}: #{name}"
  end

  def matches?(data)
    return false unless data.present? && data.is_a?(Hash)
    return false if state.present? && state.downcase != data[:state].to_s.downcase
    case
    when cities? then has_city?(data[:city], data[:state])
    when pins? then has_pin?(data[:pin])
    when states? then has_state?(data[:state])
    else false
    end
  end

  def cities
    return [] unless cities?
    @cities ||= Set.new(region_details.pluck(:city).map(&:to_s).map(&:downcase))
  end

  def cities_with_state
    return [] unless cities?
    @cities_with_state ||= Set.new(region_details.select([:city, :state]).map { |d| [d.city, d.state].compact.join(", ").downcase })
  end

  def states
    return [] unless states?
    @states ||= Set.new(region_details.pluck(:state).map(&:to_s).map(&:downcase))
  end

  def pincodes
    return [] unless pins?
    @pincodes ||= Set.new(region_details.pluck(:pincode).map(&:to_s).map(&:downcase))
  end

  
  def has_city?(in_city, in_state)
    in_city.present? && in_state.present? && cities_with_state.include?([in_city, in_state].join(", ").downcase)
  end

  def has_state?(in_state)
    in_state.present? && states.include?(in_state.downcase)
  end

  def has_pin?(in_pin)
    in_pin.present? && pincodes.include?(in_pin.downcase)
  end

  def state_range_validation(region_detail)
    errors.add(:base,"City should be in Region's state") if region_detail.city.present? && region_detail.state != state
    if region_detail.pincode.present?
      pin = PinCode.where("code = ? AND state = ?",region_detail.pincode,state)
      errors.add(:base,"PinCode should be in Region's state") if pin.blank?
    end
  end

  def validate_state_change
    return true if state.blank? || region_details.blank?
    region = region_details.detect { |r| state_range_validation(r)}
    errors.count > 0 ? false : true
  end

  def update_lanes
    return true unless coordinate.present?
    lanes = Lane.where(origin_coordinate_id: coordinate.id) + Lane.where(destination_coordinate_id: coordinate.id)
    lanes.compact.map{ |l| l.try(:set_denormalized_city_state_offline) }  
  end

  def state_edit_option(user, type)
    if user.is_management?
      region_details.present? && region_type != type
    else
      region_details.present?
    end
  end

  def region_detail_import_action(data)
    Region.transaction do
      if ["Y", "YES"].include?(data['delete'].to_s.upcase)
        validate_import_data(data)
        if pins?
          region_detail = region_details.find_by_pincode(data['pincode'])
        elsif cities?
          region_detail = region_details.find_by_city(data['city'])
        elsif states?
          region_detail = region_details.find_by_state(data['state'])
        end
        if region_detail.present?
          region_detail.destroy
        else
          raise APIError.new(message: "Region detail not found")
        end
      elsif data['delete'].to_s.titleize == 'All'
        if region_details.present?
          region_details.map(&:destroy)
        else
          raise APIError.new(message: "Region details not found for #{name}")
        end
      else
        validate_import_data(data)
        region_detail = region_details.build
        region_detail.pincode = data['pincode'] if pins?
        region_detail.city = "#{data['city']}, #{data['state']}" if cities?
        region_detail.state = data['state'] if states?
        region_detail.region_state = state if state?
        region_detail.reference = data['reference'] if data['reference'].present?
        region_detail.save!
      end
    end
  end

  def validate_import_data(data)
    if pins? && data['pincode'].blank?
      raise APIError.new(message: "Pincode value is Missing")
    elsif cities? && data['city'].blank?
      raise APIError.new(message: "City value is Missing")
    elsif states? && data['state'].blank?
      raise APIError.new(message: "State value is Missing.")
    end
  end

  def lat
    coordinate.lat_f if coordinate
  end

  def lng
    coordinate.lng_f if coordinate
  end

end

# == Schema Information
#
# Table name: regions
#
#  id              :integer          not null, primary key
#  name            :string(255)
#  company_id      :integer
#  region_type     :string(255)
#  state           :string(255)
#  creator_id      :integer
#  updater_id      :integer
#  created_at      :datetime
#  updated_at      :datetime
#  region_sub_type :string(255)
#
