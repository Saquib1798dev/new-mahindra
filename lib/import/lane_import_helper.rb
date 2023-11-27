class Coordinatable
  attr_accessor :id, :type, :code, :name, :state, :coordinate_id, :coordinatable_str

  def initialize(obj)
    case obj
    when Facility
      self.type = 'Facility'
      self.id = obj.id
      self.code = obj.code
      self.name = obj.name
    when Region
      self.type = 'Region'
      self.id   = obj.id
      self.name = obj.name
    when City
      self.type = 'City'
      self.id = obj.id
      self.name = obj.name
      self.state = obj.state
    end
    self.coordinatable_str = get_coordinatable_str(obj)
    self.coordinate_id = get_coordinate_id(obj) if (obj.present? && defined?(obj.coordinate))
  end

  def get_coordinatable_str(obj)
    "#{obj.class.try(:name)}|#{obj.id}" if obj.present?
  end

  def get_coordinate_id(obj)
    return if obj.blank?
    obj.set_coordinate if obj.present? && obj.coordinate.blank?
    obj.coordinate.try(:id)
  end
end

def from_cache(type, str)
  @cache[type][str] if @cache.try(:[], type).present?
end

def add_to_cache(type, str, obj)
  @cache ||= {}
  @cache[type] ||= {}
  @cache[type][str] ||= obj
end

def cached?(type, str)
  @cache.try(:[], type).present? && @cache[type].keys.include?(str)
end

def populate_origin_coordinate(sp, data)
  facility_coordinate = get_facility_for_code(sp, data[:origin_company_code], data[:origin_facility_code])
  coordinatable = facility_coordinate.present? ? facility_coordinate : get_region_for_name(sp, data[:origin_company_code], data[:origin_region_name])

  if coordinatable.present?
    data[:any_location_in_origin_city] = false
    data[:any_location_in_origin_state] = false
    data[:origin_name] = coordinatable.code.presence || coordinatable.name.presence
    data[:origin_region_radius] = (['Facility', 'Region'].include?(coordinatable.type) && data[:origin_region_radius].to_f > 0) ? data[:origin_region_radius] : nil
  else
    data[:any_location_in_origin_city], data[:any_location_in_origin_state], coordinatable = get_city(sp, data[:origin_city], data[:origin_state])
    data[:origin_name] = data[:any_location_in_origin_city].present? ? coordinatable.try(:name) : coordinatable.try(:state)
    data[:origin_region_radius] = nil
  end
  data[:origin_coordinate_id] = coordinatable.try(:coordinate_id)
  data[:origin_coordinatable_str] = coordinatable.try(:coordinatable_str)
end

def populate_destination_coordinate(sp, data)
  facility_coordinate = get_facility_for_code(sp, data[:destination_company_code], data[:destination_facility_code])
  coordinatable = facility_coordinate.present? ? facility_coordinate : get_region_for_name(sp, data[:destination_company_code], data[:destination_region_name])
  if coordinatable.present?
    data[:any_location_in_destination_city] = false
    data[:any_location_in_destination_state] = false
    data[:destination_name] = coordinatable.code.presence || coordinatable.name.presence
    data[:destination_region_radius] = (['Facility', 'Region'].include?(coordinatable.type) && data[:destination_region_radius].to_f > 0) ? data[:destination_region_radius] : nil
  else
    data[:any_location_in_destination_city], data[:any_location_in_destination_state], coordinatable = get_city(sp, data[:destination_city], data[:destination_state])
    data[:destination_name] = data[:any_location_in_destination_city].present? ? coordinatable.try(:name) : coordinatable.try(:state)
    data[:destination_region_radius] = nil
  end
  data[:destination_coordinate_id] = coordinatable.try(:coordinate_id)
  data[:destination_coordinatable_str] = coordinatable.try(:coordinatable_str)
end

