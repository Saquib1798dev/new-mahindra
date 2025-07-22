class FuelPriceOld
	D_URL   = "https://newsrain-petrol-diesel-prices-india-v1.p.rapidapi.com/capitals"
	API_KEY = "N9LqfXWJqEmsh7vPgOvhCwF4mXcdp1SIjhtjsngsw7FS6faP92"
	GR_URL  = "https://www.goodreturns.in/"
	DS_URL  = "https://www.drivespark.com/"

	class << self
		def record_fuel_price_offline
			if SidekiqWorker.is_worker_active?(RecordFuelPriceWorker)
				Rails.logger.info("FuelPriceOld---record_fuel_price_offline---RecordFuelPriceWorker---")
				RecordFuelPriceWorker.perform_async(self.id)
			else
				Rails.logger.info("FuelPriceOld---record_fuel_price_offline---DelayedJob---)")
				self.send_later(:record_fuel_price)
			end
		end

		def record_fuel_price
			get_diesel_price
			get_cng_price
			get_autogas_price
		end

		def record_avg_fuel_price_offline
			if SidekiqWorker.is_worker_active?(RecordAvgFuelPriceWorker)
				Rails.logger.info("FuelPriceOld---record_avg_fuel_price_offline---RecordAvgFuelPriceWorker---")
				RecordAvgFuelPriceWorker.perform_async(self.id)
			else
				Rails.logger.info("FuelPriceOld---record_avg_fuel_price_offline---DelayedJob---)")
				self.send_later(:record_avg_fuel_price)
			end
		end

		def record_avg_fuel_price
			record_multi_loc_avg_price(FuelCharge::DIESEL)
			record_multi_loc_avg_price(FuelCharge::CNG)
			record_multi_loc_avg_price(FuelCharge::AUTOGAS)
		end

		# Record Diesel Price Start

		def get_diesel_price
			# res = HttpSender.new(D_URL, true).get({'Accept' => 'application/json', 'X-Mashape-Key' => API_KEY})
			# raise ShipxException.new("Fuel Price: Unable to get data. code: #{res.try(:code)} body: #{res.try(:body)}", self) if (res.present? && raise_exception?(res)) || res.blank? || res.body.blank?
			data = ActiveSupport::JSON.decode({date: Date.today, cities: [{"shipx": 500}]}.to_json) #To disable API
			validate_diesel_data(data)
			record_diesel_price(data)
		end

		def record_diesel_price(body)
			data = body["cities"].map{|_h| [_h["city"].try(:downcase), _h["diesel"].to_f]}.to_h
			body["cities"].map{|_h| data[_h["state"].try(:downcase)] = _h["diesel"].to_f}
			Rails.logger.info("Fuel Price: Locations count #{valid_locations.size}")
			record_price(FuelCharge::DIESEL, valid_locations, data, Time.zone.parse(body['date']))
		end

		# Record Diesel Price End

		# Record CNG Price Start

		def get_cng_price
			res = HttpSender.new(GR_URL + "cng-price.html").get()
			raise ShipxException.new("CNG Price: Unable to get data. code: #{res.try(:code)} body: #{res.try(:body)}", self) if (res.present? && raise_exception?(res, FuelCharge::CNG)) || res.blank? || res.body.blank?
			success_msg = Nokogiri::XML(res.body)
			data = success_msg.present? ? Hash.from_xml(success_msg.xpath("//div[@class='gold_silver_table']/table").to_xml).try(:[], "table").try(:[], "tr") : {}
			data = data.present? ? data[1..-1].map{|_rec| [_rec["td"].to_a.first["a"], _rec["td"][1].match(/[.\d]+/).try(:[], 0).to_f]}.to_h : {}
			raise ShipxException.new("CNG Price: Invalid Response", self) if data.blank?
			record_price(FuelCharge::CNG, valid_locations, data)
		end

		# Record CNG Price End

		# Record AutoGas Price Start

		def get_autogas_price
			res = HttpSender.new(GR_URL + "autogas-price.html").get()
			raise ShipxException.new("AutoGas Price: Unable to get States list. code: #{res.try(:code)} body: #{res.try(:body)}", self) if (res.present? && raise_exception?(res, FuelCharge::AUTOGAS)) || res.blank? || res.body.blank?
			success_msg = Nokogiri::XML(res.body)
			states = success_msg.present? ? success_msg.xpath("//select[@id='search_fuel_states']/option").to_a.map{|_e| [_e.text, _e["value"]] if _e["value"].present?}.compact.to_h : {}
			raise ShipxException.new("AutoGas Price: Invalid State Response", self) if states.blank?
			data = get_state_wise_autogas_price(states)
			raise ShipxException.new("AutoGas Price: Invalid Response", self) if data.blank?
			record_price(FuelCharge::AUTOGAS, valid_locations, data)
		end

		def get_state_wise_autogas_price(states)
			data = {}
			states.each do |_name, _id|
				res = HttpSender.new(GR_URL + "autogas-price-in-" + _id + '.html').get()
				raise ShipxException.new("AutoGas Price: Unable to get data. code: #{res.try(:code)} body: #{res.try(:body)}", self) if (res.present? && raise_exception?(res, FuelCharge::CNG)) || res.blank? || res.body.blank?
				success_msg = Nokogiri::XML(res.body)
				success_msg = success_msg.present? ? Hash.from_xml(success_msg.xpath("//div[@class='gold_silver_table']/table").to_xml).try(:[], "table").try(:[], "tr") : {}
				success_msg[1..-1].map{|_rec| data[_rec["td"].to_a.first["a"]] = _rec["td"][1].match(/[.\d]+/).try(:[], 0).to_f} if success_msg.present?
				raise ShipxException.new("AutoGas Price: Invalid Response for #{_name}", self) if success_msg.blank?
			end
			return data
		end

		# Record AutoGas Price End

		def record_price(_type=FuelCharge::DIESEL, _valid_locations=valid_locations, data={}, datetime=Time.now)
			return if data.blank?
			fuel_charges = FuelCharge.where("fuel_type = ? AND recorded_date BETWEEN ? and ?", _type, datetime.beginning_of_day, datetime.end_of_day).all
			_valid_locations.each do |loc_id, loc_name|
				if fuel_charges.blank? || fuel_charges.detect{|fu| fu.fuel_location_id == loc_id}.blank?
					today_fuel = data[loc_name].to_f
					today_fuel = get_alternate_way_fuel_price_for(_type, loc_name) if today_fuel <= 0
          FuelCharge.create(fuel_location_id: loc_id, base_fuel_price: today_fuel.to_f.round(2), recorded_date: Time.now, fuel_type: _type, fuel_location_type: FuelLocation::FUEL_LOCATION_SINGLE) if today_fuel.to_f > 0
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

		def get_alternate_way_fuel_price_for(_type, city)
			str = _type.downcase + "-price-in-" + city.downcase
			price = alternate_way_fuel_price(GR_URL + str + '.html', _type)
			price = alternate_way_fuel_price(DS_URL + str + '/', _type) if price.to_f <= 0
			price
		end

		def alternate_way_fuel_price(_url, _type)
			res = HttpSender.new(_url, true).get()
			Rails.logger.info("Fuel Price: Unable to get data for #{_url}. code: #{res.try(:code)}") if (res.present? && raise_exception?(res, _type)) || res.blank? || res.body.blank?
			return extract_the_price(res.body, _type)
		end

		def extract_the_price(_body, _type)
			success_msg = Nokogiri::XML(_body)
			measure = (_type == FuelCharge::DIESEL ? "Ltr" : "Kg")
    	return success_msg.present? ? success_msg.xpath("//title").text[/Rs. (.*?)\/#{measure}/m, 1].to_f : 0.0
		end

		def valid_locations
			return @valid_locations if @valid_locations.present?
			_loc = CategoryCode.where(category: 'FuelLocation').all.uniq(&:name)
			@valid_locations = _loc.map{|cc| [cc.id, cc.name.try(:downcase)]}.compact.uniq.to_h
		end


		def validate_diesel_data(data)				
			datetime = Time.zone.parse(data['date'])
			Rails.logger.info("Fuel Price: Date #{datetime}")
			Rails.logger.info("Fuel Price: Cities count #{data["cities"].to_a.size}")
			raise ShipxException.new("Fuel Price: Invalid Response #{data}", self) if data["cities"].blank? || datetime.blank? || datetime.to_date < Date.today
			true
		end

		def raise_exception?(res, _type=FuelCharge::DIESEL)
			Rails.logger.info("#{_type} Price: Response. code: #{res.try(:code)} body: #{res.try(:body)}")
	    (!["200", "201"].include?(res.try(:code).try(:to_s).try(:strip)) || res.try(:body).blank?) ? true : false
	  end
	end
end
