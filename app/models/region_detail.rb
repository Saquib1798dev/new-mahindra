class RegionDetail < ActiveRecord::Base

  belongs_to  :region
  validate :validate_state_name, :validate_city_name, :validate_pin
  validates_uniqueness_of :pincode, :scope=>:region_id, :allow_nil=>true,:allow_blank=>true
  validates_uniqueness_of :city,  :scope=>[:region_id, :state], :allow_nil=>true,:allow_blank=>true
  validates_uniqueness_of :state, :scope=>:region_id,:allow_nil=>true,:allow_blank=>true, :if=>Proc.new{ |s| s.city.blank? }
  validate :state_range_validation, :if=>Proc.new{ |s| s.region_state.present? }
  validate :extended_validation_on_create_region_detail, on: :create

  after_create :set_coordinate

  attr_accessor :region_state

  def coordinate_data
    if pincode.present?
       pin_coordinate_data
    elsif city.present?
       city_coordinate_data
    elsif state.present?
    	state_coordinate_data
    end
  end

  private

  def extended_validation_on_create_region_detail
    ExtensionManager.call_extension(:validate_region_details_on_create, region.participants, region_detail: self)
  end

  def pin_coordinate_data
  	pin = PinCode.find_by_code(pincode)
    return [] if pin.blank?
  	[pin.city.presence || pin.name, pin.state, pin.code, pin.coordinate.try(:lat), pin.coordinate.try(:lng)]
  end

  def city_coordinate_data
  	city_rec = City.find_by_name_and_state(city, state)
    return [] if city_rec.blank?
    [city_rec.name, city_rec.state, "", city_rec.coordinate.try(:lat), city_rec.coordinate.try(:lng)]
  end

  def state_coordinate_data
  	city_rec = City.find_by_state(state)
    return [] if city_rec.blank?
    [city_rec.name, city_rec.state, "", city_rec.coordinate.try(:lat), city_rec.coordinate.try(:lng)]
  end

  def state_range_validation
    errors.add(:base,"City should be in Region's state") if city.present? && state != region_state
    if pincode.present?
      pin = PinCode.where("code = ? AND state = ?",pincode,region_state)
      errors.add(:base,"PinCode should be in Region's state") if pin.blank?
    end
  end

  def validate_city_name
    return unless city.present?
    ci_array = city.split(',')
    ci_record = City.where(name: ci_array.first.strip,state: ci_array.last.strip)
    self.city = ci_array.first.strip
    self.state = ci_array.last.strip
    errors.add(:base,"Invalid City") if ci_record.blank?
  end

  def validate_pin
    return unless pincode.present?
    pin = PinCode.where("code = ? ",pincode)
    errors.add(:base,"Invalid Pincode") if pin.blank?
  end

  def validate_state_name
    return unless city.blank? && state.present?
    self.state = State.get_state_name(state)
    errors.add(:base,"Invalid State") if state.nil?
  end

  def set_coordinate
    region.create_coordinate_if_required_offline
  end
end

# == Schema Information
#
# Table name: region_details
#
#  id         :integer          not null, primary key
#  region_id  :integer
#  pincode    :string(255)
#  city       :string(255)
#  state      :string(255)
#  created_at :datetime
#  updated_at :datetime
#  reference  :string(255)
#