def get_region_for_name(sp,company_code,region_name)
  return nil unless sp.present? && company_code.present? && region_name.present?
  cache_key = "#{sp.id}|#{company_code}|#{region_name}".downcase
  return from_cache(:region, cache_key) if cached?(:region, cache_key)
  if sp.code == company_code
    region = sp.regions.where(name: region_name).first
  else
    company = sp.customers.where(code: company_code).first.presence || sp.vendors.where(code: company_code).first.presence
    region = Region.where(name: region_name).where(company_id: company.id).first if company.present?
  end
  co = Coordinatable.new(region) if region.present?
  add_to_cache(:region, cache_key, co)
  return co
end

def get_facility_for_code(sp, company_code, facility_code)
  return nil unless sp.present? && company_code.present? && facility_code.present?

  cache_key = "#{sp.id}|#{company_code}|#{facility_code}".downcase
  return from_cache(:facility, cache_key) if cached?(:facility, cache_key)

  if sp.code == company_code
    facility = sp.facilities.where(code: facility_code).first
  else
    facility = Facility.where(code: facility_code).where(company_id: sp.customers.where(code: company_code)).first
    if facility.blank?
      other_customers = sp.customers.select(&:shipx_customer?).map { |c| c.customers.where(code: company_code) }.flatten.compact
      facility = Facility.where(company_id: other_customers).where(code: facility_code).first if other_customers.present?
    end
  end
  co = Coordinatable.new(facility) if facility.present?
  add_to_cache(:facility, cache_key, co)
  return co
end

def get_sp_facility_for_code(sp, facility_code)
  return nil unless sp.present? && facility_code.present?

  cache_key = "#{sp.id}|#{facility_code}".downcase
  return from_cache(:sp_facility, cache_key) if cached?(:sp_facility, cache_key)

  facility = sp.facilities.where(code: facility_code).first
  co = Coordinatable.new(facility) if facility.present?
  add_to_cache(:sp_facility, cache_key, co)
  return co
end

def get_city(sp, city_str, state_str)
  return nil unless state_str.present?

  cache_key = "#{sp.id}|#{city_str}|#{state_str}".downcase
  return from_cache(:city, cache_key) if cached?(:city, cache_key)

  is_state = is_city = false
  city = nil

  state = State.get_state_name(state_str)
  if state.present?
    alias_city_str = City.get_city_by_alias(city_str,state) if city_str.present?
    city = City.find_by_state_and_name(state, alias_city_str) if city_str.present?
    if city.present?
      is_city = true 
    elsif city_str.blank? || city_str.downcase == state_str.downcase
      city_name = sp.facilities.select('city').find_by_state(state).try(:city)
      city = city_name.blank? ? city_for_state(state) : City.find_by_state_and_name(state, city_name)
      is_state = true if city.present?
    end
  end

  co = Coordinatable.new(city) if city.present?
  add_to_cache(:city, cache_key, [is_city, is_state, co])
  [is_city, is_state, co]
end

def city_for_state(state)
  return nil if state.blank?
  City.includes(:coordinate).where(state: state).detect{|c| c.coordinate.present?} || City.where(state: state).first
end

=begin
#def get_facility_for_city(sp, city)
#  return nil unless sp.present? && city.present?
#
#  cache_key = "#{sp.id}|city|#{city.name}|#{city.state}"
#  return from_cache(:facility, cache_key) if cached?(:facility, cache_key)
#
#  facility = sp.facilities.find_by_city_and_state(city.name, city.state).presence ||
#           Facility.where(company_id: sp.primary_customer_ids).where(city: city.name).where(state: city.state).first
#
#  add_to_cache(:facility, cache_key, facility)
#  return facility
#end
#
#def get_facility_for_state(sp, state)
#  return nil unless sp.present? && state.present?
#
#  cache_key = "#{sp.id}|state|#{state}"
#  return from_cache(:facility, cache_key) if cached?(:facility, cache_key)
#
#  facility = sp.facilities.find_by_state(state).presence ||
#          Facility.where(company_id: sp.primary_customer_ids).where(state: state).first
#
#  add_to_cache(:facility, cache_key, facility)
#  return facility
#end
#
#
#def get_sp_facility_for_code(sp, facility_code)
#  return nil unless sp.present? && facility_code.present?
#
#  cache_key = "#{sp.id}|#{sp.code}|#{facility_code}".downcase
#  return from_cache(:facility, cache_key) if cached?(:facility, cache_key)
#
#  facility = sp.facilities.where(code: facility_code).first
#  add_to_cache(:facility, cache_key, facility)
#  return facility
#end
=end

