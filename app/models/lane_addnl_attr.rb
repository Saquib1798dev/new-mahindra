class LaneAddnlAttr < ActiveRecord::Base
  # stampable
  belongs_to :lane

  audited associated_with: :lane, allow_mass_assignment: true

  validates_inclusion_of :location_type,  :in => ['origin', 'destination'], :message => "should be origin or destination"
  validates_inclusion_of :state,          :in => State.list, :message => "^Invalid State", :if => Proc.new { |x| x.state.present? }
  validate :has_valid_pin?
  #TODO: do we need to ensure Pin and City are valid? may be costly

  validate               :pin_city_or_state_mandatory
  
  def include?
    include == true
  end

  def exclude?
    include == false
  end

  def for_origin?
    location_type == 'origin'
  end

  def for_destination?
    location_type == 'destination'
  end

  def pin_description
    @pin_description ||= PinCode.find_by_code(pin).try(:description) if pin.present? 
  end

  protected
  def pin_city_or_state_mandatory
    errors.add(:base, "Pin, City or State should be provided") if pin.blank? && city.blank? && state.blank?
  end

  def has_valid_pin?
    return unless new_record? || self.changes.keys.include?('pin')
    errors.add(:pin, "Invalid Pin") unless TranstechHelper.valid_pin?(pin)
  end
end

# == Schema Information
#
# Table name: lane_addnl_attrs
#
#  id            :integer          not null, primary key
#  lane_id       :integer
#  location_type :string(12)
#  include       :boolean          default(TRUE)
#  pin           :string(8)
#  city          :string(50)
#  state         :string(50)
#  created_at    :datetime
#  updated_at    :datetime
#  country_code  :string(2)
#
# Indexes
#
#  index_lane_addnl_attrs_on_lane_id  (lane_id)
#
