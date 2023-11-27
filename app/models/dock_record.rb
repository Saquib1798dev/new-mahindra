class DockRecord < ActiveRecord::Base
  attr_accessor :vehicle_number
  belongs_to :manifest,          :foreign_key => :trip_id
  belongs_to :vehicle,           :foreign_key => :vehicle_id
  belongs_to :location,          :foreign_key => :location_id
  belongs_to :facility,          :foreign_key => :facility_id

  validate               :uniqueness_of_vehicle_on_dock_record
  validate               :record_dock_in_only_if_trip_dispatched_from_previous_stop
  validates_presence_of  :trip_id, :vehicle_id, :location_id

  DOCK_IN  = "Dock In"
  DOCK_OUT = "Dock Out"


  def uniqueness_of_vehicle_on_dock_record
    if status == DOCK_IN
     dc = DockRecord.where(:status => DOCK_IN, :location_id => location_id, :facility_id => facility_id).first
     errors.add(:base, "Dock #{location.name} is already assigned to vehicle #{dc.vehicle_number}.") if dc.present?

     dc = DockRecord.where(:status => DOCK_IN, :facility_id => facility_id, :vehicle_id => vehicle_id).first
     errors.add(:base, "Vehicle #{vehicle_number} is already assigned to Dock #{dc.location.name}.") if dc.present?

    if facility.try(:manual_gate_check_in_mandatory?)
     va = VehicleAvailability.where(:status => [VehicleAvailability::AVAILABLE, VehicleAvailability::GATE_CHECK_IN_ALLOWED, VehicleAvailability::BOOKED], :vehicle_id => vehicle_id, available_at_facility_id: facility_id)
     errors.add(:base, "Gate check in not recorded for #{vehicle_number}.") unless va.present?
    end
    end
  end

  def record_dock_in_only_if_trip_dispatched_from_previous_stop
    return unless status == DOCK_IN
    return unless manifest.present?

    curr_docked_in_stop = manifest.visible_planned_stops.where('(dispatch_pending = ? OR unload_pending = ?) AND service_provider_facility_id = ?', true, true,  facility_id).sort_by(&:sequence).first
    unless curr_docked_in_stop.present?
      errors.add(:base, "#{manifest.number} is not dispatched from previous stops.")
    end
  end

  def vehicle_number
    vehicle.try(:registration_number)
  end

  def dock_number
    location&.name
  end
end

# == Schema Information
#
# Table name: dock_records
#
#  id          :integer          not null, primary key
#  facility_id :integer
#  location_id :integer
#  trip_id     :integer
#  vehicle_id  :integer
#  status      :string(255)
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