=begin
#def get_facility(sp, str)
#  return nil unless str.present?
#  name, is_city, is_state, obj = from_cache(:facility, str.downcase)
#  if is_state.nil?
#    is_city = false
#    is_state = false
#    obj = get_sp_facility(sp, str).presence || 
#      Facility.where(company_id: sp.customer_ids).where(code: str).first.presence || 
#      State.find_by_name(State.get_state_name(str)).presence || 
#      City.find_by_name(str)
#    unless obj.blank?
#      if obj.is_a?(State)
#        name = obj.name
#        obj = sp.facilities.find_by_state(obj.name).presence ||
#                Facility.where(company_id: sp.primary_customer_ids).where(state: obj.name).first.presence
#        is_state = true if obj.present?
#      elsif obj.is_a?(City)
#        name = obj.name
#        obj = sp.facilities.find_by_city_and_state(obj.name, obj.state).presence ||
#                Facility.where(company_id: sp.primary_customer_ids).where(city: obj.name).where(state: obj.state).first.presence
#        is_city = true if obj.present?
#      else
#        name = obj.code.presence || obj.name.presence
#      end
#    end
#    add_to_cache(:facility, str.downcase, [name, is_city, is_state, obj])
#  end
#  [name, is_city, is_state, obj]
#end



def set_any_loc_in_city_state(data)
  if data[:origin_coordinatable_str].present?
    type = data[:origin_coordinatable_str].split("|").first
    if type == 'City'
      if data[:is_origin_state].present?
        data[:any_location_in_origin_state] = true 
      else
        data[:any_location_in_origin_city] = true
      end
    end
  end
  if data[:destination_coordinatable_str].present?
    type = data[:destination_coordinatable_str].split("|").first
    if type == 'City'
      if data[:is_destination_state].present?
        data[:any_location_in_destination_state] = true
      else
        data[:any_location_in_destination_city] = true
      end
    end
  end
end
=end


def get_provided_service_option_id(sp, service_name)
  return nil unless service_name.present?
  cache_key = "#{sp.id}|#{service_name.try(:downcase)}".downcase
  ps_id = from_cache(:service, cache_key)
  if ps_id.blank?
    options = sp.all_provided_service_options.includes(service_option: :service) if sp.present?
    options = options.reject(&:is_disabled)
    matcher = Regexp.new(Regexp.escape(TranstechHelper.sanitize_xlsx_str(service_name).to_s.strip.gsub(/\s+/, " ")).gsub(/\\ /, "\\s+"), true)
    ps_id = options.detect { |ps| ps.name.match(matcher) }.try(:id) if options.present?
    add_to_cache(:service, cache_key, ps_id)
  end
  ps_id
end

def get_lane_service_attr(lane,data)
  Hash.new.tap do |hash|
    hash[:provided_service_option_id] = pso_id_for_lane(lane, data[:provided_service_option_id])
    hash[:transit_days] = data[:transit_days]
    hash[:transit_hours] = data[:transit_hours]
  end
end


def get_lane_truck_type_attr(lane,data)
  Hash.new.tap do |hash|
    hash[:truck_category_id] = data[:truck_category_id]
    hash[:transit_days] = data[:transit_days]
    hash[:transit_hours] = data[:transit_hours]
  end
end

def get_stop_sequence_attr(facility_id, position, pickup, drop, transit)
  Hash.new.tap do |hash|
    hash[:facility_id] = facility_id
    hash[:position] = position
    hash[:is_pickup_point] = pickup.presence || false
    hash[:is_drop_point] = drop.presence || false
    hash[:is_transit_point] = transit.presence || false
  end
