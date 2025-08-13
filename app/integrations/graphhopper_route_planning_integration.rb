class GraphhopperRoutePlanningIntegration

	def initialize(company)
		@company = company
	end

	def route_planning_params
		@route_planning_params ||= defined?(ROUTE_PLANNING_INTEGRATION_PARAMS) && ROUTE_PLANNING_INTEGRATION_PARAMS.try(:[], :graphhopper) || {}
	    Rails.logger.warn("Graphhopper Route Planning Params not defined") unless @route_planning_params.present?
        @route_planning_params
	end

	def solutions_url
		@solutions_url ||= route_planning_params[:solutions_url]
		Rails.logger.warn("No Solutions Url specified for Graphhopper") unless @solutions_url.present?
		@solutions_url
	end

	def jobid_url
		@jobid_url ||= route_planning_params[:jobid_url]
		Rails.logger.warn("No JobID Url specified for Graphhopper") unless @jobid_url.present?
		@jobid_url
	end 

	def can_pass_eta(company_id)
		@can_pass_eta ||= route_planning_params[:can_pass_eta]
		Rails.logger.warn("No can_pass_eta specified for Graphhopper") unless @can_pass_eta.present?
		@can_pass_eta.try(:[], company_id).presence || @can_pass_eta.try(:[], "default").presence || false
	end

	def plan_routes(lane_id, manifest_truck_category_list=[], manifest_date=Time.current, appointment_slot=nil)
		lane =  @company.lanes.find_by_id(lane_id)
		manifest_date =  Time.zone.parse(manifest_date.strftime('%d-%m-%Y %H:%M'))
		Rails.logger.warn("Lane is not Operational Lane or not configured for Route Planning or Origin Facility is not present .") unless lane.present? && lane.is_operation_lane? && lane.route_planning_required? && lane.origin_facility.present?
		return unless lane.present? && lane.is_operation_lane? && lane.route_planning_required? && lane.origin_facility.present?

		lane.update_attributes!(:route_planning_status => Lane::STATUS_IN_PROGRESS) if lane.route_planning_requested?
		manifest_truck_category_list = manifest_truck_category_list.select{|tc_hash| tc_hash[:no_of_vehicles].to_i != 0} if manifest_truck_category_list.present?
		if manifest_truck_category_list.present?
			manifest_truck_category_list = manifest_truck_category_list.select{|tc_hash| tc_hash[:no_of_vehicles].to_i != 0}.flatten.compact
			desc = manifest_truck_category_list.map do |tc_hash| 
				tc = TruckCategory.find_by_id(tc_hash[:id])
				tc.blank? ? nil : "#{tc.name} -> #{tc_hash[:no_of_vehicles]}"
			end.compact.uniq.join(', ')
			_desc = "Route Planning In-Progress with Truck Type & count: #{desc}."
		else
 			_desc = "Route Planning In-Progress."
		end
		_desc += " Start Time: #{manifest_date.strftime("%m-%e-%y %H:%M")}."
    	_desc += " Slot: #{appointment_slot.split(' ')[1]} #{AppointmentSlot.find_by_id(appointment_slot.split(' ')[0]).try(:name).try(:titleize)}" if appointment_slot.present? && appointment_slot.split(' ').size == 2
    	lane.create_general_event({description: _desc, reported_by: "GRAPHHOPPER"})
		attached_vids = available_vehicles_for(lane)
		vehicle_types_ids = vehicle_types_to_consider_for(lane)
		Rails.logger.warn("Vehicles are not attached.") unless attached_vids.present? || vehicle_types_ids.present? || manifest_truck_category_list.present?
		if (attached_vids.blank? || vehicle_types_ids.blank?) && manifest_truck_category_list.blank?
		  lane.update_attributes!(:route_planning_status => Lane::STATUS_COMPLETED) 
		  lane.create_general_event({description: "Route Planning Failed.(Vehicles are not attached)", reported_by: "GRAPHHOPPER"})
		  return
		end

		lrs = lane.all_eligible_lrs(nil, manifest_date)
		lrs = lrs.reject {|x| x.on_hold?.present? }
		lrs = lrs.select{|lr| lr.ready_for_pickup_at <= manifest_date}
    	lrs = lrs.select{|lr| lr.display_delivery_appointment_slot.blank? || between_lane_slot(appointment_slot, lr)} if appointment_slot.present?
        update_lane(lane, "No Lrs Present.") unless lrs.present?
		return unless lrs.present?
		lr_ids = lrs.sort_by(&:weight_in_kgs).reverse.map(&:id)

		input_hash = generate_input_json(lr_ids, attached_vids, vehicle_types_ids, lane, manifest_truck_category_list, appointment_slot, manifest_date)
		job_id     = get_job_id(input_hash, lane)
		get_trip_solutions(job_id, lane, manifest_date)

	end

	def generate_input_json(lr_ids, attached_vids, vehicle_types_ids, lane, manifest_truck_category_list=[], appointment_slot, manifest_date)
		input_hash = Hash.new
		input_hash[:vehicles] = get_vehicles_hash(attached_vids, vehicle_types_ids, lane, manifest_truck_category_list, manifest_date)
		input_hash[:vehicle_types] = get_vehicle_type_hash(attached_vids, vehicle_types_ids, manifest_truck_category_list, lane)
		input_hash[:services] = get_services_hash(lr_ids, input_hash, manifest_date, appointment_slot)
		input_hash[:objectives] = route_planning_params[:objectives]  
		Rails.logger.info("Graphhopper Route Planning InputHash: #{input_hash}")
        input_hash
    end

    def get_job_id(input_hash, lane)
	 	api_key = route_planning_params[:API_KEY]
	 	url = jobid_url%{api_key: api_key}
	 	begin
	 		res = HttpSender.new(url).post_json(input_hash.to_json)
	 	rescue => e
	 		raise ShipxException.new("Could not connect to Graphhopper Route Planning Server (#{e.message})", self)
	 	end
        
	 	return unless res.present? && res.respond_to?(:code) && res.respond_to?(:body) 
	 	update_lane(lane, res.body) if res.code != "200"

	 	response_hash = JSON.parse(res.body).to_h.presence || {}
	 	_job_id = response_hash["job_id"]
    end

	def update_lane(lane, response_error)
	 	lane.update_attributes!(:route_planning_status => Lane::STATUS_COMPLETED) 
	 	response_msg = response_error.is_a?(String) ? response_error : ''
		lane.create_general_event({description: " Route Planning Failed. #{response_msg}", reported_by: "GRAPHHOPPER"})
	    raise ShipxException.new("Error from Graphhopper Route Planning Server (#{response_error})", self) 
	end

 def get_trip_solutions(job_id, lane, manifest_date)
 	api_key = route_planning_params[:API_KEY]
 	url = solutions_url%{job_id: job_id, api_key: api_key}

 	begin
 		res = HttpSender.new(url).get
 	rescue => e
 		raise ShipxException.new("Could not connect to Graphhopper Route Planning Server (#{e.message})", self)
 	end

 	return unless res.present? && res.respond_to?(:code) && res.respond_to?(:body) 
 	update_lane(lane, res.body) if res.code != "200"
 	
 	trips_to_create = process_response_to_create_trips(res.body, lane, manifest_date)
	return if trips_to_create.blank?

    Manifest.create_trips_from_trip_planning_integration!(lane, trips_to_create, lane.origin_facility, manifest_date, job_id)
 end

 def process_response_to_create_trips(solutions, lane, manifest_date)
    response_hash = JSON.parse(solutions).presence || {}
    Rails.logger.info("Graphhopper Route Planning Response: #{response_hash}")
    if response_hash.is_a?(Hash) && response_hash["status"] == "finished"
    	Rails.logger.info("Graphhopper Route Planning Completed.")
    	create_trips_data_hash(response_hash, lane, manifest_date)
    elsif response_hash.is_a?(Hash) && response_hash["status"] == "processing"
    	Rails.logger.info("Graphhopper Route Planning is processing.")
    	job_id = response_hash["job_id"]
			if SidekiqWorker.is_worker_active?(GetTripSolutionsWorker)
				Rails.logger.info("GraphhopperRoutePlanningIntegration---process_response_to_create_trips---GetTripSolutionsWorker")
				GetTripSolutionsWorker.perform_in(2.minutes, job_id, lane, manifest_date)
			else
				Rails.logger.info("GraphhopperRoutePlanningIntegration---process_response_to_create_trips---DelayedJob")
				self.send_later_at(2.minute.since, :get_trip_solutions, job_id, lane, manifest_date)
			end
    	# self.send_later_at(2.minute.since, :get_trip_solutions, job_id, lane, manifest_date)
        nil
    else
    	Rails.logger.info(message: "Graphhopper Route Planning Failed") 
    	lane.update_attributes!(:route_planning_status => Lane::STATUS_COMPLETED) 
    	lane.create_general_event({description: "Graphhopper Route Planning Failed.", reported_by: "GRAPHHOPPER"})
    end
