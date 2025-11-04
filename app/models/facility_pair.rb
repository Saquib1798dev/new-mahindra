class FacilityPair < CoordinatePair

  validates_presence_of :service_provider_id
  before_save           :fill_name

  def destination
    @destination ||= destination_facility
  end

  def origin
    @origin ||= origin_facility
  end

  def origin_facility_id
    c = origin_coordinate
    if c.present? && c.coordinatable_type == "Facility"
      c.coordinatable_id
    end
  end

  def origin_facility
    f_id = origin_facility_id
    service_provider.facilities.find(f_id) if f_id
  end

  def destination_facility_id
    c = destination_coordinate
    if c.present? && c.coordinatable_type == "Facility"
      c.coordinatable_id
    end
  end

  def destination_facility
    f_id = destination_facility_id
    service_provider.facilities.find(f_id) if f_id
  end

  def branch_arc 
    @branch_arc ||= arc
  end

  def primary_customer_origin_facility
    f_id = origin_facility_id
    Facility.find(f_id) if f_id
  end

  def primary_customer_destination_facility
    f_id = destination_facility_id
    Facility.find(f_id) if f_id
  end

  def compute_and_save_google_distance(company_id, origin_lat_long, desti_lat_long)
    company = Company.find company_id
    google_distance = company.google_api_distance(origin_lat_long, desti_lat_long)[0]
    update(google_distance: google_distance)
  end

  private

  def fill_name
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
