require 'httpclient'
require 'json'

class GoogleDirection
  @@uri = 'https://maps.googleapis.com/maps/api/directions/json'
  @@google_api_key = nil

  attr_accessor :origin, :destination, :waypoints 

   def initialize(origin=nil, destination=nil, waypoints=[],company_id=nil, optimizeWaypoints=true)
    @options = { query: {}}
    origin = origin.join(",") if origin.is_a?(Array)
    destination = destination.join(",") if destination.is_a?(Array)
    waypoints = waypoints.map { |w| w.is_a?(Array) ? w.join(",") : w }
    @options[:query][:origin] = origin if origin.present? 
    @options[:query][:destination] = destination if destination.present? 
    if waypoints.present? && optimizeWaypoints.in?([nil, true])
      @options[:query][:waypoints] = (["optimize:true"] + waypoints).join("|")
    elsif waypoints.present?
      @options[:query][:waypoints] = (["optimize:false"] + waypoints).join("|")
    end
    @options[:query][:key] = self.get_google_api_key(company_id)
  end

  def directions
    response = HTTPClient.get(@@uri, @options)
    parse_response(response.body)
  end

  def parse_response(response)
    parsed_response = JSON.parse(response)
    route_detail_hash = {}
    route_detail_hash[:status] = parsed_response["status"]
    route_detail_hash[:error_message] = parsed_response["error_message"] if parsed_response["error_message"].present?
    if parsed_response["status"] == "OK" && parsed_response["routes"].present?
      route_detail_array = []
      trip_distance     = 0
      trip_duration     = 0
      waypoint_distance = 0
      waypoints_length = parsed_response["routes"][0]["waypoint_order"].length
      parsed_response["routes"][0]["legs"].each_with_index do |route, index|
        waypoint_distance +=  route["distance"]["value"].to_f if waypoints_length <= index
        trip_distance += route["distance"]["value"].to_f
        trip_duration += route["duration"]["value"].to_f
        route_detail_array.push({distance_km:route["distance"]["text"],
                                 distance:route["distance"]["value"],
                                 duration:route["duration"]["value"],
                                 start_address:route["start_address"],
                                 end_address:route["end_address"]
                                 })
      end
      route_detail_hash[:waypoint_order] = parsed_response["routes"][0]["waypoint_order"]
      route_detail_hash[:total_trip_distances] = (trip_distance/1000.0)
      route_detail_hash[:total_trip_duration] = trip_duration
      route_detail_hash[:total_waypoint_distance] = (waypoint_distance/1000)
      route_detail_hash[:trip_details] = route_detail_array
    end
    route_detail_hash
  end

  def get_google_api_key(company_id=nil, client_side=false)
    return "AIzaSyDvJcE6f1Uu2PrN_V5sw65CxD8KMwCFTAU"
    GoogleDirection.get_google_api_key(company_id, client_side)
  end

  def self.get_google_api_key(company_id, client_side=false)
    if @@google_api_key.blank? && File.exist?(Rails.root.join("config","company_google_api_key.yml"))
      @@google_api_key = Rails.application.config.geo_keys_config.google.presence || YAML.load_file(Rails.root.join("config","company_google_api_key.yml")).presence || {}
    end
    return nil if @@google_api_key.blank? 
    # if @@google_api_key.blank? && File.exist?(Rails.root.join("config","gmaps_api_key.yml"))
    #     env = ENV['RAILS_ENV'] || Rails.env
    #     @@google_api_key = YAML.load_file(Rails.root.join("config","gmaps_api_key.yml"))[env]
    # end
    company_api_key = @@google_api_key.try(:[], company_id).presence || @@google_api_key.try(:[], "#{company_id}").presence || @@google_api_key
    api_key = client_side ?
                          (company_api_key.is_a?(Hash) ? company_api_key[:client_side] : company_api_key) :
                          (company_api_key.is_a?(Hash) ? company_api_key[:server_side] : company_api_key)
    api_key ||= company_api_key.try(:[], "default")
    api_key
  end

end