end

private

def between_lane_slot(appointment_slot, lr)
  return false if appointment_slot.blank? || lr.blank?
  lane_slot = AppointmentSlot.find_by_id(appointment_slot.split(' ')[0])
  lr_slot = lr.transport_order_extension.try(:appointment_slot)
  date = appointment_slot.split(' ')[1]
  return false if lane_slot.blank? || lr_slot.blank?
  lane_starts_at = Time.parse(date) + ((lane_slot.from_hours - lane_slot.cut_off_hours).hours + (lane_slot.from_mins - lane_slot.cut_off_mins).minutes)
  lane_ends_at = Time.parse("#{date} #{lane_slot.slot_to}")
  lr_starts_at = Time.parse(lr.transport_order_extension.appointment_slot_date.to_s) + ((lr_slot.from_hours - lr_slot.cut_off_hours).hours + (lr_slot.from_mins - lr_slot.cut_off_mins).minutes)
  lr_ends_at = Time.parse("#{lr.transport_order_extension.appointment_slot_date.to_s} #{lr_slot.slot_to}")
  lane_starts_at <= lr_starts_at && lane_ends_at >= lr_ends_at
end

def available_vehicles_for(lane)
	attached_vids = []
	return attached_vids if lane&.service_provider.blank? || lane.origin_facility.blank?

	attached_vehicles = AttachedVehicle.where(service_receiver_id: lane.service_provider_id, facility_id: [lane.origin_facility_id, lane.origin_facility.try(:inventory_facility_id)])
	return unless attached_vehicles.present?
	no_of_defined_vehicles = route_planning_params[:vehicles].to_i

	if attached_vehicles.size > no_of_defined_vehicles
		attached_vids = attached_vehicles.sort_by{|av| av.truck_category.max_weight}.reverse.first(no_of_defined_vehicles).map(&:id)    
	else
		attached_vids = attached_vehicles.select{|av| av.vehicle_id.present?}.map(&:id)
	end
	Rails.logger.info("Graphhopper: #{attached_vids}")

	attached_vids
