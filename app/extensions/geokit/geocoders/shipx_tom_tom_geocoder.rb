module Geokit
  module Geocoders
    # TomTom geocoder implementation.  Requires the Geokit::Geocoders::TomTomGeocoder:key
    # variable to contain a TomTom API key.  Conforms to the interface set by the Geocoder class.
    class ShipxTomTomGeocoder < Geocoder
      config :key
      self.secure = true

      private

      # Template method which does the reverse-geocode lookup.
      def self.do_reverse_geocode(latlng, opts={})
        latlng = LatLng.normalize(latlng)
        latlng_str = "#{latlng.lat},#{latlng.lng}"
        url = "#{protocol}://api.tomtom.com/search/2/reverseGeocode/#{Geokit::Inflector.url_escape(latlng_str)}.json?key=#{key}#{opts_str(:reverse, opts)}"
        process :json, url, action: :reverse
      end

      # Template method which does the geocode lookup.
      def self.do_geocode(address, opts={})
        address_str = address.is_a?(GeoLoc) ? address.to_geocodeable_s : address
        url = "#{protocol}://api.tomtom.com/search/2/geocode/#{Geokit::Inflector.url_escape(address_str)}.json?key=#{key}#{opts_str(:geocode, opts)}"
        process :json, url, action: :geocode
      end

      def self.opts_str(type, opts={})
        String.new.tap do |str|
          if type == :geocode
            countries = opts[:country_set].present? ? opts[:country_set].to_s : "IN"
            str << "&typeahead=false&limit=10&countrySet=#{countries}"
          else
            str << "&spatialKeys=false&returnSpeedLimit=false&returnRoadUse=false&allowFreeformNewLine=false&returnMatchType=true"
          end
        end
      end

      def self.parse_json(results, *args)
        if args.present? && args.first.is_a?(Hash) && args.first[:action].to_s == "reverse"
          parse_reverse_geocode_json(results)
        else
          parse_geocode_json(results)
        end
      end

      def self.parse_geocode_json(results, *args)
        return GeoLoc.new unless results.is_a?(Hash) && results['results'].present?
        loc = nil
        results['results'].each do |result|
          extracted_geoloc = extract_geoloc(result)
          next if extracted_geoloc.lat.blank? || extracted_geoloc.lng.blank?
          if loc.nil?
            loc = extracted_geoloc
          else
            loc.all.push(extracted_geoloc)
          end
        end
        loc
      end

      def self.extract_geoloc(result_json)
        loc = new_loc
        return loc unless result_json.is_a?(Hash)
        set_lat_lng(result_json['position'], loc)
        set_address_components(result_json['address'], loc)
        set_precision(result_json['type'], loc)
        loc.success = true
        loc
      end

      def self.set_lat_lng(position_json, loc)
        return loc unless position_json.is_a?(Hash)
        loc.lat = position_json['lat']
        loc.lng = position_json['lon']
        loc
      end

      def self.set_address_components(address_json, loc)
        return loc unless address_json.is_a?(Hash)
        loc.formatted_address  = address_json['freeformAddress'].to_s.empty? ? nil : address_json['freeformAddress']
        loc.street_address     = address_json['streetName']
        loc.city               = address_json['municipality']
        loc.state              = address_json['countrySubdivision']
        loc.state_name         = address_json['countrySubdivision']
        loc.zip                = address_json['postalCode']
        loc.country_code       = address_json['countryCode']
        loc.country            = address_json['country']
      end

      ACCURACY_MAP = {
        "point address" => 7,
        "addresspoint" => 7,
        "cross street" => 6,
        "address range" => 6,
        "housenumberrange" => 6,
        "street" => 5,
        "geography" => 3
      }


      def self.set_precision(type, loc)
        loc.precision = type
        loc.accuracy = ACCURACY_MAP[type.to_s.downcase]
      end

      def self.parse_reverse_geocode_json(results, *args)
        return GeoLoc.new unless results.is_a?(Hash) && results['addresses'].present?
        loc = nil
        results['addresses'].each do |address|
          next unless address.is_a?(Hash) && address['address'].present?
          extracted_geoloc = new_loc
          extracted_geoloc.success = true
          set_address_components(address['address'], extracted_geoloc)
          set_precision(address['matchType'], extracted_geoloc)
          if loc.nil?
            loc = extracted_geoloc
          else
            loc.all.push(extracted_geoloc)
          end
        end
        loc
      end
    end
  end
end
