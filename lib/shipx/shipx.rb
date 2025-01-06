require 'geokit'
require 'shipx_geo_coder'
module ShipX
  MEAN_EARTH_RADIUS = 6371.0
  TOLERANCE_FOR_AVERAGE_DISTANCE_FOR_MULTI_GEO = 10.0

  class PointVector
    attr_reader :x, :y, :z

    def initialize(x,y,z)
      @x,@y,@z = x,y,z
    end

    def dot(another_point_vector)
      x * another_point_vector.x + y * another_point_vector.y + z * another_point_vector.z
    end

    def norm
      Math.sqrt(dot(self))
    end

    def cos_angle(another_point_vector)
      dot(another_point_vector)/( norm * another_point_vector.norm)
    end

    def angle(another_point_vector)
      # Math.acos(cos_angle(another_point_vector)) # giving us "out of range"
      # errors
      cos = cos_angle(another_point_vector)
      cos = 1.0 if cos > 1.0
      Math.acos(cos)
    end

    def angle_degress(another_point_vector)
      alpha = angle(another_point_vector)
      alpha = ShipX::round((alpha * 180/Math::PI),4)
    end

    def cross(another_point_vector)
      PointVector.new(
      y * another_point_vector.z - z * another_point_vector.y,
      z * another_point_vector.x - x * another_point_vector.z, 
      x * another_point_vector.y - y * another_point_vector.x)
    end

    def +(another_point_vector)
      x1,x2,x3 = x + another_point_vector.x, y+another_point_vector.y, z+ another_point_vector.z
      return PointVector.new(x1,x2,x3)
    end

    def *(scalar)
      return PointVector.new(x * scalar, y * scalar, z * scalar)
    end

    def -(another_point_vector) 
      self + (another_point_vector * -1) 
    end
  end
  
  
  class GeoVector < PointVector
    attr_reader :lat, :lng, :company_id

    def initialize(addr_hash, company_id=nil)
      begin
        @company_id = company_id
        _address = get_address_string_for(addr_hash)
        _lat = addr_hash[:lat]
        _lng = addr_hash[:lng]
        opts = get_options(addr_hash)
      
        if( _address.nil? && _lat.nil?) then
          raise Exception.new("Both Address and lat are null")
        end

        if _lat.present?
          load_self(_lat,_lng)
        else
          geocode = get_geocode(addr_hash, opts) || 
                      get_geocode_without_address1(addr_hash, opts) || 
                      get_geocode_for_pin(addr_hash, opts)

          if geocode.present? && geocode.lat.present? && geocode.lng.present?
            Rails.logger.info "######## geocoding: address #{_address.inspect} lat_lang:#{geocode.lat},#{geocode.lng} provider:#{geocode.provider}"
            load_self(geocode.lat,geocode.lng)
          else 
            Rails.logger.info "######## can't determine lat,lng for " + _address.inspect
            raise Exception.new("Cannot determine lat,lng")
          end
        end
      rescue Exception => e
        Rails.logger.info "Exception: #{e.message}"
        message = 
          Company.transtech.message_details.build(
          :subject => "Coordinate Error",
          :body => "Coordinate error happened for " + _address.inspect,
          :sender => User.shipx_admin,
          :recipient => Company.transtech.facilities.primary)
        message.save
      end
    end

    def load_self(lat,lng)
      @lat , @lng = ShipX::round(lat,7), ShipX::round(lng,7)

      lat_rad , lng_rad = lat * Math::PI / 180, lng * Math::PI / 180

      @x = (MEAN_EARTH_RADIUS * Math.cos(lat_rad) * Math.cos(lng_rad))
      @y = (MEAN_EARTH_RADIUS * Math.cos(lat_rad) * Math.sin(lng_rad))
      @z = (MEAN_EARTH_RADIUS * Math.sin(lat_rad))
    end

    def norm
      return MEAN_EARTH_RADIUS
    end

    def lat_delta(distance)
      delta(distance,norm)
    end
    
    def lng_delta(distance)
      lat_rad = lat * Math::PI / 180
      f = norm * Math.cos(lat_rad)
      delta(distance,f)
    end

    # gets list of cities and state matching the lat, lng
    def city_state_list
      coordinates = Coordinate.find_all_by_lat_and_lng(lat, lng) if lat.present? && lng.present?
      coordinates.present? ? coordinates.map { |x| [x.city, x.state] if x.city.present? && x.state.present?}.compact.uniq : []
    end

    protected
    def delta(distance,f)
      if distance && f
        # d = (Math.acos(1 -  ((distance * distance) / (2.0 * f * f)))).abs * 180.0 /Math::PI
        d = (distance / f ) * (180.0 /Math::PI)
        return d
      end
    end

    def get_options(addr_hash)
      Hash.new.tap do |hash|
        ccTLD = State.country_code_for(addr_hash[:state]).to_s.downcase # hack. may fail for gb
        hash[:bias] = ccTLD if ccTLD.present? # for google
        hash[:min_confidence] = '5' # 10 km radius for opencage
        hash[:email] = ShipxConfig::DEFAULT_EMAIL_SENDER_ID
        hash[:bounds] = "68,8,98,38" if hash[:bias] == "in"
        hash[:conuntry_set] = ccTLD.upcase if ccTLD.present? # for google
      end
    end

    def get_address_string_for(addr_hash)
      address_fields = [:address_line1, :address_line2, :address_line3, :city, :district, :state, :pin]
      address_fields.map { |field| addr_hash[field] }.select(&:present?).join(", ")
    end

    def address_lines_present?(addr_hash)
      address_lines = [:address_line1, :address_line2, :address_line3, :district]
      address_lines.map { |field| addr_hash[field] }.map(&:presence).compact.present?
    end

    def get_geocode(addr_hash, opts)
      _address = get_address_string_for(addr_hash)

