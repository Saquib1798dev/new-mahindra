# == Schema Information
#
# Table name: vehicle_availabilities
#
#  id                       :integer          not null, primary key
#  service_provider_id      :integer
#  creator_company_id       :integer
#  vehicle_id               :integer
#  vehicle_number           :string(15)
#  truck_category_id        :integer
#  available_date           :datetime
#  expiry_date              :datetime
#  available_at_facility_id :string(255)
#  available_at_city        :string(50)
#  available_at_state       :string(50)
#  coordinate_id            :integer
#  driver_name              :string(50)
#  driver_mobile_number     :string(20)
#  lane_id                  :integer
#  current_location         :string(50)
#  status                   :string(15)
#  notes                    :string(255)
#  creator_id               :integer
#  updater_id               :integer
#  created_at               :datetime
#  updated_at               :datetime
#  country_code             :string(2)
#  checkin_time             :datetime
#  ref1                     :string(255)
#  ref2                     :string(255)
#  ref3                     :string(255)
#  ref4                     :string(255)
#  driver_license_number    :string(255)
#  model_number             :string(255)
#  tyre_number              :string(255)
#  ref5                     :string(255)
#  driver_id                :integer
#
# Indexes
#
#  index_vehicle_availabilities_on_status      (status)
#  index_vehicle_availabilities_on_vehicle_id  (vehicle_id)
#

module VehicleAvailabilitiesHelper
  def service_provider_contact(service_provider)
    service_provider.present? ? facility_contact(service_provider.primary_facility) : ""
  end

  def checkin_time_ago_in_words(vehicle_availability)
    vehicle_availability.try(:checked_in?) ? "#{time_ago_in_words(vehicle_availability.checkin_time)} ago" : ""
  end

  def waiting_for_approval_time_ago_in_words(vehicle_availability)
    vehicle_availability.try(:updated_at?) ? "#{time_ago_in_words(vehicle_availability.updated_at)} ago" : ""
  end

  def approved_time_ago_in_words(vehicle_availability)
    vehicle_availability.try(:updated_at?) ? "#{time_ago_in_words(vehicle_availability.updated_at)} ago" : ""
  end

  def rejected_time_ago_in_words(vehicle_availability)
    vehicle_availability.try(:updated_at?) ? "#{time_ago_in_words(vehicle_availability.updated_at)} ago" : ""
  end

  def status_along_with_time(vc)
    if vc.status == VehicleAvailability::SENT_FOR_APPROVAL
       waiting_time_in_words = waiting_for_approval_time_ago_in_words(vc)
       vc.status + " (#{waiting_time_in_words})"
    elsif vc.status == VehicleAvailability::APPROVED
       approved_time_in_words = approved_time_ago_in_words(vc)
       vc.status + " (#{approved_time_in_words})"
    else
       rejected_time_in_words = rejected_time_ago_in_words(vc)
       vc.status + " (#{rejected_time_in_words})"
    end
  end
end
