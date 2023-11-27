class RateFinder
  attr_reader   :errors,
                :service_provider, :service_receiver,
                :origin_city, :origin_state, :destination_city, :destination_state, 
                :provided_service_option, :service_option, :serviced_truck_category, :truck_category, 
                :request_date, :vehicle_type, :service_name
  
  def initialize(attributes={})
    @errors = []
    @service_provider = get_company(ServiceProvider, attributes[:vendor_id], attributes[:vendor_code])
    @service_receiver = get_company(Company, attributes[:customer_id], attributes[:customer_code])
    @origin_city, @origin_state = get_city_state(attributes[:origin_city], attributes[:origin_state])
    @destination_city, @destination_state = get_city_state(attributes[:destination_city], attributes[:destination_state])

    set_service(attributes[:service_name])
    set_truck_category(attributes[:vehicle_type])
    set_request_date(attributes[:request_date])
  end

  def valid?
    @errors = []
    @errors.push("Either service provider or service receiver should be specified") if service_provider.blank? && service_receiver.blank?
    @errors.push("Origin city information is missing") if origin_city.blank? || origin_state.blank?
    @errors.push("Destination city information is missing") if destination_city.blank? || destination_state.blank?
    @errors.push("Unable to determine service") if (service_provider.present? && provided_service_option.blank?) || service_option.blank?
    if service_option.try(:is_full_load_service?)
      @errors.push("Unable to determine vehicle type") if (service_provider.present? && serviced_truck_category.blank?) || truck_category.blank?
    end
    @errors.push("Unable to determine request date") if request_date.blank?
    @errors.blank?
  end

  def rates
    ContractObject.new(service_name, vehicle_type).tap do |contracts|
      rules_to_be_considered.map { |r| contracts.add(r) if valid_rule?(r) }
    end
  end


  private
  def valid_rule?(rule)
    within_origin_radius?(rule) && within_destination_radius?(rule)
  end

  def within_origin_radius?(rule)
    return true if rule.origin_radius.to_i <= 0
    lane = Lane.find_by_id(rule.lane_id)
    lane.present? && origin_coordinate.present? && origin_coordinate.lat.present? &&
        lane.is_inside_origin_region?(ShipX::GeoVector.new(lat: origin_coordinate.lat, lng: origin_coordinate.lng))
  end

  def within_destination_radius?(rule)
    return true if rule.destination_radius.to_i <= 0
    lane = Lane.find_by_id(rule.lane_id)
    lane.present? && destination_coordinate.present? && destination_coordinate.lat.present? &&
        lane.is_inside_destination_region?(ShipX::GeoVector.new(lat: destination_coordinate.lat, lng: destination_coordinate.lng))
  end

  def origin_coordinate
    return @origin_coordinate.first unless @origin_coordinate.nil?
    origin_city_record = City.find_by_name(origin_city, origin_state)
    origin_city_record.try(:set_coordinate) 
    @origin_coordinate = [origin_city_record.try(:coordinate)]
    @origin_coordinate.first
  end

  def destination_coordinate
    return @destination_coordinate.first unless @destination_coordinate.nil?
    destination_city_record = City.find_by_name_and_state(destination_city, destination_state)
    destination_city_record.try(:set_coordinate) 
    @destination_coordinate = [destination_city_record.try(:coordinate)]
    @destination_coordinate.first
  end

  def rules_to_be_considered
    return [] unless valid?
    query = Contract.joins(rating_rules: :lane_service)
    query = query.joins('INNER JOIN coordinate_pairs as lane ON lane.id = lane_services.lane_id')
    query = query.joins('INNER JOIN coordinates as origin ON origin.id = lane.origin_coordinate_id')
    query = query.joins('INNER JOIN coordinates as destination ON destination.id = lane.destination_coordinate_id')

    query = query.select('contracts.id AS contract_id').select('contracts.start_date, contracts.end_date')
    query = query.select('contracts.name as contract_name').select('contracts.vendor_id, contracts.customer_id')
    query = query.select('contracts.is_cost_plus_model as is_cost_plus_model').select('contracts.cost_plus_percentage as cost_plus_percentage')

    query = query.select('rating_rules.id AS rating_rule_id').select('rating_rules.charge_type').select('rating_rules.min_charges').select('rating_rules.fixed_charges')
    query = query.select('rating_rules.unit').select('rating_rules.lower_unit_limit').select('rating_rules.higher_unit_limit')
    query = query.select('rating_rules.forward_transportation_charges_per_unit')

    query = query.select('lane.id as lane_id').select('lane.name as lane_name')
    query = query.select('lane.any_location_in_origin_state, lane.any_location_in_origin_city')
    query = query.select('lane.any_location_in_destination_city, lane.any_location_in_destination_state')
    query = query.select('lane.origin_region_radius as origin_radius').select('lane.destination_region_radius as destination_radius')

    query = query.select('origin.coordinatable_type as origin_type').select('origin.coordinatable_id as origin_id')
    query = query.select('origin.city as origin_city').select('origin.state as origin_state')
    query = query.select('destination.coordinatable_type as destination_type').select('destination.coordinatable_id as destination_id')
    query = query.select('destination.city as destination_city').select('destination.state as destination_state')

    query = query.where(customer_id: service_receiver.id) if service_receiver.present?
    query = query.where(vendor_id: service_provider.id) if service_provider.present?
    query = query.where('contracts.start_date <= ?', request_date).where('contracts.end_date >= ?', request_date)
    query = query.where('rating_rules.start_date <= ?', request_date).where('rating_rules.end_date >= ?', request_date)


    if service_provider.present? && provided_service_option.present?
      query = query.where(provided_service_option_id: provided_service_option.id)
    elsif service_option.present?
      query = query.where(provided_service_option_id: service_option.provided_service_option_ids)
    end

    if service_provider.present? && serviced_truck_category.present?
      query = query.where('rating_rules.serviced_truck_category_id' =>  serviced_truck_category.id)
    elsif truck_category.present?
      query = query.where('rating_rules.serviced_truck_category_id' => truck_category.serviced_truck_category_ids)
    end
    query = query.where('lane.origin_region_radius > 0 OR (lane.any_location_in_origin_state = ? AND origin.city = ? AND origin.state = ?) OR (lane.any_location_in_origin_state = ? AND origin.state = ?)', false, origin_city, origin_state, true, origin_state)
    query = query.where('lane.destination_region_radius > 0 OR (lane.any_location_in_destination_state = ? AND destination.city = ? AND destination.state = ?) OR (lane.any_location_in_destination_state = ? AND destination.state = ?)', false, destination_city, destination_state, true, destination_state)
    query.preload(:customer, :vendor)
    query.all
  end


  def get_company(type, company_id, company_code)
    return if company_id.blank? && company_code.blank?
    (company_id.presence && type.find_by_id(company_id)) || 
        (company_code.presence && type.find_by_code(company_code))
  end

  def get_city_state(city_name, state_name)
    return if city_name.blank? || state_name.blank?
    [city_name, State.get_state_name(state_name)]
  end

  def set_service(service_name)
    return if service_name.blank? || (service_provider.blank? && service_receiver.blank?)

    services = service_provider.present? ?  service_provider.provided_service_options_by_name(service_name) : 
                          service_receiver.is_a?(ServiceProvider) && service_receiver.provided_service_options_by_name(service_name) 

    if services.present? && services.size == 1
      @service_name = services.first.name
      @provided_service_option = services.first if service_provider.present?
      @service_option = services.first.service_option
    end
  end

  def set_truck_category(vehicle_type)
    return if vehicle_type.blank? || (service_provider.blank? && service_receiver.blank?)

    trucks = service_provider.present? ?  service_provider.serviced_truck_categories_by_name(vehicle_type) : 
                          service_receiver.is_a?(ServiceProvider) && service_receiver.serviced_truck_categories_by_name(vehicle_type) 

    if trucks.present? && trucks.size == 1
      @vehicle_type = trucks.first.name
      @serviced_truck_category = trucks.first if service_provider.present?
      @truck_category = trucks.first.truck_category
    end
  end
  
  def set_request_date(date)
    begin; @request_date = Date.parse(date); rescue; end
  end
