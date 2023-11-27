class CoordinatePair < ActiveRecord::Base
  belongs_to            :service_provider
  belongs_to            :shipper
  belongs_to            :origin_coordinate,       :class_name => 'Coordinate'
  belongs_to            :destination_coordinate,  :class_name => 'Coordinate'
  has_many              :waypoint_mappings

  attr_accessor         :coordinatable_str,         :facility_name

  validates_presence_of :origin_coordinate_id, :destination_coordinate_id
  validate              :validate_shipper_id

  def self.waypoints_between_coordinates(company_ids, origin, destination)
    return [] unless origin.present? && destination.present?
    company_ids = (company_ids.presence || []) + [Transtech.tt.id]
    pairs = where(service_provider_id: company_ids.compact, origin_coordinate_id: origin.id, destination_coordinate_id: destination.id)
    best = pairs.sort_by { |cp| company_ids.index(cp.service_provider_id) }.first
    best.try(:waypoints).presence || []
  end

  def origin_latlng
    if origin_coordinate.present? && origin_coordinate.latlng.blank?
      origin_coordinate.ensure_geocode
    end

    origin_coordinate.try(:latlng)
  end

  def destination_latlng
    if destination_coordinate.present? && destination_coordinate.latlng.blank?
      destination_coordinate.ensure_geocode
    end

    destination_coordinate.try(:latlng)
  end

  def arc 
    return @arc if @arc.present?
    return nil unless origin_coordinate.try(:geo_vector).present? && 
                        destination_coordinate.try(:geo_vector).present?
    @arc = ShipX::GeoArc.new(origin_coordinate.geo_vector, destination_coordinate.geo_vector)
  end

  def distance
    @distance = map_distance.present? && map_distance.to_f > 0.0 ? map_distance : arc.try(:length).to_f
  end

  def xapian_destroy
    return if id.blank?
    lane = Lane.new
    lane.id = id
    lane.xapian_destroy
  end

  def waypoints
    waypoint_mappings.sort_by(&:time_from_origin)
  end

  protected
 
  # TODO Consider moving this method to GeoVector
  def distance_between(origin_vector, destination_vector)
    ShipX::GeoArc.new(origin_vector, destination_vector).length.to_f
  end

  def validate_shipper_id
    if self.shipper_id.present? && self.service_provider.try(:primary_customer_ids).to_a.include?(self.shipper_id)
      errors.add(:base, 'Customer only applicable for Operation/Service Lane') if (self.is_contract_lane? && 
                                                                                   !self.is_operation_lane? && !self.is_service_lane?) 
    end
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
