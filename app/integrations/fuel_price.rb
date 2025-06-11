class FuelPrice
	D_URL   = "https://daily-fuel-prices-update-india.p.rapidapi.com/car/v2/fuel/prices"
	C_URL   = "https://daily-fuel-prices-update-india.p.rapidapi.com/car/v2/fuel/cities"
	#API_KEY = "4Qi5px7Q7EmshkaPEQ9jZ9hjjMhpp1NwgzBjsnLcEazMJeQY5O"

	class << self
		def record_fuel_price_offline
			return if fuel_api_key.blank?
			if SidekiqWorker.is_worker_active?(RecordFuelPriceWorker)
				Rails.logger.info("FuelPrice---record_fuel_price_offline---RecordFuelPriceWorker---")
				RecordFuelPriceWorker.perform_async(self.id)
			else
				Rails.logger.info("FuelPrice---record_fuel_price_offline---DelayedJob---)")
				self.send_later(:record_fuel_price)
			end
		end

		def fuel_api_key
      @fuel_api_key ||= Rails.application.config.fuel_api_key
    end

		def record_fuel_price
			return if fuel_api_key.blank?
			record_price
		end

		def record_avg_fuel_price_offline
			return if fuel_api_key.blank?
			if SidekiqWorker.is_worker_active?(RecordAvgFuelPriceWorker)
				Rails.logger.info("FuelPrice---record_avg_fuel_price_offline---RecordAvgFuelPriceWorker---")
				RecordAvgFuelPriceWorker.perform_async(self.id)
			else
				Rails.logger.info("FuelPrice---record_avg_fuel_price_offline---DelayedJob---)")
				self.send_later(:record_avg_fuel_price)
			end
		end

		def record_avg_fuel_price
			return if fuel_api_key.blank?
			record_multi_loc_avg_price(FuelCharge::DIESEL)
		end

		# Record Diesel Price Start

		def get_price_data(city)
			_id = fuel_api_locations.detect{|k| k[city]}.to_h.values.first
			return if _id.blank?
			res = HttpSender.new(D_URL + "?cityId=" + _id, true).get({'Accept' => 'application/json', 'X-Mashape-Key' => API_KEY})
			data = ActiveSupport::JSON.decode(res.body).try(:[], "data").try(:[], "fuelPrice")
			validate_diesel_data(data)
			data
		end

		# Record Diesel Price End

		def record_price
			datetime = Time.now
			fuel_charges = FuelCharge.where("recorded_date BETWEEN ? and ?", datetime.beginning_of_day, datetime.end_of_day).all
			valid_locations.each do |loc_id, loc_name|
				data = get_price_data(loc_name)
				next if data.blank?
				[FuelCharge::DIESEL, FuelCharge::CNG].each do |_type|
					if fuel_charges.blank? || fuel_charges.detect{|fu| fu.fuel_location_id == loc_id && fu.fuel_type == _type}.blank?
						today_fuel = (_type == FuelCharge::CNG ? data["cngPrice"].to_f : data["diesel"].to_f)
          	FuelCharge.create(fuel_location_id: loc_id, base_fuel_price: today_fuel.to_f.round(2), recorded_date: Time.now, fuel_type: _type, fuel_location_type: FuelLocation::FUEL_LOCATION_SINGLE) if today_fuel.to_f > 0
        	end
				end
			end
		end

    def record_multi_loc_avg_price(_type, datetime=nil)
      datetime = Time.current unless datetime.respond_to?(:beginning_of_day)
      multiple_fuel_locations = FuelLocation.all

      existing = FuelCharge.where(fuel_type: _type).
                            where(fuel_location_id: multiple_fuel_locations.map(&:id)).
                            where(fuel_location_type: FuelLocation::FUEL_LOCATION_MULTIPLE).
                            where("recorded_date BETWEEN ? and ?", datetime.beginning_of_day, datetime.end_of_day).
                            group(:fuel_location_id).
                            count

      multiple_fuel_locations.each do |fl|
        begin
          next if existing[fl.id].present?

          component_loc_ids = fl.fuel_location_details.pluck(:location_id)
          next if component_loc_ids.blank?

          component_prices  = FuelCharge.where(fuel_type: _type).
                                         where(fuel_location_type: FuelLocation::FUEL_LOCATION_SINGLE).
                                         where(fuel_location_id: component_loc_ids).
                                         where("recorded_date BETWEEN ? and ?",  datetime.beginning_of_day, datetime.end_of_day).
                                         all

          missing_locs = component_prices.map(&:fuel_location_id).uniq - component_loc_ids
          raise ShipxException.new("Multi City location #{fl.name}: Missing Fuel Price for locations -- #{missing_locs}", self) if missing_locs.present?

          avg_base_fuel_price = component_prices.map(&:base_fuel_price).map(&:to_f).sum / component_prices.size
          raise ShipxException.new("Multi City location #{fl.name}: average price is zero. skipping", self) if avg_base_fuel_price <= 0

          FuelCharge.create!(fuel_type: _type,
                             fuel_location_id: fl.id,
                             fuel_location_type: FuelLocation::FUEL_LOCATION_MULTIPLE,
                             base_fuel_price: avg_base_fuel_price.to_f.round(2),
                             recorded_date: datetime)
        rescue => e
          p e # skipping exceptions for now
        end
      end
    end

    def fuel_api_locations
    	return @fuel_api_locations if @fuel_api_locations.present?
    	get_fuel_api_location if ActiveRecord::Base.cache_read('fuel_api_locations', 2).blank?
    	@fuel_api_locations = ActiveRecord::Base.cache_read('fuel_api_locations', 2)
    end

    def get_fuel_api_location
    	res = HttpSender.new(C_URL, true).get({'Accept' => 'application/json', 'X-Mashape-Key' => API_KEY})
    	Rails.logger.info("Fuel Price: Unable to get cities data for #{C_URL}. code: #{res.try(:code)}") if (res.present? && raise_exception?(res)) || res.blank? || res.body.blank?
    	data = ActiveSupport::JSON.decode(res.body)
    	data = data["data"].map{|k| {k["name"].try(:downcase) => k["id"]}}
    	ActiveRecord::Base.cache_write(3.months.to_i, 'fuel_api_locations', 2, data)
    end

		def valid_locations
			return @valid_locations if @valid_locations.present?
			_loc = CategoryCode.where(category: 'FuelLocation').all.uniq(&:name)
			@valid_locations = _loc.map{|cc| [cc.id, cc.name.try(:downcase)]}.compact.uniq.to_h
		end


		def validate_diesel_data(data)				
			datetime = Time.zone.parse(data['date'])
			Rails.logger.info("Fuel Price: city_id #{data["cityId"]} | Date #{datetime}")
			raise ShipxException.new("Fuel Price: Invalid Response #{data}", self) if data["cityId"].blank? || datetime.blank? || datetime.to_date < Date.today
			true
		end

		def raise_exception?(res, _type=FuelCharge::DIESEL)
			Rails.logger.info("#{_type} Price: Response. code: #{res.try(:code)} body: #{res.try(:body)}")
	    (!["200", "201"].include?(res.try(:code).try(:to_s).try(:strip)) || res.try(:body).blank?) ? true : false
	  end
	end
end
