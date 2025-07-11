require 'logger'
require 'csv'
require 'httparty'
### event = 5525108
class SangtiIntegration
	Rails.logger.info("Sangti start time: #{Time.current}")
	attr_accessor :sangti_params

  def sangti_params
  	Rails.logger.info "Sangti: sangti_params method"
    return @sangti_params if @sangti_params
      begin
        _params = YAML.load_file('app/custom_extensions/sangti_integration_params.yml')
      rescue
        puts("########## Unable to load Sangti integration config (SANGTI PARAMS)")
        Rails.logger.info("########## Unable to load SANGTI integration (SANGTI-PARAMS) config")
        _params = Hash.new
      end
    @sangti_params = _params
  end

	def push_lr_data_to_sangti(event)
	  begin
	    Rails.logger.info "Sangti: event: #{event.inspect}"
	    event = event.presence
	    return unless event # Exit early if event is nil
	    lr = event.eventable
	    return unless lr # Exit early if lr is nil
      ### map customer industory
      @customer_industry = map_customer_industry(lr)
      ### Set orig_address
      @orig_address = set_origin_address(lr)
      ### Set Dest address
      @dest_address = set_destination_address(lr)
      ## Set totao item count
      @items_count = set_total_item_count(lr)
      ### set vehicle code
      @vehicle_code = set_vehicle_code(lr)
      # For trip timestamp
      @trip_timestamp = set_trip_timestamp(lr)
      ### for shipment weight
      @shipment_weight = set_shipment_weight(lr)
      ## set trip_weight_value
      @trip_weight_value = set_trip_weight_value(lr)
      ## Set Service type
      @service_type = set_service_type(lr)
      ### Set payload_capacity_weight_value
      @payload_capacity_weight_value = set_payload_capacity_weight_value(lr)
      ### Set customer_items_count
      @customer_items_count = lr.try(:lr_contents).map{|i| i.units }.inject(:+).to_i
      ### Set vehicle_fuel_type
      @vehicle_fuel_type = set_vehicle_fuel_type(lr)
      ### Creating json
      Rails.logger.info("Currently LR: #{lr.number} in processing")
      @json_data = map_json_for_sangti(lr)
			Rails.logger.info("request sangti json: #{@json_data}")
			# post_call_to_sangti(@json_data)
		rescue StandardError => e
      Rails.logger.error "Sangti: An unexpected error occurred: #{e.message}"
    end
	end

	private

	def post_call_to_sangti(json_data)
		Rails.logger.info("Sangti: inside post_call_to_sangti method")
		trip_id = json_data[:trip_id]
  	url = "#{sangti_params[:sangti][:sangti_url]}?api_key=#{sangti_params[:sangti][:api_key]}"
  	response = HTTParty.post(url, body: json_data.to_json, headers: { 'Content-Type' => 'application/json' })
  	handle_response(response, trip_id)
	end

	def handle_response(response, trip_id)
		Rails.logger.info("Sangti: inside handle_response method")
		parsed_response = JSON.parse(response.body || "{}")
	  if response && response.code == 201
	  	# sangti_error_email(parsed_response, trip_id)
	    Rails.logger.info("Sangti success response: #{parsed_response}, #{trip_id}")
	  else
	  	sangti_error_email(parsed_response, trip_id)
	    Rails.logger.error "Sangti: Failed to call Sangti API. Status code: #{response&.code}, Response body: #{response&.body}"
	  end
	end

	def map_json_for_sangti(lr)
		{
	    "trip_id": lr.try(:number),
	    "customer_identifier": lr.try(:shipper_name),
	    "customer_industry": @customer_industry,
	    "service_type": @service_type,
	    "trip_timestamp": @trip_timestamp,
	    "shipment_weight":{
	      "weight_value": @shipment_weight,
	      "weight_unit":  lr.try(:weight_measure),
	    },
	    "payload_capacity":{
	      "weight_value": @payload_capacity_weight_value.to_f * 1000 ,
	      "weight_unit":  @payload_capacity_weight_value.present? ? "Kgs" : "",
	    },
	    "trip_weight":{
	      "weight_value": calculate_trip_weight(lr),
	      "weight_unit": ((["FTL","FTL-Normal","FTL-Premium"].include?(lr.try(:provided_service_name)) && lr.manifests == []) ? lr.try(:weight).to_f : @trip_weight_value.to_f ).present? ? "Kgs" : "",
	    },
	    "address":{
	      "origin_address": @orig_address,
	      "destination_address": @dest_address,
	    },
	    "vehicle":{
	      "vehicle_ownership": "THIRD PARTY",
	      "vehicle_code": @vehicle_code,
	      "vehicle_fueltype": @vehicle_fuel_type,
	      "vehicle_identifier": set_vehicle_number(lr)
	    },
	    "customer_items_count": @customer_items_count,
	      "total_items_count": @items_count.present? ? @items_count : @customer_items_count,
	  }
	end

	def set_vehicle_number(lr)
		if lr.try(:vehicle).present?
			vehicle_number = lr.try(:vehicle).try(:registration_number)
		elsif lr.try(:challan).try(:vehicle).present?
			vehicle_number = lr.try(:challan).try(:vehicle).try(:registration_number)
		elsif lr.manifests.last.try(:challan).try(:vehicle).present?
			vehicle_number = lr.manifests.last.try(:challan).try(:vehicle).try(:registration_number)
		elsif lr.manifests.last.present?
			vehicle_number = lr.manifests.try(:last).try(:vehicle_number)
		end
		return vehicle_number
	end

	def set_origin_address(lr)
		Rails.logger.info("Sangti: inside set_origin_address method")
	  orig_address = (lr.consignor_address_line1.present? ? "#{lr.consignor_address_line1}" : "")
	  orig_address.concat(lr.consignor_address_line2.present? ? "," + "#{lr.consignor_address_line2}" : "")
	  orig_address.concat(lr.consignor_address_line3.present? ? "#{lr.consignor_address_line3}" : "")
	  orig_address.concat(lr.consignor_state.present? ? + ", " + "#{lr.consignor_state}" : "")
	  orig_address.concat(lr.consignor_pin.present? ? + ", " + "#{lr.consignor_pin}" : "")
	  return orig_address
	end

	def set_destination_address(lr)
		Rails.logger.info("Sangti: inside set_destination_address method")
	  dest_address = (lr.consignee_address_line1.present? ? "#{lr.consignee_address_line1}" : "")
	  dest_address.concat(lr.consignee_address_line2.present? ? ", " + "#{lr.consignee_address_line2}" : "")
	  dest_address.concat(lr.consignee_address_line3.present? ? "#{lr.consignee_address_line3}" : "")
	  dest_address.concat(lr.consignee_state.present? ? + ", " + "#{lr.consignee_state}" : "")
	  dest_address.concat(lr.consignee_pin.present? ? + ", " + "#{lr.consignee_pin}" : "")
	  return dest_address
	end

	def set_vehicle_code(lr)
		Rails.logger.info("Sangti: inside set_vehicle_code method")
	  max_capacity = 1.75
	  if (lr.manifests.present? && lr.manifests.last.try(:challan).try(:truck_category).present? && lr.manifests.last.try(:challan).try(:truck_category).try(:max_weight).present?) and !["PTL-RAIL","PTL-RAIL-Normal","Convoy-Rail-CONVOY-TRAIN","PTL-AIR","PTL-AIR-Normal","HNS-Air-Normal","Express-AIR-Premium","Express-AIR-Normal", "PTL-AIR-NORMAL","PTL-AIR-Premium","PTL-AIR-PREMIUM"].include?(lr.try(:provided_service_name))
	    vehicle_weight = lr.manifests.last.try(:challan).try(:truck_category).try(:max_weight).to_f
	    vehicle_code =  vehicle_weight == 0.0 || vehicle_weight > max_capacity ? "HGV" : "LCV"

	  elsif lr.manifests.blank? && lr.try(:challan).try(:truck_category).present? && lr.try(:challan).try(:truck_category).try(:max_weight).present?
	    vehicle_weight = lr.try(:challan).try(:truck_category).try(:max_weight).to_f
	    vehicle_code =  vehicle_weight == 0.0 || vehicle_weight > max_capacity ? "HGV" : "LCV"

	  elsif (lr.try(:provided_service_name).present? and ["PTL-AIR","PTL-AIR-Normal","HNS-Air-Normal","Express-AIR-Premium","Express-AIR-Normal", "PTL-AIR-NORMAL","PTL-AIR-Premium","PTL-AIR-PREMIUM","HNS-Air","Express-AIR","HNS-Air-Premium"].include?(lr.try(:provided_service_name)))
	    vehicle_code = "AC"

	  elsif (lr.try(:provided_service_name).present? and ["PTL-RAIL","PTL-RAIL-Normal","Convoy-Rail-CONVOY-TRAIN","Convoy-Rail"].include?(lr.try(:provided_service_name)))
	    vehicle_code = "TC"

	  elsif (lr.try(:provided_service_name).present? and ["PTL-Normal","PTL","HNS-Normal","TRAILER-TRAILER","Own Power-SURFACE","PTL-Premium", "Express-Surface-Normal","HNS-Premium","Express-Surface-Premium" ].include? lr.try(:provided_service_name))
	    vehicle_code = "HGV"
	  end
	  return vehicle_code
	end

	def calculate_trip_weight(lr)
		if lr.try(:weight_measure) == "Lbs"
			cal_trip_weight = lr.try(:weight).to_f * 0.45359237
		else
			cal_trip_weight = lr.try(:weight_measure) == "Kgs" ? ((["FTL","FTL-Normal"].include?(lr.try(:provided_service_name)) && lr.manifests == []) ? lr.try(:weight).to_f : @trip_weight_value.to_f) : ((["FTL","FTL-Normal","FTL-Premium"].include?(lr.try(:provided_service_name)) && lr.manifests == []) ? lr.try(:weight).to_f : @trip_weight_value.to_f) * 1000
		end
		return cal_trip_weight
	end

	def set_total_item_count(lr)
		Rails.logger.info("Sangti: inside set_total_item_count method")
	  items_counter = []
	    if lr.manifests.present?
	    	lr.manifests.map {|i| items_counter << (i.challan.present? ? i.challan.contents.map {|c| c.units.to_i } : 0) }.flatten
	      items_count = items_counter.flatten.compact.inject(:+)
	    end
	  return items_count
	end

	def set_trip_timestamp(lr)
		Rails.logger.info("Sangti: inside set_trip_timestamp method")
	  trip_time = (lr.manifests.present? && lr.manifests.first.challan.present? && lr.manifests.first.challan.try(:delivered_at).present?) ? lr.manifests.first.challan.try(:delivered_at).to_i : lr.challan.try(:delivered_at).to_i
	  if trip_time.zero?
	    trip_timestamp = Time.now.to_i
	  else
	    trip_timestamp = trip_time
	  end
	  return trip_timestamp
	end

	def set_trip_weight_value(lr)
		Rails.logger.info("Sangti: inside set_trip_weight_value method")
	  trip_weight  = []
	  trip_weight_value = nil
	  customer_items_count = lr.try(:lr_contents).map{|i| i.units }.inject(:+).to_i
	  if (customer_items_count.to_f == lr.try(:weight).to_f && (["AUTO SECTOR OUTBOUND"].include?(lr.try(:shipper_name))))
	    trip_weight_value = lr.try(:weight).to_f * 2000
	  elsif lr.manifests.present? && ["PTL","PTL-Normal", "FTL", "FTL-Normal","TRAILER-TRAILER","Convoy-Rail-CONVOY-TRAIN","Own Power-SURFACE","PTL-RAIL-Normal"].include?(lr.try(:provided_service_name))
	    lr.manifests.map {|m| m.lrs.map{|i| trip_weight << i.weight } }
	    trip_weight = trip_weight.map(&:to_f)
	    trip_weight_value = trip_weight.inject(:+)
	  end
	  return trip_weight_value
	end

	def set_service_type(lr)
		Rails.logger.info("Sangti: inside set_service_type method")
	  if ["FTL-Normal","FTL-Premium","FTL","TRAILER-TRAILER", "FTL-Supply-Normal"].include?(lr.try(:provided_service_name))
	  	service_type = "FTL"
	  elsif ["PTL-AIR-NORMAL","HNS-Normal","HNS-Air-Normal","PTL-Normal","PTL-AIR","PTL-AIR-Normal","PTL-RAIL-Normal","Express-AIR-Normal","PTL-Premium","HNS-Premium","Express-AIR-Premium","Convoy-Rail-CONVOY-TRAIN","Own Power-SURFACE","Express-Surface-Normal", "PTL-AIR-Premium", "PTL-AIR-PREMIUM","HNS-Air","Express-AIR","HNS-Air-Premium","PTL-RAIL","Convoy-Rail","PTL"].include?(lr.try(:provided_service_name))
	  	service_type = "PTL"
	  end
	  return service_type
	end

	def set_payload_capacity_weight_value(lr)
		Rails.logger.info("Sangti: inside set_payload_capacity_weight_value method")
	  if lr.manifests.present?
	    payload_capacity_weight_value = lr.manifests.try(:last).try(:challan).try(:truck_category).try(:max_weight).to_f
	  elsif lr.manifests.blank?
	    payload_capacity_weight_value = (lr.challan.present? && lr.try(:challan).try(:truck_category).present?) ? lr.try(:challan).try(:truck_category).try(:max_weight).to_f : ''
	  elsif ["PTL-Normal", "PTL"].include?(lr.try(:provided_service_name))
	    payload_capacity_weight_value = 0.0
	  end
	  return payload_capacity_weight_value
	end

	def set_vehicle_fuel_type(lr)
		Rails.logger.info("Sangti: inside set_vehicle_fuel_type method")
	  vehicle_fuel_type = (lr.try(:provided_service_name).present? and ["PTL-AIR-NORMAL","PTL-AIR","PTL-AIR-Normal","Express-AIR-Normal","HNS-Air-Normal","Express-AIR-Premium","PTL-AIR-Premium","PTL-AIR-PREMIUM","HNS-Air","Express-AIR","HNS-Air-Premium"].include?(lr.try(:provided_service_name))) ? "ATF" : "Diesel"
	  return vehicle_fuel_type
	end

	def map_customer_industry(lr)
		Rails.logger.info("Sangti: inside map_customer_industry method")
		company_data = 
		{
		   "MAHINDRA TRUCKS AND BUSES LTD." => "AUTOMOTIVE OEMS",
		   "BAJAJ ELECTRICALS LIMITED" => "CONSUMER DURABLES",
		   "JSW STEEL LTD" => "METALS AND MINING",
		   "CLASSIC LEGENDS PRIVATE LIMITED" => "AUTOMOTIVE OEMS",
		   "CUMMINS INDIA LTD" => "AUTOMOTIVE COMPONENTS",
		   "HINDUSTAN UNILEVER LIMITED" => "FMCG",
		   "CUMMINS TECHNOLOGIES INDIA PVT LTD" => "AUTOMOTIVE COMPONENTS",
		   "CHEP INDIA PRIVATE LIMITED" => "AUTOMOTIVE COMPONENTS",
		   "DR REDDYS LABORATORIES LTD" => "PHARMACEUTICALS AND MEDICAL PRODUCTS",
		   "JOHNSON & JOHNSON PRIVATE LIMITED" => "FMCG",
		   "DANA ANAND INDIA PRIVATE LIMITED - CHAKAN" => "AUTOMOTIVE COMPONENTS",
		   "MAHINDRA POWEROL BUSINESS." => "ENGINEERING",
		   "MAHINDRA ELECTRIC MOBILITY LTD" => "AUTOMOTIVE OEMS",
		   "MAHINDRA CIE" => "AUTOMOTIVE COMPONENTS",
		   "SKODA AUTO VOLKSWAGEN INDIA PRIVATE LIMITED" => "AUTOMOTIVE OEMS",
		   "SIEMENS LTD" => "ENGINEERING",
		   "MAHLE ANAND FILTER SYSTEMS PRIVATE LIMITED" => "AUTOMOTIVE COMPONENTS",
		   "FORD INDIA PRIVATE LIMITED" => "AUTOMOTIVE OEMS",
		   "BOSCH LTD" => "AUTOMOTIVE COMPONENTS",
		   "KLT AUTOMOTIVE & TUBULAR PRODUCTS LIMITED" => "METALS AND MINING",
		   "GLOVIS INDIA PVT LTD" => "AUTOMOTIVE OEMS",
		   "BMW INDIA PVT LTD" => "AUTOMOTIVE OEMS",
		   "RENAULT INDIA PVT LTD" => "AUTOMOTIVE OEMS",
		   "VOLVO AUTO INDIA PRIVATE LIMITED" => "AUTOMOTIVE OEMS",
		   "LOREAL INDIA PVT. LTD." => "FMCG",
		   "MAHINDRA TWO WHEELERS LTD." => "AUTOMOTIVE OEMS",
		   "JOHNSON MATTHEY INDIA PRIVATE LIMITED" => "AUTOMOTIVE COMPONENTS",
		   "THERMAX LIMITED" => "ENGINEERING",
		   "PCA AUTOMOBILES INDIA PRIVATE LIMITED" => "AUTOMOTIVE OEMS",
		   "TATA CUMMINS PVT LTD" => "AUTOMOTIVE COMPONENTS",
		   "RAYCHEM RPG PRIVATE LIMITED" => "ENGINEERING",
		   "SCHLUMBERGER ASIA SERVICES LIMITED" => "ENGINEERING",
		   "HETTICH INDIA PRIVATE LIMITED" => "CONSUMER DURABLES",
		   "LARSEN & TOUBRO LIMITED" => "ENGINEERING",
		   "VODAFONE IDEA LIMITED" => "TELECOM",
		   "BIO VEDA FARMACY PRIVATE LIMITED" => "PHARMACEUTICALS AND MEDICAL PRODUCTS",
		   "ROYAL ENFIELD (UNIT OF EICHER MOTORS LTD" => "AUTOMOTIVE OEMS",
		   "MORE RETAIL PRIVATE LIMITED" => "RETAIL",
		   "H&M HENNES & MAURITZ RETAIL_PVT LTD" => "APPAREL",
		   "DANA ANAND INDIA PRIVATE LIMITED- UDHAM SINGH NAGAR" => "AUTOMOTIVE COMPONENTS",
		   "EICHER MOTORS LIMITED" => "AUTOMOTIVE OEMS",
		   "FRESENIUS KABI INDIA PRIVATE LIMITED" => "PHARMACEUTICALS AND MEDICAL PRODUCTS",
		   "NESTLE INDIA LIMITED" => "FMCG",
		   "NEEL METAL PRODUCTS LIMITED" => "AUTOMOTIVE COMPONENTS",
		   "SHELL INDIA MARKETS PRIVATE LIMITED" => "ENGINEERING",
		   "MONDELEZ INDIA FOODS PVT. LTD." => "FMCG",
		   "LIFESTYLE INTERNATIONAL PRIVATE LIMITED" => "RETAIL",
		   "GODREJ & BOYCE MFG. CO LTD" => "CONSUMER DURABLES",
		   "BIOVEDA ACTION RESEARCH COMPANY" => "FMCG",
		   "NISSAN MOTOR INDIA PVT LTD" => "AUTOMOTIVE OEMS",
		   "FRANKE FABER INDIA PRIVATE LIMITED" => "CONSUMER DURABLES",
		   "ATHER ENERGY PRIVATE LIMITED" => "AUTOMOTIVE OEMS",
		   "XIAOMI TECHNOLOGY INDIA PRIVATE LIMITED" => "CONSUMER DURABLES",
		   "ZEE LEARN LIMITED" => "FMCG",
		   "MAGNA AUTOMOTIVE INDIA PVT LTD" => "AUTOMOTIVE COMPONENTS",
		   "3M INDIA LIMITED" => "BAZAAR",
		   "HERO MOTOCORP LIMITED" => "AUTOMOTIVE OEMS",
		   "MERCEDES BENZ INDIA PRIVATE LIMITED" => "AUTOMOTIVE OEMS",
		   "WILDCRAFT INDIA PRIVATE LIMITED" => "RETAIL",
		   "TOYOTA LOGISTICS KISHOR INDIA PVT. LTD" => "AUTOMOTIVE",
		   "VAKRANGEE LIMITED" => "TECHNOLOGY",
		   "ELGI EQUIPMENTS LIMITED" => "ENGINEERING",
		   "SAVEX TECHNOLOGIES PRIVATE LIMITED" => "CONSUMER ELECTRONICS",
		   "RECKITT BENCKISER INDIA PRIVATE LIMITED" => "CONSUMER DURABLES",
		   "ASIAN PLASTOWARES PRIVATE LIMITED" => "CONSUMER DURABLES",
		   "ALSTOM TRANSPORT INDIA" => "ENGINEERING",
		   "MUNGI ENGINEERS PRIVATE LIMITED" => "METALS AND MINING",
		   "PLANT LIPIDS PRIVATE LIMITED" => "FMCG",
		   "G R INFRAPROJECTS LIMITED" => "ENGINEERING",
		   "ATS ELGI LIMITED" => "CONSUMER ELECTRONICS",
		   "SUBROS LIMITED" => "AUTOMOTIVE COMPONENTS",
		   "HW WELLNESS SOLUTIONS PRIVATE LIMITED" => "FOOD AND HYPERLOCAL",
		   "TAFE MOTORS AND TRACTORS LIMITED" => "AUTOMOTIVE OEMS",
		   "FOSSIL INDIA PVT LTD" => "RETAIL",
		   "NETWORK TECHLAB INDIA PRIVATE LIMITED" => "CONSUMER ELECTRONICS",
		   "BELDEN INDIA PRIVATE LIMITED" => "ENGINEERING",
		   "DSR FREIGHT CARRIER PRIVATE LIMITED" => "TRANSPORT AND STORAGE",
		   "VORTEX ENGINEERING PRIVATE LIMITED" => "ENGINEERING",
		   "ALLISON TRANSMISSION INDIA PRIVATE LIMITED" => "AUTOMOTIVE COMPONENTS",
		   "HERBALIFE INTERNATIONAL INDIA PVT LTD" => "PHARMACEUTICALS AND MEDICAL PRODUCTS",
		   "GULF OIL INDIA" => "AUTOMOTIVE COMPONENTS",
		   "SPICER INDIA PVT LTD" => "AUTOMOTIVE COMPONENTS",
		   "ASIAN PAINTS LIMITED" => "BAZAAR",
		   "MODENIK LIFESTYLE PVT LTD" => "APPAREL",
		   "GULF OIL LUBRICANTS INDIA LTD" => "AUTOMOTIVE COMPONENTS",
		   "SPICER INDIA PVT LTD PANTHNAGAR" => "AUTOMOTIVE COMPONENTS",
		   "APOLLO TYRES LTD" => "AUTOMOTIVE COMPONENTS",
		   "MARICO LIMITED" => "FMCG",
		   "COSMA INTERNATIONAL (INDIA) PVT LTD" => "AUTOMOTIVE COMPONENTS",
		   "PFIZER LTD" => "PHARMACEUTICALS AND MEDICAL PRODUCTS",
		   "CUMMINS GENERATOR TECHNOLOGIES" => "AUTOMOTIVE COMPONENTS",
		   "MAHINDRA MSTC RECYCLING PRIVATE LIMITED" => "AUTOMOTIVE COMPONENTS",
		   "JBM AUTO LIMITED" => "AUTOMOTIVE COMPONENTS",
		   "DANA ANAND INDIA PRIVATE LIMITED - HOSUR" => "AUTOMOTIVE COMPONENTS",
		   "DANA ANAND INDIA PRIVATE LIMITED - SATARA" => "AUTOMOTIVE COMPONENTS",
		   "MAHINDRA & MAHINDRA LTD - AFS" => "AUTOMOTIVE OEMS",
		   "MAHINDRA AND MAHINDRA LTD" => "AUTOMOTIVE OEMS",
		   "SPARES BUSINESS UNIT" => "AUTOMOTIVE OEMS",
		   "NILKAMAL LTD" => "FURNITURE",
		   "SS WASTELINK SUSTAINABILITY" => "SUSTAINABILITY",
		   "BEAT XP PRISTYN CARE" => "CONSUMER DURABLES",
		   "GREEN GENE" => "SUSTAINABILITY",
		   "QUADRANT FUTURETEK" => "CONSUMER",
		   "PIDILITE" => "BAZAAR"
		}
		customer_industry = company_data[lr.try(:shipper_name)]
		customer_industry.present? ? customer_industry : ''
		return customer_industry
	end

	def set_shipment_weight(lr)
		Rails.logger.info("Sangti: inside set_shipment_weight method")
	  customer_items_count = lr.try(:lr_contents).map{|i| i.units }.inject(:+).to_i
	    if ["AUTO SECTOR OUTBOUND"].include?(lr.try(:shipper_name)) && customer_items_count.to_f == lr.try(:weight).to_f
	      shipment_weight = lr.try(:weight).to_f * 2000
	    else
	      shipment_weight = lr.try(:weight).to_f
	    end
	  return shipment_weight
	end

	def sangti_error_email(response_body, trip_id)
    users = sangti_params[:sangti][:email_ids]
    Rails.logger.error "Sangti: users email ids: #{users}"
		if SidekiqWorker.is_worker_active?(SangtiErrorMailerWorker)
      Rails.logger.info("SangtiIntegration-custom_extensions-sangti_error_email---SangtiErrorMailerWorker---")
			SangtiErrorMailerWorker.perform_async(users, response_body, trip_id)
    else
      Rails.logger.info("SangtiIntegration-custom_extensions-sangti_error_email---delayed-job---")
			# NotificationMailer.delay(queue: 'addnl').sangti_error_mailer(users, response_body, trip_id)
    end

    Rails.logger.error "Sangti: Sending error email with response: #{response_body}"
  end
end