end

def vehicle_types_to_consider_for(lane)
	return [] unless lane&.service_provider.present?
	tcl = [lane.lane_planning_attribute.truck_category] if lane.lane_planning_attribute&.truck_category.present?
	tcl = (lane.service_provider.serviced_truck_categories_for(lane.shipper) || []).map(&:truck_category) if tcl.blank? && lane.shipper.present?
	tcl = lane.service_provider.serviced_truck_categories.map(&:truck_category) if tcl.blank?
	tcl.map(&:id)
end

def get_vehicle_type_hash(attached_vids, vehicle_types_ids, manifest_truck_category_list=[], lane)
	vehicle_types = []
	manifest_truck_category_list.each do |tc_hash|
		truck         = TruckCategory.find_by_id(tc_hash[:id])
		weight_in_kgs = TranstechHelper.convert_weight(Request::TONNES, truck.max_weight, Request::KGS)
        volume_in_ccm = TranstechHelper.convert_volume('feet', truck&.volume_limit, 'cms', lane&.shipx_customer&.use_acft).to_f.round
		vehicle_types << Hash.new.tap do |hash|
			hash[:type_id]   = truck.try(&:name) 
			hash[:profile]   = "truck"
			hash[:capacity]  = [weight_in_kgs.to_i, volume_in_ccm.to_i]
		end
	end
	return vehicle_types if vehicle_types.present?

	attached_vids.each do |vid|
		av = AttachedVehicle.find_by_id(vid)
		next unless av.present? || av.truck_category_id.present?

		truck         = TruckCategory.find_by_id(av.truck_category_id)
		weight_in_kgs = TranstechHelper.convert_weight(Request::TONNES, truck.try(&:max_weight), Request::KGS)
        volume_in_ccm = TranstechHelper.convert_volume('feet', truck&.volume_limit, 'cms', lane&.shipx_customer&.use_acft).to_f.round
		vehicle_types << Hash.new.tap do |hash|
			hash[:type_id]   = truck.try(&:name) 
			hash[:profile]   = "truck"
			hash[:capacity]  = [weight_in_kgs.to_i, volume_in_ccm.to_i ]
		end
	end

	vehicle_types_ids.each do |tc_id|
		truck         = TruckCategory.find_by_id(tc_id)
		weight_in_kgs = TranstechHelper.convert_weight(Request::TONNES, truck.max_weight, Request::KGS)
        volume_in_ccm = TranstechHelper.convert_volume('feet', truck&.volume_limit, 'cms', lane&.shipx_customer&.use_acft).to_f.round
		vehicle_types << Hash.new.tap do |hash|
			hash[:type_id]   = truck.try(&:name) 
			hash[:profile]   = "truck"
			hash[:capacity]  = [weight_in_kgs.to_i, volume_in_ccm.to_i]
		end
	end

	vehicle_types.uniq