end

def get_name(name, origin_name, destination_name)
  name.presence || ("#{origin_name} to #{destination_name}" if origin_name.present? || destination_name.present?).presence
end

def get_lane_attr(data)
  Hash.new.tap do |hash|
    hash[:name] = get_name(data[:name], data[:origin_name], data[:destination_name])
    hash[:origin_coordinatable_str] = data[:origin_coordinatable_str].presence
    hash[:destination_coordinatable_str] = data[:destination_coordinatable_str].presence

    hash[:origin_region_radius] = data[:origin_region_radius].presence
    hash[:destination_region_radius] = data[:destination_region_radius].presence

    hash[:any_location_in_origin_city] = data[:any_location_in_origin_city].presence || false
    hash[:any_location_in_origin_state] = data[:any_location_in_origin_state].presence || false
    hash[:has_origin_attrs] = data[:has_origin_attrs].presence || false
    hash[:any_location_in_destination_city] = data[:any_location_in_destination_city].presence || false
    hash[:any_location_in_destination_state] = data[:any_location_in_destination_state].presence || false
    hash[:has_destination_attrs] = data[:has_destination_attrs].presence || false

    hash[:is_service_lane] = data[:is_service_lane].presence || false
    hash[:is_operation_lane] = data[:is_operation_lane].presence || false
    hash[:is_contract_lane] = data[:is_contract_lane].presence || false

    hash[:is_pickup_lane] = data[:is_pickup_lane].presence || false
    hash[:is_delivery_lane] = data[:is_delivery_lane].presence || false
    hash[:is_line_haul_lane] = data[:is_line_haul_lane].presence || false
    hash[:skip_denormalized_update] = true
    hash[:shipper_id] = data[:shipper].presence || nil

    hash[:enroute_location_type] = data[:enroute_location_type].presence || 'no_enroute_location'
    #hash[:creator_id] = data[:creator_id]
    #hash[:updater_id] = data[:updater_id]
  end
end

def get_update_attrs(data)
  Hash.new.tap do |hash|
    [:is_service_lane, :is_operation_lane, :is_contract_lane, :is_pickup_lane, :is_delivery_lane, :is_line_haul_lane, :origin_region_radius, :destination_region_radius].each do |attr|
      hash[attr] = data[attr] if data[attr].present?
    end
    hash[:skip_denormalized_update] = true
    #hash[:updater_id] = data[:updater_id]
  end
end

def match_origin_pins(lane, data)
  lane_origin_pins = lane.send(:origin_include_pins).map(&:pin).compact.presence || []
  data_origin_pins = data[:origin_pins].presence || []
  (lane_origin_pins.present? == data_origin_pins.present?)
end

def match_destination_pins(lane, data)
  lane_destination_pins = lane.send(:destination_include_pins).map(&:pin).compact.presence || []
  data_destination_pins = data[:destination_pins].presence || []
  (lane_destination_pins.present? == data_destination_pins.present?)
end

def get_matching_lane(lanes, data)
  return nil if lanes.blank?
  attrs = [:origin_coordinate_id, :destination_coordinate_id, :any_location_in_origin_city, :any_location_in_origin_state, :any_location_in_destination_city, :any_location_in_destination_state]
  lanes = lanes.select(&:is_contract_lane?) if data[:is_contract_lane].present?
  if data[:is_contract_lane] && data[:name].present?
    lanes = lanes.reject { |lane| attrs.detect { |attr| data[attr].present? && lane.send(attr) != data[attr] } }
    lanes = lanes.select { |lane| lane.origin_region_radius.to_f.round(2) == data[:origin_region_radius].to_f.round(2) &&
                                     lane.destination_region_radius.to_f.round(2) == data[:destination_region_radius].to_f.round(2) }
    lanes = lanes.select { |lane| lane.shipper_id.blank? || lane.shipper_id == data[:contract_customer_id].to_i } if data[:contract_customer_id].present?
    lanes.last