end

class ContractObject
  attr_reader :service_name, :vehicle_type
  XML_ATTRIBUTES = [:contract_name, :effective_start_date, :effective_end_date, 
                      :is_cost_plus_model, :cost_plus_percentage,
                      :vendor_name, :vendor_id, :vendor_code, 
                      :customer_name, :customer_id, :customer_code]
  def initialize(service_name, vehicle_type)
    @service_name = service_name
    @vehicle_type = vehicle_type
    @rules = {}
  end

  def add(rule)
    @rules[rule.contract_id] ||= []
    @rules[rule.contract_id].push(RuleObject.new(rule, vehicle_type))
  end

  def to_xml(options={})
    options[:indent] ||= 2
    xml = options[:builder] ||= Builder::XmlMarkup.new(:indent => options[:indent])
    xml.instruct! unless options[:skip_instruct]
    xml.contracts do 
      @rules.keys.each do |contract_id|
        xml.contract do 
          first_rule = @rules[contract_id].first
          XML_ATTRIBUTES.each do |attr|
            xml.tag!(attr.to_s.gsub("_", "-"), first_rule.send(attr))
          end
          xml.tag!('service-name', service_name)
          xml.rules do 
            @rules[contract_id].each { |rule| rule.to_xml(options.merge(target: xml, skip_instruct: true)) }
          end
        end
      end
    end
  end