end

def get_services_hash(lr_ids, input_hash={}, manifest_date, appointment_slot)
	return unless lr_ids.present?

	lrs = []
	lr_ids.each do |lr_id|
		lr = Lr.find_by_id(lr_id)
		next unless lr.present? 

		lrs << Hash.new.tap do |hash|
			hash[:id]   = lr.id.to_s
      		hash[:name] = lr&.number
			hash[:address]               = Hash.new
			hash[:address][:location_id] = lr&.consignee_address_id.to_s
			consignee_address            = lr&.destination_geo_vector
			hash[:address][:lat]         = consignee_address&.lat
			hash[:address][:lon]         = consignee_address&.lng
			hash[:duration] 			 = (lr&.consignee_address.try(:unloading_hours).presence || lr&.consignee_company.try(:unloading_hours).presence || 0).to_i * 3600
      		volume_in_ccm                = TranstechHelper.convert_volume(lr&.volume_measure || 'feet', lr&.volume, 'cms', lr&.shipx_customer&.use_acft).to_f.round
			hash[:size]                  = [lr.weight_in_kgs.to_i, volume_in_ccm.to_i]
      		hash[:priority]              = lr.additional_ref_data["pt_priority"].to_i if lr.additional_ref_data["pt_priority"].present?
			product_tags = lr.lr_contents.present? ? (lr.lr_contents.map(&:product_category).compact.map{|pc| pc.company_ref(lr.shipx_customer_id).try(:data).try(:[], "pt_tags").try(:split, ', ')}.flatten.compact.presence || []) : []
			# product_tags = lr.lr_contents.present? ? (lr.lr_contents.map(&:product_category).compact.map(&:tags).flatten.map(&:tag).flatten.compact.presence || []) : []
			facility_tags = lr.consignee_address.present? ? (lr.consignee_address.try(:tags).map(&:tag).flatten.compact.presence || []) : []
			p_v = ServicedTruckCategory.where(service_provider_id: @company.try(:id)).eager_load(:product_tags).where('tags.tag in (?)', product_tags).presence || []
			f_v = ServicedTruckCategory.where(service_provider_id: @company.try(:id)).eager_load(:facility_tags).where('tags.tag in (?)', facility_tags).presence || []
			allowed_vehicles = (p_v.blank? || f_v.blank?) ? (p_v.presence || f_v) : (p_v & f_v)
			if allowed_vehicles.present?
				a_vehicles = []
				allowed_vehicles.each do |st|
					vs = input_hash[:vehicles].select{|l| l[:type_id] == st.truck_category.name}
					if vs.present?
					  a_vehicles += vs.map{|v| v[:vehicle_id]}
					else
					  a_vehicles << ("Vehicle" + "-" + st.truck_category.try(&:name).to_s)
					end
				end
				hash[:allowed_vehicles] = a_vehicles if a_vehicles.present?
			end
      if can_pass_eta(lr.shipper_id)
        lr_slot = lr.master_lr.transport_order_extension.try(:appointment_slot)
       	time_window = []
       	ap_tw = Hash.new
       	if lr_slot.present?
        	slot_date = lr.master_lr.try(:transport_order_extension).try(:appointment_slot_date).try(:to_date)
        	ap_tw[:earliest] = Time.zone.parse("#{slot_date.to_s} #{lr_slot.slot_from}").to_i
        	ap_tw[:latest] = Time.zone.parse("#{slot_date.to_s} #{lr_slot.slot_to}").to_i
        end
        if ap_tw[:latest].blank? && lr.eta.present? #&& appointment_slot.present?
        	#ap_slot = AppointmentSlot.find_by_id(appointment_slot.split(' ')[0])
        	#from_time = Time.zone.parse("#{appointment_slot.split(' ')[1].to_date.to_s} #{ap_slot.slot_from}")
        	#to_time = Time.zone.parse("#{appointment_slot.split(' ')[1].to_date.to_s} #{ap_slot.slot_to}")
        	eta = (manifest_date.to_date - lr.ready_for_pickup_at.to_date).to_i > 0 ? 
        			(lr.eta + (manifest_date.to_date - lr.ready_for_pickup_at.to_date).to_i.days) : lr.eta
		ap_tw[:latest] = Time.zone.parse(eta.to_datetime.to_s).to_i #if lr.eta.present? && Time.zone.parse(lr.eta.to_s).between?(from_time, to_time)
        end
        time_window << ap_tw if ap_tw.present?
        hash[:time_windows] = time_window if time_window.present?
      end
		end
	end
	lrs