#  elsif data[:is_service_lane]
#    lanes = lanes.select(&:is_service_lane?) if data[:is_service_lane].present?
#     lanes.detect do |lane|
#      attrs.detect { |attr| lane.send(attr).presence != data[attr].presence }.blank? &&
#        lane.shipper_id.presence == data[:shipper].presence &&
#        match_origin_pins(lane, data) &&
#        match_destination_pins(lane, data) && match_service_and_stops(lane, data)
#      end
  else
    lanes = lanes.sort_by {|l| l.is_service_lane? ? 0 : 1 } if data[:is_service_lane].present?
    lanes.detect do |lane|
      attrs.detect { |attr| lane.send(attr).presence != data[attr].presence }.blank? &&
        lane.origin_region_radius.to_f.round(2) == data[:origin_region_radius].to_f.round(2) &&
        lane.destination_region_radius.to_f.round(2) == data[:destination_region_radius].to_f.round(2) &&
        lane.shipper_id.presence == data[:shipper].presence &&
        match_origin_pins(lane, data) &&
        match_destination_pins(lane, data) &&
	(data[:is_service_lane].blank? || (is_lane_selectable_for_service_lane?(lane, data) && match_service_and_stops(lane, data)))
    end
  end
end

def create_lane!(sc, data)
  lane = sc.lanes.create!(get_lane_attr(data))
  create_addnl_attr_for(lane, data)
  lane
end

def create_addnl_attr_for(lane, data)
  if data[:origin_pins].present?
    data[:origin_pins].each do |pin|
      pin = pin.try(:strip).presence
      lane.lane_addnl_attrs.create!(location_type: 'origin', include: true, pin: pin) if pin.present?
    end
  end
  if data[:destination_pins].present?
    data[:destination_pins].each do |pin|
      pin = pin.try(:strip).presence
      lane.lane_addnl_attrs.create!(location_type: 'destination', include: true, pin: pin) if pin.present?
    end
  end
end

def update_lane!(lane, data)
  lane.update_attributes!(get_update_attrs(data))
  lane.origin_addnl_attrs.map(&:destroy) if data[:origin_pins].present?
  lane.destination_addnl_attrs.map(&:destroy) if data[:destination_pins].present?
  create_addnl_attr_for(lane, data) if data[:origin_pins].present? || data[:destination_pins].present?
end

def get_lane(sc, data)
  if data[:name].present?
    lanes = Lane.where(service_provider_id: sc.id).where(name: data[:name]).order('coordinate_pairs.id desc')
  else
    lanes = Lane.where(service_provider_id: sc.id).where(origin_coordinate_id: data[:origin_coordinate_id]).where(destination_coordinate_id: data[:destination_coordinate_id]).
                  where(any_location_in_origin_city: data[:any_location_in_origin_city]).where(any_location_in_origin_state: data[:any_location_in_origin_state]).
                  where(any_location_in_destination_city: data[:any_location_in_destination_city]).where(any_location_in_destination_state: data[:any_location_in_destination_state]).
                  where(shipper_id: data[:shipper]).
                  order('coordinate_pairs.id desc')
  end
  get_matching_lane(lanes, data)
end

def get_shipx_customer(sp, data)
  service_receiver = Company.where(code: data[:customer_code]).try(:first) if data[:customer_code].present?
  !sp.shipx_customer? && service_receiver.try(:shipx_customer?) ? service_receiver : sp
end

def get_or_create_lane(sp, data, _lane)
  sc = get_shipx_customer(sp, data)
  lane = _lane.present? ? _lane : get_lane(sc, data)
  lane.present? ? update_lane!(lane, data) : (lane = create_lane!(sc, data))
  lane
end

def pso_id_for_lane(lane, in_pso_id)
  cache_key = "#{in_pso_id}|#{lane.service_provider_id}".downcase
  return from_cache(:pso, cache_key) if cached?(:pso, cache_key)
  in_pso = ProvidedServiceOption.find_by_id(in_pso_id)
  if in_pso.blank? || lane.blank? || in_pso.provided_service.try(:service_provider_id) == lane.service_provider_id
    out_pso_id = in_pso_id
  else
    out_pso_id = lane.service_provider.provided_service_options.where(service_option_id: in_pso.service_option_id).first.try(:id) if lane.service_provider.present?
    out_pso_id = out_pso_id.presence || in_pso_id
  end
  add_to_cache(:pso, cache_key, out_pso_id)
  out_pso_id
