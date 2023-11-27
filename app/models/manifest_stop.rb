class ManifestStop < ActiveRecord::Base
  PICKUP        = 'pickup'
  DROP          = 'drop'
  belongs_to    :manifest
  belongs_to    :facility
  acts_as_list  :scope => :manifest, :column => 'stop_sequence'
  belongs_to    :transport_order

  def pickup?
    stop_type == PICKUP
  end

  def drop?
    stop_type == DROP
  end

  def latlng
    return [nil, nil] if lat.blank? || lng.blank?
    [lat.to_f, lng.to_f]
  end

  def area_and_city
    stop_area
  end

  def coordinate
    @coordinate ||= lat.present? && lng.present? ? Coordinate.new(lat: lat, lng: lng) : facility.try(:coordinate)
  end

  def match_by_id?(lr)
    lr.present? && transport_order_id == lr.id
  end

  def match_by_pickup_area?(lr)
    lr.present? && transport_order_id.nil? &&
      stop_area == lr.area_and_city(:consignor) &&
      stop_company == lr.consignor_company_name
  end

  def match_by_drop_area?(lr)
    lr.present? && transport_order_id.nil? &&
      stop_area == lr.area_and_city(:consignee) &&
      stop_company == lr.consignee_company_name
  end

  def distance_in_kms
    d = (self.distance.to_f / 1000.0).to_i
    "#{d} Kms"
  end

  def expected_to_reach_at
    time = manifest.try(:dispatch_time).presence || manifest.try(:manifest_date).presence || Time.current
    Time.at(time.to_f + self.duration.to_f)
  end

  def distance_to_next_stop
    _next_stop = ManifestStop.where(manifest_id: manifest_id).where("stop_sequence > ?" , stop_sequence).order(:stop_sequence).first
    return 0 if _next_stop.blank?
    
    source_lat = facility.try(:lat)
    source_lng = facility.try(:lng)
    destination_lat = _next_stop.try(:lat)
    destination_lng = _next_stop.try(:lng)

    if source_lat.present? && source_lng.present? &&  destination_lat.present? && destination_lng.present?
      source_loc = ShipX::GeoVector.new({lat: source_lat, lng: source_lng})
      destination_loc = ShipX::GeoVector.new({lat: destination_lat, lng: destination_lng})
      distance = ShipX::GeoArc.new(source_loc, destination_loc).length.to_f.round(4)
    else
      nil
    end
  end

end

# == Schema Information
#
# Table name: manifest_stops
#
#  id                          :integer          not null, primary key
#  manifest_id                 :integer
#  stop_sequence               :integer
#  stop_type                   :string(10)
#  stop_area                   :string(305)
#  stop_company                :string(305)
#  number_of_consignments      :integer
#  transport_order_id          :integer
#  distance                    :float            default(0.0)
#  duration                    :float            default(0.0)
#  facility_id                 :integer
#  lat                         :decimal(10, 8)
#  lng                         :decimal(10, 8)
#  is_predefined_stop          :boolean          default(FALSE)
#  vehicle_reached_eta         :datetime
#  vehicle_left_eta            :datetime
#  vehicle_reached_actual_time :datetime
#  vehicle_left_actual_time    :datetime
#  is_skipped                  :boolean
#
# Indexes
#
#  index_manifest_stops_on_manifest_id  (manifest_id)
#