#      Rails.logger.info "########## fetching coordinates for " + _address.inspect
#      geocodes = get_mapquest_geocode(_address, opts) 
#      geocode = approximate_geocode(geocodes)
#      if geocode.try(:lng).blank? && !address_lines_present?(addr_hash)
#        geocode = match_city_state(geocodes, addr_hash[:city] , addr_hash[:state])
#      end
      geocodes = ShipxGeoCoder.geocode(_address, opts, company_id) 
      geocodes = valid_geocodes(geocodes, opts)
      geocode = approximate_geocode(geocodes)
      if geocode.try(:lng).blank? && !address_lines_present?(addr_hash)
        geocode = match_city_state(geocodes, addr_hash[:city] , addr_hash[:state])
        geocode = geocodes.all.first if geocodes.present? && geocode.try(:lng).blank?
      end

      geocode.try(:lng).blank? ? nil : geocode
    end

    def get_geocode_without_address1(addr_hash, opts)
      return nil unless addr_hash[:address_line1].present?
      new_hash = addr_hash.reject { |k, v| k == :address_line1 }
      get_geocode(new_hash, opts)
    end

    def get_geocode_for_pin(addr_hash, opts)
      return nil unless address_lines_present?(addr_hash)
      new_hash = {city: addr_hash[:city], state: addr_hash[:state], pin: addr_hash[:pin]}
      get_geocode(new_hash, opts)
    end

    def valid_geocodes(geocodes, opts)
      geocodes.presence && country_check(geocodes, opts) #hack. sometime it is giving US address instead of throwing error in mapquest
    end

