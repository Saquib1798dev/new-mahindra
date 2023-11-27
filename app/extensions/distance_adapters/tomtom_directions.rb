require 'httpclient'
require 'json'

class TomtomDirection
  @@uri = 'https://api.tomtom.com/routing/1/calculateRoute/'
  @@tomtom_api_key = nil

  attr_accessor :origin, :destination, :waypoints 

   def initialize(origin=nil, destination=nil, waypoints=[],company_id=nil, optimizeWaypoints=true)
    @options = { query: {}}
    origin = origin.join(",") if origin.is_a?(Array)
    destination = destination.join(",") if destination.is_a?(Array)
    _waypoints = waypoints.map { |w| w.is_a?(Array) ? w.join(",") : w }.flatten.compact.join(':')
    @waypoints = [origin, _waypoints, destination].reject(&:blank?).join(':')
    @options[:query][:computeBestOrder] = true if optimizeWaypoints
    @options[:query][:key] = TomtomDirection.get_tomtom_api_key(company_id)
  end

  def directions
    response = HTTPClient.get(@@uri + @waypoints + '/json', @options)
    parse_response(response.body)
  end

  def parse_response(response)
    parsed_response = JSON.parse(response)
    route_detail_hash = {}
    route_detail_hash[:status] = "OK" if parsed_response["error"].blank?
    route_detail_hash[:error_message] = parsed_response["error"]["description"] if parsed_response["error"].present?
    if route_detail_hash[:status] == "OK" && parsed_response["routes"].present?
      route_detail_array = []
      trip_distance     = 0
      trip_duration     = 0
      waypoint_distance = 0
      waypoints_length = parsed_response.try(:[], "optimizedWaypoints").try(:length)
      parsed_response["routes"][0]["legs"].each_with_index do |route, index|
        waypoint_distance +=  route["summary"]["lengthInMeters"].to_f if waypoints_length <= index
        trip_distance += route["summary"]["lengthInMeters"].to_f
        trip_duration += route["summary"]["travelTimeInSeconds"].to_f
        route_detail_array.push({distance_km: route["summary"]["lengthInMeters"]&.to_f / 1000,
                                 distance: route["summary"]["lengthInMeters"],
                                 duration:route["summary"]["travelTimeInSeconds"],
                                 start_address:"",
                                 end_address:""
                                 })
      end
      route_detail_hash[:waypoint_order] = parsed_response["optimizedWaypoints"].try(:map) {|k| k["optimizedIndex"]}
      route_detail_hash[:total_trip_distances] = (trip_distance/1000.0)
      route_detail_hash[:total_trip_duration] = trip_duration
      route_detail_hash[:total_waypoint_distance] = (waypoint_distance/1000)
      route_detail_hash[:trip_details] = route_detail_array
    end
    route_detail_hash
  end

  def self.get_tomtom_api_key(company_id)
    if @@tomtom_api_key.blank? && Rails.application.config.geo_keys_config.tomtom.present?
      @@tomtom_api_key = Rails.application.config.geo_keys_config.tomtom
    end
    return nil if @@tomtom_api_key.blank? 
    company_api_key = @@tomtom_api_key.try(:[], company_id).presence || @@tomtom_api_key.try(:[], "#{company_id}").presence || @@tomtom_api_key.try(:[], "default")
  end

end