end

class RuleObject
  attr_reader :rule, :vehicle_type

  XML_ATTRIBUTES = [:rating_rule_id, :lane_name, :charge_type, :vehicle_type,
                      :origin_facility_id, :origin_facility_name, :origin_facility_code, :origin_city, :origin_state,  :origin_radius,
                      :destination_facility_id, :destination_facility_name, :destination_facility_code, :destination_city, :destination_state, :destination_radius,
                      :rate, :rating_unit, :minimum_charge, :fixed_charges, :lower_limit, :higher_limit]

  def initialize(rule, vehicle_type=nil)
    @rule = rule
    @vehicle_type = vehicle_type
  end

  def contract_name
    rule.contract_name
  end

  def vendor_name
    rule.vendor.try(:name)
  end

  def vendor_id
    rule.vendor.try(:id)
  end

  def vendor_code
    rule.vendor.try(:code)
  end

  def customer_name
    rule.customer.try(:name)
  end

  def customer_id
    rule.customer.try(:id)
  end

  def customer_code
    rule.customer.try(:code)
  end

  def is_cost_plus_model
    rule.is_cost_plus_model == 1 || rule.is_cost_plus_model == true ? true : false
  end

  def cost_plus_percentage
    is_cost_plus_model ? rule.cost_plus_percentage.to_f : 0.00
  end

  def effective_start_date
    rule.start_date
  end
  
  def effective_end_date
    rule.end_date
  end

  def rating_rule_id
    rule.rating_rule_id
  end

  def origin_facility
    return nil if rule.origin_type != 'Facility' || 
                     any_location_in_origin_city? || 
                     any_location_in_origin_state? ||
                     origin_radius > 0
    @origin_facility ||= Facility.find_by_id(rule.origin_id)
  end

  def origin_facility_id
    origin_facility.try(:id)
  end

  def origin_facility_name
    origin_facility.try(:name)
  end

  def origin_facility_code
    origin_facility.try(:code)
  end

  def origin_city
    rule.origin_city unless any_location_in_origin_state?
  end

  def origin_state
    rule.origin_state
  end

  def origin_radius
    rule.origin_radius.to_i
  end

  def any_location_in_origin_city?
    rule.any_location_in_origin_city == 1 ||
      rule.any_location_in_origin_city == true
  end

  def any_location_in_origin_state?
    rule.any_location_in_origin_state == 1 ||
      rule.any_location_in_origin_state == true
  end

  def destination_facility
    return nil if rule.destination_type != 'Facility' ||
                    any_location_in_destination_city? ||
                    any_location_in_destination_state? ||
                    destination_radius > 0
    @destination_facility ||= Facility.find_by_id(rule.destination_id)
  end

  def destination_facility_id
    destination_facility.try(:id)
  end

  def destination_facility_name
    destination_facility.try(:name)
  end

  def destination_facility_code
    destination_facility.try(:code)
  end

  def destination_city
    rule.destination_city unless any_location_in_destination_state?
  end

  def destination_state
    rule.destination_state
  end

  def destination_radius
    rule.destination_radius.to_i
  end

  def any_location_in_destination_city?
    rule.any_location_in_destination_city == 1 ||
      rule.any_location_in_destination_city == true
  end

  def any_location_in_destination_state?
    rule.any_location_in_destination_state == 1 ||
      rule.any_location_in_destination_state == true
  end

  def lane_name
    rule.lane_name
  end

  def charge_type
    rule.charge_type.humanize
  end

  def minimum_charge
    rule.min_charges
  end

  def fixed_charges
    rule.fixed_charges
  end

  def rating_unit
    rule.unit
  end

  def rate
    rule.forward_transportation_charges_per_unit
  end

  def lower_limit
    rule.lower_unit_limit
  end

  def higher_limit
    rule.higher_unit_limit
  end

  def to_xml(options={})
    options[:indent] ||= 2
    xml = options[:builder] ||= Builder::XmlMarkup.new(:indent => options[:indent])
    xml.instruct! unless options[:skip_instruct]
    xml.rule do 
      XML_ATTRIBUTES.each do |attr|
        xml.tag!(attr.to_s.gsub("_", "-"), send(attr))
      end
    end
  end

end
