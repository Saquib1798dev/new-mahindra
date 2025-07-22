class ShipxGeoCoder

  class << self

    def geocode(_address, opts, company_id=nil)
      orig_google_api_key = Geokit::Geocoders::GoogleGeocoder.api_key
      orig_tomtom_api_key = Geokit::Geocoders::ShipxTomTomGeocoder.key
      if company_id.present?
        google_api_key = GoogleDirection.get_google_api_key(company_id)
        Geokit::Geocoders::GoogleGeocoder.api_key = google_api_key if google_api_key.present?
        tomtom_api_key = TomtomDirection.get_tomtom_api_key(company_id)
        Geokit::Geocoders::ShipxTomTomGeocoder.key = tomtom_api_key if tomtom_api_key.present?
      end
      Rails.logger.info("Inside start geocode create_or_update_coordinate :#{_address&.inspect}, #{opts&.inspect}, #{company_id&.inspect}, #{Time.now}")
      geo_codes = Geokit::Geocoders::MultiGeocoder.geocode(_address, opts)
      Rails.logger.info("Inside end geocode create_or_update_coordinate- :#{geo_codes&.inspect}, #{Time.now}")
      Geokit::Geocoders::GoogleGeocoder.api_key = orig_google_api_key
      Geokit::Geocoders::ShipxTomTomGeocoder.key = orig_tomtom_api_key
      geo_codes
    end

    def reverse_geocode(lat_lng_str, company_id=nil)
      orig_google_api_key = Geokit::Geocoders::GoogleGeocoder.api_key
      orig_tomtom_api_key = Geokit::Geocoders::ShipxTomTomGeocoder.key
      if company_id.present?
        google_api_key = GoogleDirection.get_google_api_key(company_id) 
        Geokit::Geocoders::GoogleGeocoder.api_key = google_api_key if google_api_key.present?
        tomtom_api_key = TomtomDirection.get_tomtom_api_key(company_id)
        Geokit::Geocoders::ShipxTomTomGeocoder.key = tomtom_api_key if tomtom_api_key.present?
      end
      geo_codes = Geokit::Geocoders::MultiGeocoder.reverse_geocode(lat_lng_str)
      Geokit::Geocoders::GoogleGeocoder.api_key = orig_google_api_key
      Geokit::Geocoders::ShipxTomTomGeocoder.key = orig_tomtom_api_key
      geo_codes
    end
  end
end