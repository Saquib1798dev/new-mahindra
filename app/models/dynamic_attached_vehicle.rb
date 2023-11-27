class DynamicAttachedVehicle < ActiveRecord::Base
	belongs_to  :service_provider
  belongs_to  :service_receiver, class_name: 'Company'
  belongs_to  :attached_vehicle
  belongs_to  :vehicle

  before_create :set_attached_vehicle_attrs

  validates_uniqueness_of :attached_on, scope: :vehicle_id
  validate      					:validate_vehicle, if: Proc.new { |dav| dav.vehicle_id_changed? }

  def vehicle_number
    vehicle.try(:registration_number)
  end

  private

  def validate_vehicle
    #errors.add(:vehicle_id, "Truck Category Mismatch") if vehicle.try(:truck_category_id) != attached_vehicle.try(:truck_category_id)
  end

  def set_attached_vehicle_attrs
  	return if attached_vehicle.blank?
  	self.service_provider_id = attached_vehicle.service_provider_id
  	self.service_receiver_id = attached_vehicle.service_receiver_id
  end

end

# == Schema Information
#
# Table name: dynamic_attached_vehicles
#
#  id                  :integer          not null, primary key
#  attached_vehicle_id :integer
#  vehicle_id          :integer
#  service_provider_id :integer
#  service_receiver_id :integer
#  attached_on         :date
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
# Indexes
#
#  index_dynamic_attached_vehicles_on_attached_vehicle_id  (attached_vehicle_id)
#
