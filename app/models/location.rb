class Location < ActiveRecord::Base
  # stampable

  SYSTEM_LOCATION      = 'SYSTEM'
  belongs_to                  :facility
  validates_presence_of       :facility_id, :name
  validates_uniqueness_of     :name, :scope => [:facility_id], :message => '^Location already exists'
  validate                    :not_a_system_location, :if => Proc.new { |l| l.name.present? }
  validate                    :valid_size_code, :if => Proc.new { |l| l.size_code.present? }
  before_destroy              :check_for_inventory
  validate                    :has_valid_zone
  has_one                     :dock_record,     :foreign_key => 'location_id',           :dependent   => :destroy

  def self.system_location?(_location)
    _location == SYSTEM_LOCATION
  end

  def location_size
    LocationSizeCode.where(facility_id: facility_id, name: size_code).first
  end

  def size_code_description
    location_size.try(:description)
  end

  def empty_location?
    total_quantity == 0.0
  end

  def record_dock!(attrs={}, manifest = nil, user = nil)
    return false unless attrs.present?
    Location.transaction do
      dock_record = self.dock_record || self.build_dock_record
      dock_record.vehicle_id = attrs[:vehicle_id] if attrs[:vehicle_id].present?
      dock_record.trip_id    = attrs[:trip_id] if attrs[:trip_id].present?
      dock_record.facility_id = attrs[:facility_id] if attrs[:facility_id].present?
      dock_record.status     = attrs[:status]
      dock_record.save!

      manifest.record_docked_event(attrs, user) if manifest.present?
    end
  end

  def cancel_dock_assignment(user)
    Location.transaction do
      return unless dock_record.present?

      manifest = dock_record.manifest
      return unless manifest.present?

      #dock_record.manifest.events.where(event_type: Event::DOCKED).where(event_location_facility_id: user.try(:facility_id)).map(&:destroy)
      manifest.record_dock_cancel_event(dock_record, user)
      dock_record.destroy
    end
  end

  protected
  def not_a_system_location
    errors.add(:location, "^Location name cannot be a reserved key word.") if Location.system_location?(name)
  end

  def valid_size_code
    errors.add(:location_size_code, "^Invalid size code.") unless location_size.present?
  end

  def has_valid_zone
    errors.add(:zone, "^Invalid zone") if zone.present? && facility.present? && facility.zones.where(zone: zone).blank?
  end

  def inventory
    Inventory.where(facility_id: facility_id, location: name) 
  end

  def total_quantity
    inventory.map(&:quantity).sum
  end

  def check_for_inventory
    if inventory.select(&:non_zero?).present?
      errors.add(:base, "Location #{name} has inventory")
    else
      inventory.map(&:destroy)
    end
    errors.blank?
  end
end

# == Schema Information
#
# Table name: locations
#
#  id               :integer          not null, primary key
#  facility_id      :integer
#  name             :string(255)
#  created_at       :datetime
#  updated_at       :datetime
#  is_shipping_dock :boolean          default(FALSE)
#  size_code        :string(24)
#  zone             :string(64)
#
