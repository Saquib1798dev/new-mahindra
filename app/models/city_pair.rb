class CityPair < CoordinatePair
  validates_presence_of :service_provider_id
  before_save           :set_name
  validates_uniqueness_of   :destination_coordinate_id, scope: [:service_provider_id, :origin_coordinate_id], allow_blank: true, message: '^City pair already exists', on: :create

  accepts_nested_attributes_for :waypoint_mappings, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs[:id].blank? }

  acts_as_xapian texts: [:name, :origin_city_display_name, :destination_city_display_name, :waypoint_name_string]

  def self.waypoints_between_cities(company_ids, origin, destination)
    return [] unless company_ids.present? && origin.present? && destination.present? 
    waypoints_between_coordinates(company_ids, origin.coordinate, destination.coordinate)
  end

  def waypoint_name_string
    waypoint_names.join(" ")
  end

  def waypoint_names
    waypoint_mappings.map(&:name)
  end

  def destination
    @destination ||= destination_city
  end

  def origin
    @origin ||= origin_city
  end

  def origin_city_id
    origin_city.try(:id)
  end

  def origin_city
    origin_coordinate.try(:coordinatable)
  end

  def destination_city_id
    destination_city.try(:id)
  end

  def destination_city
    destination_coordinate.try(:coordinatable)
  end

  def origin_city_display_name
    origin_city.try(:show_name)
  end

  def destination_city_display_name
    destination_city.try(:show_name)
  end

  private

  def set_name
    self.name = origin_coordinate.try(:city) + " to " + destination_coordinate.try(:city)
  end
end

# == Schema Information
#
# Table name: coordinate_pairs
#
#  id                                         :integer          not null, primary key
#  name                                       :string(255)
#  service_provider_id                        :integer
#  origin_coordinate_id                       :integer
#  destination_coordinate_id                  :integer
#  created_at                                 :datetime
#  updated_at                                 :datetime
#  type                                       :string(20)
#  map_distance                               :decimal(12, 3)
#  origin_region_radius                       :integer
#  destination_region_radius                  :integer
#  should_consider_enroute_locations_old_flag :boolean          default(TRUE)
#  customer_contract_id                       :integer
#  creator_company_id                         :integer
#  enroute_location_type                      :string(30)
#  is_service_lane                            :boolean          default(TRUE)
#  is_operation_lane                          :boolean          default(TRUE)
#  any_location_in_origin_city                :boolean          default(FALSE)
#  any_location_in_origin_state               :boolean          default(FALSE)
#  any_location_in_destination_city           :boolean          default(FALSE)
#  any_location_in_destination_state          :boolean          default(FALSE)
#  is_contract_lane                           :boolean
#  is_pickup_lane                             :boolean
#  is_delivery_lane                           :boolean
#  is_line_haul_lane                          :boolean
#  is_outsourced_delivery_lane                :boolean          default(FALSE)
#  is_planner_lane                            :boolean          default(FALSE)
#  trip_level_billing                         :boolean          default(FALSE)
#  consider_permit_hold                       :string(1)
#  shipper_id                                 :integer
#  trip_settlement_required                   :boolean          default(FALSE)
#  origin_city                                :string(50)
#  origin_state                               :string(50)
#  destination_city                           :string(50)
#  destination_state                          :string(50)
#  lane_priority                              :string(32)
#  consider_draft_lr                          :string(255)      default("N")
#  is_round_trip                              :boolean
#  operate_from_pickup_location               :boolean          default(TRUE)
#  default_trip_service_id                    :integer
#  vehicle_request_only                       :boolean          default(FALSE)
#  consider_aggregate_stop_distance           :boolean          default(FALSE)
#  delivery_by_package_scan                   :boolean          default(FALSE)
#  is_generic_lane                            :boolean          default(FALSE)
#  recompute_transit_time_for_pick_branch     :boolean
#  recompute_transit_time_for_delivery_branch :boolean
#  is_feeder_lane                             :boolean
#  company_group_id                           :integer
#  is_seal_not_required                       :boolean          default(FALSE)
#  route_planning_status                      :string(255)
#  appointment_slot_id                        :integer
#  transit_points_extended                    :boolean
#  transit_time_extended                      :boolean
#
# Indexes
#
#  index_coordinate_pairs_on_customer_contract_id  (customer_contract_id)
#  index_coordinate_pairs_on_service_provider_id   (service_provider_id)
#