end

def get_vehicles_hash(attached_vids, vehicle_types_ids, lane, manifest_truck_category_list, manifest_date)
	return unless attached_vids.present? || manifest_truck_category_list.present?
	manifest_date_utc = manifest_date.to_i
	no_of_defined_vehicles = route_planning_params[:vehicles]
	vehicles = []
	manifest_truck_category_list.each do |tc_hash|
	  (tc_hash[:no_of_vehicles].try(:to_i).presence || 1).times.each do |i|
		vehicles << Hash.new.tap do |hash|
			tc = TruckCategory.find_by_id(tc_hash[:id])
			next unless tc.present?
			hash[:vehicle_id] = "Vehicle" + "-" + tc.try(&:name).to_s + '-' + (i + 1).to_s
			hash[:type_id] = tc.try(&:name)
			#hash[:max_activities] = tc_hash[:no_of_vehicles].try(:to_i).presence || 1
			hash[:start_address] =Hash.new
			hash[:start_address][:location_id] = lane.origin_facility_id.to_s
			hash[:start_address][:lat]         = lane.origin_facility.lat
			hash[:start_address][:lon]         = lane.origin_facility.lng
			hash[:return_to_depot] = lane.is_round_trip
			hash[:earliest_start] = manifest_date_utc
		end
	  end
	end if manifest_truck_category_list.present?
	vehicle_count = vehicles.count
	return vehicles if vehicles.present?

	attached_vids.each do |vid|
		break if vehicle_count == no_of_defined_vehicles
		av = AttachedVehicle.find_by_id(vid)

		next unless av.present? && av.vehicle_id.present?

		vehicles << Hash.new.tap do |hash|
			vehicle = Vehicle.find_by_id(av.vehicle_id)

			hash[:vehicle_id] = vehicle.id.to_s  + "-" + vehicle.try(&:truck_category).try(&:name).to_s + "-" + vehicle.try(&:registration_number).to_s
			hash[:type_id] = vehicle.try(&:truck_category).try(&:name)
			hash[:start_address] =Hash.new
			hash[:start_address][:location_id] = av.facility_id.to_s
			hash[:start_address][:lat]         = av.facility.lat
			hash[:start_address][:lon]         = av.facility.lng
			hash[:return_to_depot] = lane.is_round_trip
			hash[:earliest_start] = manifest_date_utc
		end
		vehicle_count += 1

	end
    Rails.logger.info("Graphhopper: #{vehicles.size} , #{no_of_defined_vehicles}" )
    return vehicles if vehicle_count == no_of_defined_vehicles

	i = 1

	while (vehicle_count < no_of_defined_vehicles) 
		vehicle_types_ids.each do |tc_id|
			break if vehicle_count == no_of_defined_vehicles
			vehicles << Hash.new.tap do |hash|
				tc = TruckCategory.find_by_id(tc_id)
				next unless tc.present?

				hash[:vehicle_id] = "Vehicle"  + i.to_s + "-" + tc.try(&:name).to_s 
				hash[:type_id] = tc.try(&:name)
				hash[:start_address] =Hash.new
				hash[:start_address][:location_id] = lane.origin_facility_id.to_s
				hash[:start_address][:lat]         = lane.origin_facility.lat
				hash[:start_address][:lon]         = lane.origin_facility.lng
				hash[:return_to_depot] = lane.is_round_trip
				hash[:earliest_start] = manifest_date_utc
			end
			i = i + 1
			vehicle_count += 1
		end
	end
	Rails.logger.info("Graphhopper: #{vehicles}")

	vehicles
