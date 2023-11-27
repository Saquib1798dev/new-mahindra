class SimpleRoutePlanningIntegration

  def initialize(company)
    @company = company
  end

	def plan_routes(lane_id, manifest_truck_category_list=[], manifest_date=Date.today, appointment_slot=nil)
    lane =  @company.lanes.find_by_id(lane_id)
    return unless lane.present? && lane.is_operation_lane? && lane.route_planning_required? && lane.origin_facility.present?
    
    lane.update_attributes!(:route_planning_status => Lane::STATUS_IN_PROGRESS) if lane.route_planning_requested?
    lane.create_general_event({description: "Route Planning In-Progress."})

    attached_vehicles = available_vehicles_for(lane)
    vehicle_types = vehicle_types_to_consider_for(lane)
    return if attached_vehicles.blank? && vehicle_types.blank?

    lrs = lane.all_eligible_lrs(nil, manifest_date)
    lrs = lrs.reject {|x| x.on_hold?.present? }
    
    return unless lrs.present?
    lrs = lrs.sort_by(&:weight_in_kgs).reverse

    trips_to_create = plan_trips_for(lrs, attached_vehicles, vehicle_types)
    return if trips_to_create.blank?

    Manifest.create_trips_from_trip_planning_integration!(lane, trips_to_create, lane.origin_facility, manifest_date)
  end

  private
  def available_vehicles_for(lane)
    attached_vehicles  = []
    return attached_vehicles if lane&.service_provider.blank? || lane.origin_facility.blank?

    attached_vehicles = AttachedVehicle.where(service_receiver_id: lane.service_provider_id)
    attached_vehicles
  end

  def vehicle_types_to_consider_for(lane)
    return [] unless lane&.service_provider.present?
    tcl = [lane.lane_planning_attribute.truck_category] if lane.lane_planning_attribute&.truck_category.present?
    tcl = (lane.service_provider.serviced_truck_categories_for(lane.shipper) || []).map(&:truck_category) if tcl.blank? && lane.shipper.present?
    tcl = lane.service_provider.serviced_truck_categories.map(&:truck_category) if tcl.blank?
    tcl
  end

  #---- Sample response input from trip planning adapter
  # trips_data = [{lr_ids: [5428, 5430], vehicle_type: '9 TON Closed', vehicle_number: 'KA01AB1111'}, 
  #               {lr_ids: [5432],       vehicle_type: '16 TON Open',  vehicle_number: nil}
  #              ]
  #
  def plan_trips_for(lrs, attached_vehicles, vehicle_types)
    trips = []
    return trips unless lrs.present?

    attached_vehicles.each do |vehicle|
      place_lrs_in_vehicle(vehicle, lrs, trips)
      break if lrs.size <= 0
    end
    return trips unless lrs.present? && vehicle_types.present? && can_fit_lr?(vehicle_types.first, lrs.first)

    while (lrs.size > 0)
      place_lrs_in_truck_category(vehicle_types.first, lrs, trips, nil)  #for the time being, multiple trips of same truck type
    end

    trips
  end

  def place_lrs_in_vehicle(vehicle, lrs, trips)
    return unless vehicle&.truck_category.present?
    place_lrs_in_truck_category(vehicle.truck_category, lrs, trips, vehicle.try(&:vehicle).try(&:registration_number))
  end

  def can_fit_lr?(truck_category, lr)
    truck_category.present? && lr.present? &&
      (truck_category.max_weight.to_f == 0 || truck_category.max_weight >= lr.weight_in_tonnes.to_f) &&
      (truck_category.volume_limit.to_f == 0 || truck_category.volume_limit >= lr.volume_in_cft.to_f)
  end

  def place_lrs_in_truck_category(truck_category, lrs, trips, vehicle_number=nil)
    return trips unless can_fit_lr?(truck_category, lrs.first)

    remaining_weight_in_kgs = TranstechHelper.convert_weight(Request::TONNES, truck_category.max_weight.to_f, Request::KGS)
    remaining_volume_in_cft = truck_category.volume_limit.to_f
    remaining_weight_in_kgs = Float::INFINITY if remaining_weight_in_kgs == 0
    remaining_volume_in_cft = Float::INFINITY if remaining_volume_in_cft == 0

    trip = {lrs: [], vehicle_type: truck_category.name, vehicle_number: vehicle_number}

    while (lr = lrs.shift)
      if remaining_volume_in_cft >= lr.volume_in_cft.to_f && remaining_weight_in_kgs >= lr.weight_in_kgs.to_f
        remaining_weight_in_kgs -= lr.weight_in_kgs.to_f
        remaining_volume_in_cft -= lr.volume_in_cft.to_f
        lr_details =  Hash.new
        lr_details[:id] = lr.id
        trip[:lrs] << lr_details
      else
        lrs.unshift(lr)
        break
      end
    end

    trips << trip if trip[:lrs].size > 0
  end

end