end

def create_service_if_required(lane, data, for_truck_tranit_time = false )
  return unless data[:provided_service_option_id].present?
  pso_id = pso_id_for_lane(lane, data[:provided_service_option_id])
  service = lane.lane_services.where(provided_service_option_id: pso_id).first 

  return create_lane_truck_type_and_lane_service(service, lane, data) if for_truck_tranit_time && data[:truck_category_id].present?

  if service.blank?
    service = lane.lane_services.create!(get_lane_service_attr(lane,data)) 
  else
    service.update_attributes!(transit_days: data[:transit_days], transit_hours: data[:transit_hours]) if data[:transit_days].to_i > 0 || data[:transit_hours].to_i > 0
  end
  service
end

def create_lane_truck_type_and_lane_service(service, lane, data )
  lane_truck_type =  service.lane_truck_types.find_by_truck_category_id(data[:truck_category_id]) if service.present?

  if service.blank?
    pso_id = pso_id_for_lane(lane, data[:provided_service_option_id])
    service = lane.lane_services.create!(provided_service_option_id: pso_id, transit_days: 0, transit_hours: 0)
    service.lane_truck_types.create!(get_lane_truck_type_attr(lane,data))
   elsif lane_truck_type.blank?
     service.lane_truck_types.create!(get_lane_truck_type_attr(lane,data))
   else
     lane_truck_type.update_attributes!(transit_days: data[:transit_days], transit_hours: data[:transit_hours]) if data[:transit_days].to_i > 0 || data[:transit_hours].to_i > 0
  end
  service
end

def match_service_and_stops(lane,data)
  pso_id = pso_id_for_lane(lane, data[:provided_service_option_id]) if data[:provided_service_option_id].present?
  l_service = lane.lane_services.detect { |ls| ls.provided_service_option_id == pso_id } if pso_id.present?
  return true if l_service.present?

  new_stops = [data[:origin_hub_id].presence, data[:transit_hub_ids].try(:compact).presence, data[:destination_hub_id].presence].compact.flatten.uniq
  current_stops = lane.stop_sequences.order(:position).select(:facility_id).map(&:facility_id)
  return new_stops == current_stops
end

def is_lane_selectable_for_service_lane?(lane, data)
  return true if lane.is_service_lane?

  new_stops = [data[:origin_hub_id].presence, data[:transit_hub_ids].try(:compact).presence, data[:destination_hub_id].presence].compact.flatten.uniq
  return false if new_stops.present?

  current_stops = lane.stop_sequences.order(:position).select(:facility_id).map(&:facility_id)
  current_stops.blank?
end

def create_stops_if_required(lane, data)
  new_stops = [data[:origin_hub_id].presence, data[:transit_hub_ids].try(:compact).presence, data[:destination_hub_id].presence].compact.flatten.uniq
  return unless new_stops.present?

  static_route = lane.static_route
  if static_route.present?
    current_stops = static_route.stop_sequences.order(:position).select(:facility_id).map(&:facility_id)
    return if new_stops == current_stops
    static_route.stop_sequences.map(&:destroy)
  else
    static_route = lane.create_static_route!
  end

  position = 10
  new_stops.each do |stop_id|
    static_route.stop_sequences.create!(get_stop_sequence_attr(stop_id, position, false, false, true))
    position += 10
  end
end

def add_or_modify_lane(sp, data, lane=nil, for_truck_tranit_time = false)
  lane = get_or_create_lane(sp, data, lane)
  lane_service = create_service_if_required(lane, data, for_truck_tranit_time)
  create_stops_if_required(lane, data)
  lane.set_denormalized_city_state!
  lane_service
end