#    def get_mapquest_geocode(_address, opts)
#      return nil unless _address.present?
#      geocodes = Geokit::Geocoders::MapQuestGeocoder.geocode(_address) 
#      geocodes.presence && country_check(geocodes, opts) #hack. sometime it is giving US address instead of throwing error
#    end

    def country_check(geocodes, opts)
      return geocodes unless geocodes.try(:provider).try(:match, /map.*quest/) 
      re = Regexp.new("^#{opts[:bias]}$", true)
      return geocodes if geocodes.present? &&
                          geocodes.all.map(&:country_code).all? { |cc| cc.match(re) }
    end

    def approximate_geocode(geocodes)
      return nil if geocodes.blank? || geocodes.all.blank? 
      return geocodes.all.first if geocodes.all.length == 1

      shortest_average_distance = 0

      least_avg_distance = nil
      best_geocode = nil
      if geocodes.all.length == 2
        least_avg_distance = geocodes.all.first.distance_to(geocodes.all.last)
        best_geocode = geocodes.all.first
      else
        geocodes.all.each do |g|
          avg_distance = geocodes.all.inject(0.0){|sum, x| sum += g.distance_to(x); sum}/(geocodes.all.length - 1)
          if least_avg_distance.nil? || avg_distance < least_avg_distance
            least_avg_distance = avg_distance 
            best_geocode = g
          end
        end
      end
      Rails.logger.info("least average distance is #{least_avg_distance}")
      best_geocode if (least_avg_distance <= TOLERANCE_FOR_AVERAGE_DISTANCE_FOR_MULTI_GEO)
    end

    def match_city_state(geocodes, city, state)
      return nil if geocodes.try(:all).blank? || city.blank? || state.blank?
      geocodes.all.detect { |g| city.casecmp(g.city.to_s) == 0 && (state.casecmp(g.state.to_s) == 0 || state.casecmp(g.state_name.to_s) == 0) }
    end
  end
  
  class GeoArc 
    attr_reader :origin,:destination

    def initialize(origin,destination)
      raise Exception.new("Origin must be an instance of Geo Vector")  unless origin.kind_of?(GeoVector)
      raise Exception.new("Destination must be an instance of Geo Vector") unless destination.kind_of? GeoVector
      @origin,@destination = origin,destination
    end

    def length
      return nil unless origin.lat.present? && destination.lat.present?
      if @length.nil?
        @length = MEAN_EARTH_RADIUS * origin.angle(destination)
      end
      @length
    end
    alias distance length

    def min_road_length
      length
    end

    def max_road_length
      3 * length
    end


    def cos_angle(geo_arc)
      norm1 = origin.cross(destination)
      norm2 = geo_arc.origin.cross(geo_arc.destination)
      norm1.cos_angle(norm2)
    end

    def angle(geo_arc)
      Math.acos(cos_angle(geo_arc))
    end

    def angle_degrees(geo_arc)
      alpha = angle(geo_arc)
      alpha = ShipX::round( (alpha * 180/Math::PI) , 4)
    end


    def intersects?(geo_arc) 
      o1 = ShipX::GeoArc.new(origin , geo_arc.origin)
      o2 = ShipX::GeoArc.new(destination , geo_arc.destination)
      return (o1.cos_angle(o2) < 0) 
    end

    def distance_to_arc(geo_arc) 
      return distance_to_point(geo_arc.origin) + distance_to_point(geo_arc.destination)
    end
    def distance_to_point(vector) 
      v1 = vector - origin
      v2 = destination - origin 
      d  = (v1.cross(v2).norm()/v2.norm())
      return d 
    end
  end

  def self.round(a_float,num_decimals)
    if a_float
      factor = (10.0**num_decimals)
      ((a_float * factor) + 0.5).floor()/factor
    end
  end
  

  
  module Point
    require 'coordinate'
    def ensure_coordinate(coordinate_sym, addr_hash)
      coordinate_id_sym = (coordinate_sym.to_s + "_id").to_sym
      if value(coordinate_id_sym).nil? then
        lcoordinate = Coordinate.new()
        lcoordinate.load(addr_hash)
        lcoordinate.save!
        set coordinate_id_sym , lcoordinate.id
        set coordinate_sym , lcoordinate
      end
    end

    def value(method_name)
      ret = nil 
      if respond_to?(method_name) then
        ret = (send method_name)
      end
      return ret
    end
    
    def set(method_name,value)
      set_method = (method_name.to_s + "=").to_sym
      if respond_to?(set_method) then
        send set_method, value
      end
    end
  end

  module Constants 
    MAX_ALLOWED_DISTANCE_TO_LOAD_STOP_FROM_NEAREST_FACILITY = 150
    MAX_ALLOWED_DISTANCE_FOR_SHIPPER = 250
    MAX_ALLOWED_ANGLE_BETWEEN_LANE_AND_LOAD_SEGMENTS = ( 30.0 * Math::PI/180.0 ) # in Radians
    MAX_ALLOWED_ANGLE_FOR_DEVIATION = ( 30.0 * Math::PI/180.0 ) # in Radians

    MAX_ALLOWED_SIN_ANGLE_FOR_DEVIATION = Math.sin(MAX_ALLOWED_ANGLE_FOR_DEVIATION)
    MAX_ALLOWED_SIN_ANGLE_BETWEEN_LANE_AND_LOAD_SEGMENTS = Math.sin(MAX_ALLOWED_ANGLE_BETWEEN_LANE_AND_LOAD_SEGMENTS) 
    MIN_ALLOWED_COS_ANGLE_BETWEEN_LANE_AND_LOAD_SEGMENTS = Math.cos(MAX_ALLOWED_ANGLE_BETWEEN_LANE_AND_LOAD_SEGMENTS) 

    MAX_DEVIATION_PERCENT_FROM_LANE = 1.2

    WEIGHT_PERCENTAGE_REQUIRED_TO_BE_CONSIDERED_AS_FTL_REQUEST = 50
  end

  class ClusterGenerator 
    def cluster(cluster_points = [], stop_criteria = {:max_weight => 2000, :max_radius=>10} )
      @stop_criteria = {}
      @stop_criteria.merge!(stop_criteria)

      clusters = cluster_points.map do |cp| 
        @stop_criteria[:max_weight] = cp.weight if cp.weight > @stop_criteria[:max_weight]
        Cluster.new(cp) 
      end

      
      min_distance = 0;
      while (min_distance < @stop_criteria[:max_radius])
	      distances = {} 
        min_distance = Float::INFINITY
	      for i in 0..clusters.length-1 
	        distances[i]  ||= {} 
	        for j in (i+1)..clusters.length-1
	          if clusters[i].weight + clusters[j].weight <= stop_criteria[:max_weight] 
	            distances[i][j] = clusters[i].distance(clusters[j])
	            if (min_distance > distances[i][j])
	              min_distance = distances[i][j]
	              index_grown = i; 
	              index_destroyed = j ;
	            end
	          else 
	            distances[i][j] = Float::INFINITY
	          end
	        end
        end
        if (min_distance < @stop_criteria[:max_radius] ) 
          clusters[index_grown].merge(clusters[index_destroyed])
          clusters.delete_at(index_destroyed)
        end
      end
      clusters
    end
  end
  class ClusterPoint 
    def initialize(id,lat,lng,weight)
      @id = id;
      @weight = weight;
      @lat = lat;
      @lng = lng;
    end
    attr_reader :weight
    attr_reader :id
    def geo_vector
      @geo_vector ||= GeoVector.new({:lat=>@lat,:lng=>@lng})
    end

    def distance(point)
      return GeoArc.new(geo_vector,point.geo_vector).distance 
    end
  end

  class Cluster < ClusterPoint
    def initialize(cluster_point)
      @cpts = [] ;
      @lat = 0 ; 
      @lng = 0; 
      @weight = 0;
      add(cluster_point)
    end

    def points
      @cpts
    end

    def add(cluster_point) 
      @lat = (@lat * @cpts.length + cluster_point.geo_vector.lat)/(@cpts.length + 1)
      @lng = (@lng * @cpts.length + cluster_point.geo_vector.lng)/(@cpts.length + 1)
      @geo_vector = nil;
      @weight += cluster_point.weight
      @cpts << cluster_point
    end
    def merge(cluster)
      cluster.points.each {|p| add(p)}
    end

  end


end