end

def create_trips_data_hash(response_hash,lane, manifest_date)   
	trips_to_create = []
	if response_hash["solution"]["routes"].blank?
		unassigned_hash = response_hash.try(:[], "solution").try(:[], "unassigned").try(:[], "details")
		reason = unassigned_hash.try(:first).try(:[], "reason")
		Rails.logger.info(message: "Graphhopper Route Planning Failed - #{reason}") 
  	lane.update_attributes!(:route_planning_status => Lane::STATUS_COMPLETED)
  	lane.create_general_event({description: "Route Planning Failed. #{reason}", reported_by: "GRAPHHOPPER"})
		if unassigned_hash.present?
			if SidekiqWorker.is_worker_active?(AddLrsRouteFailureEventWorker)
				Rails.logger.info("Using Sidekiq: AddLrsRouteFailureEventWorker")
				AddLrsRouteFailureEventWorker.perform_async(lane.id, lane.class.name, unassigned_hash)
			else
				Rails.logger.info("Using DelayedJob fallback for Manifest.add_lrs_route_failure_event")
				Manifest.send_later(:add_lrs_route_failure_event, lane, unassigned_hash)
			end			
		end
	else
		response_hash["solution"]["routes"].each do |key, value|
			@trip_distance    = key["distance"]
			vehicle_info      = key["vehicle_id"].split("-")
			@vehicle_type     = vehicle_info[1]
			@vehicle_number   = (vehicle_info.present? & vehicle_info[2].present?) ? vehicle_info[2] : nil
			@vehicle_number		= @vehicle_number.to_s.match(Vehicle::VEHICLE_NUMBER_FORMAT).blank? ? nil : @vehicle_number
			@trip_reference   = nil
			unassigned_hash = response_hash.try(:[], "solution").try(:[], "unassigned").try(:[], "details")
			trip = {lrs: [], vehicle_type: @vehicle_type, vehicle_number: @vehicle_number, reference: @trip_reference, trip_distance: @trip_distance, unassigned_hash: unassigned_hash}

			key["activities"].each do |key, value|
				next unless key["type"] == "service"

				lr_details =  Hash.new
				lr_details[:id] = key["id"]
				lr_details[:distance] = key["distance"]
				end_time = key["end_time"].presence || key["arr_time"]
				lr_details[:duration] = (Time.at(end_time) - manifest_date).to_f
				lr_details[:current_eta] = Time.at(key["end_time"])
				trip[:lrs] << lr_details
			end
			trips_to_create << trip if trip[:lrs].size > 0  
		end
	end
	trips_to_create
end

end
