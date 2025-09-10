class MultiDirectionCoder
  @@api_key_config = nil

    # This method will call one or more direction coder in the order specified
  def self.directions(origin=nil, destination=nil, waypoints=[],company_id=nil, optimizeWaypoints=true)
    provider_order = provider_order_for(company_id)

    provider_order.each do |provider|
      klass = direction_coder(provider)
      attempts = 0
      begin
        attempts += 1
        gd = klass.send :new, origin, destination, waypoints, company_id, optimizeWaypoints
        Rails.logger.info("MultiDirectionCoder ---------------> gd #{gd.inspect}")
        Rails.logger.info("MultiDirectionCoder ---------------> origin #{origin}")
        Rails.logger.info("MultiDirectionCoder ---------------> destination #{destination}")
        Rails.logger.info("MultiDirectionCoder ---------------> waypoints #{waypoints}")
        Rails.logger.info("MultiDirectionCoder ---------------> company_id #{company_id}")
        Rails.logger.info("MultiDirectionCoder ---------------> optimizeWaypoints #{optimizeWaypoints}")
        res = gd.send :directions
        Rails.logger.info("MultiDirectionCoder ---------------> Response #{res.inspect}")
        return res if res[:status] == "OK"
        raise "#{res[:error_message]}"
      rescue => e
        Rails.logger.error("An error has occurred during geocoding: #{e}\nProvider: #{provider}, attempt: #{attempts}")
        retry if attempts < 5   # 🔹 simple retry (max 3 attempts per provider)
      end
    end
    # If we get here, we failed completely.
    {}
  end

  def self.direction_coder(provider)
    class_name = "#{provider.to_s.camelize}Direction"
    class_name.constantize
  end

  def self.provider_order_for(company_id)
    if @@api_key_config.blank? && Rails.application.config.geo_keys_config.direction_providers.present?
      @@api_key_config = Rails.application.config.geo_keys_config.direction_providers
    end
    return [] if @@api_key_config.blank? 
    @@api_key_config.try(:[], company_id).presence || @@api_key_config.try(:[], "#{company_id}").presence || @@api_key_config.try(:[], "default")
  end

end
