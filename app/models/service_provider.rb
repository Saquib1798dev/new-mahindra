require 'memoist'
class ServiceProvider < Company
  extend Memoist
  # extend ActiveSupport::Memoizable
  include AASM

  #=============================================#
  has_associated_audits
  aasm :column => :state do
    state          :created, :initial => true
    state          ACTIVE_STATE
    state          :suspended
    state          :rejected

    event          :approve do
      transitions       :from => :created,                  :to => ACTIVE_STATE
    end
    event          :suspend do
      transitions       :from => [ACTIVE_STATE, :created],  :to => :suspended
    end
    event          :activate do
      transitions       :from => :suspended,                :to => ACTIVE_STATE
    end
    event          :decline do
      transitions       :from => [:created, ACTIVE_STATE, :suspended], :to => :rejected
    end
  end
  #=============================================#


  has_many :serviced_states
  has_many :lanes, -> { includes(:origin_coordinate, :destination_coordinate, :lane_addnl_attrs, :stop_sequences) }, 
         dependent: :destroy
  has_many :service_lanes, -> { where({ is_service_lane: true })},                   class_name: 'Lane'
  has_many :all_provided_services,            :dependent => :destroy, class_name: 'ProvidedService'
  has_many :provided_services,
         -> { 
           joins(service: :service_category)
           .where(service_categories: { category_type: ServiceCategory::TYPE_TRANSPORTATION })
           .includes(service: :service_category) 
         },
         dependent: :destroy 
  has_many :provided_transportation_services, 
         -> { 
           joins(service: :service_category)
           .where(service_categories: { category_type: ServiceCategory::TYPE_TRANSPORTATION })
           .includes(service: :service_category)
         }, 
         dependent: :destroy, 
         class_name: 'ProvidedService' 
  has_many :provided_supplementary_services, 
         -> { 
           joins(service: :service_category)
           .where(service_categories: { category_type: ServiceCategory::TYPE_SUPPLEMENTARY })
           .includes(service: :service_category)
         }, 
         dependent: :destroy, 
         class_name: 'ProvidedService'
  has_many :serviced_truck_categories,
    -> { includes(:truck_category) },
         dependent: :destroy

  has_many :quote_service_provider_responses, :dependent => :destroy
  has_many :proposal_responses,               :dependent => :destroy
  has_many :quotes,                           :through   => :quote_service_provider_responses
  has_many :proposal_requests,                :through   => :proposal_responses, :source => 'request'
  #has_many  :responses,                       :dependent => :destroy
  #has_many  :requests,                        :through => :responses
  has_many  :lane_service_providers,           :dependent => :destroy
  has_one  :rating # for now
  has_many :message_details,                  :as => :messageable
  has_many :lrs
  has_many :transport_orders
  has_many :incoming_challans,                :class_name => 'Challan'
  has_many :manifests
  has_many :attached_vehicles
  #has_many :procurement_requests,             :class_name => 'Request', :foreign_key => 'requester_id', :dependent => :destroy # shipper_id here means whoever is requesting
  #has_many :company_relations,                :class_name => 'CompanyRelation', :foreign_key => 'second_company_id'
  has_many :lane_services, -> { includes(:lane, :provided_service_option) },
         through: :lanes
  has_many :all_provided_service_options,     through: :all_provided_services, source: :provided_service_options
  has_many :provided_service_options, -> { includes(service_option: { service: :service_category }).references(service_option: { service: :service_category }) }, 
  through: :provided_services

  has_many :provided_transportation_service_options, 
  -> { includes(service_option: { service: :service_category }) },
         through: :provided_transportation_services,
         source: :service_option
  has_many :provided_supplementary_service_options, -> { includes(service_option: { service: :service_category }).references(service_option: { service: :service_category }) },
         through: :provided_supplementary_services,
         source: :provided_service_options
  has_many :supplementary_service_orders
  #=============================================#

  accepts_nested_attributes_for :serviced_states, :allow_destroy => true
  accepts_nested_attributes_for :serviced_truck_categories, :allow_destroy => true
  accepts_nested_attributes_for :provided_services
  before_save :delete_unselected_serviced_truck_categories
  #=============================================#

  def self.all_active
    self.find_all_by_state(ACTIVE_STATE.to_s)
  end

  def self.service_providers(company = nil)
    if company
      company.allowed_service_providers
    else
      self.all_active
    end
  end

  def is_allowed_to_serve?(shipper)
    return false if shipper.blank?
    return find_company_chain_from(shipper).present?
  end


  def service_provider_dashboard_quotes(page, _facility_ids) # We can delete this bcz user level filter is done but it may be break somthing (senthil 12/02/2018)
    dashboard_responses = QuoteServiceProviderResponse.where(*condition_for_sp_dashboard_quotes(_facility_ids)).
                                                       order('id ASC').
                                                       includes(include_for_sp_dashboard_quotes).paginate(:page => page)

    quotes = Quote.where(id: dashboard_responses.pluck('request_id'))
    dashboard_quotes = quotes.where('requests.is_booked = ? OR status NOT IN (?)', false, [CLOSED, CANCELED])
    # dashboard_quotes = quotes.select { |quote| !(quote.is_booked? ||  quote.is_closed_or_canceled?) } # all the open quotes
    rejected_quotes  = quotes.select { |quote| (quote.is_booked? && quote.booked_with_service_provider != self && quote.reject_delay_met?) ||
                                                quote.is_closed?   } # all the closed ones which meets reject visibility criteria

    #[dashboard_quotes.uniq, rejected_quotes.uniq.sort_by(&:created_by).reverse, dashboard_responses]
    [dashboard_quotes.uniq, rejected_quotes.uniq, dashboard_responses]
  end

  def service_provider_booking_dashboard_quotes(page, _facility_ids=nil) # We can delete this bcz user level filter is done but it may be break somthing (senthil 12/04/2018)
    booking_dashboard_responses = QuoteServiceProviderResponse.where(condition_for_sp_booking_dashboard_quotes(_facility_ids)).
                                                               order('id ASC').
                                                               includes(include_for_sp_booking_dashboard_quotes).paginate(:page => page)
    booking_dashboard_quotes = Quote.where(id: booking_dashboard_responses.pluck('request_id'))
    [booking_dashboard_quotes, booking_dashboard_responses]
  end

  # TODO OLD code, remove this method.
  def find_contact_emails(quote_origin, quote_destination)
    # TODO Hack to accommodate our city data filtering problems, currently we
    # do not have data in correct format.
    origin      = quote_origin.split(',')[0]
    destination = quote_destination.split(',')[0]
    contact_facility = self.facilities.find_by_city(origin) ||
                       self.facilities.find_by_city(destination)
    emails = []
    if contact_facility
      emails.push(contact_facility.primary_facility_user ? contact_facility.primary_facility_user.email : contact_facility.users.first.try(:email))
    end
    emails.push( self.primary_facility.primary_facility_user ? self.primary_facility.primary_facility_user.email : self.primary_facility.users.first.email)
    emails.uniq.join(', ')
  end

  def build_serviced_states
    if serviced_states.empty? # ie, called for the very first time
      facility_states = all_facility_states
      ::State.where(:country_code => country_codes).each do |s|
        if facility_states.include?(s)
          self.serviced_states.build(:state_id => s.id, :service_type => ServicedState::SERVICE_TYPE_FULL)
        else
          self.serviced_states.build(:state_id => s.id, :service_type => ServicedState::SERVICE_TYPE_NA)
        end
      end
    else
      serviced_states
    end
  end

  def create_serviced_state(facility)
   if serviced_states.present?
    ServiceProvider.transaction do
      facility_state = [facility].reject{|f| f.state.nil?}.map{|f| f.state }.uniq.map{|s| ::State.find_by_name(s)}.last
      return true if facility_state.blank? || serviced_states.map(&:state_id).include?(facility_state.id)

      states = State.where(:country_code => country_codes)
       _service_type  = states.include?(facility_state) ? ServicedState::SERVICE_TYPE_FULL : ServicedState::SERVICE_TYPE_NA
       serviced_state = self.serviced_states.build(:state_id => facility_state.id, :service_type => _service_type)
       serviced_state.save
     end
    end
  end

  def destroy_serviced_state(facility)
    ServiceProvider.transaction do
      facility_state = [facility].reject{|f| f.state.nil?}.map{|f| f.state }.uniq.map{|s| ::State.find_by_name(s)}.last
      return nil unless facility_state.present? && serviced_states.map(&:state_id).include?(facility_state.id)

      return nil if all_facility_states.include?(facility_state)

      serviced_state = self.serviced_states.where(:state_id => facility_state.id).last
      serviced_state.destroy if serviced_state.present?
     end
  end

  def build_full_type_serviced_states
    if serviced_states.empty? # ie, called for the very first time
      ::State.where(:country_code => country_codes).each do |s|
        self.serviced_states.build(:state_id => s.id, :service_type => ServicedState::SERVICE_TYPE_FULL)
      end
    else
      serviced_states
    end
  end

  def build_serviced_truck_categories
    process_exisiting_serviced_truck_categories

    all_truck_category_ids = TruckCategory.order("name ASC").all.collect { |t| t.id }
    existing_truck_category_ids = serviced_truck_categories.collect { |t| t.truck_category.id }

    truck_categories_to_be_build = all_truck_category_ids - existing_truck_category_ids
    all_truck_category_ids.each do |truck_category_id|
      if truck_categories_to_be_build.include?(truck_category_id)
        self.serviced_truck_categories.build(:truck_category_id => truck_category_id, :should_be_saved_in_db => false)
      end
    end
  end

  def build_vendor_serviced_truck_categories(company_id)
    process_exisiting_serviced_truck_categories
    company = Company.find_by_id(company_id)
    if company.is_a?(ServiceProvider)
      company_truck_category_ids = company.serviced_truck_categories.collect { |t| t.truck_category.id }
    else
      company_truck_category_ids = company.subscribed_truck_categories.collect { |t| t.truck_category.id }
    end
    existing_truck_category_ids = serviced_truck_categories.collect { |t| t.truck_category.id }

    vendor_truck_categories_to_be_build = company_truck_category_ids - existing_truck_category_ids
    company_truck_category_ids.each do |truck_category_id|
      if vendor_truck_categories_to_be_build.include?(truck_category_id)
        self.serviced_truck_categories.build(:truck_category_id => truck_category_id, :should_be_saved_in_db => false)
      end
    end
  end

  def build_available_provided_services
    process_exisiting_provided_services
    all_service_ids = Service.services_for_category(ServiceCategory::TYPE_TRANSPORTATION).collect { |t| t.id }
    provided_service_ids = provided_services.collect { |t| t.service.id }

    provided_services_to_be_build = all_service_ids - provided_service_ids
    all_service_ids.each do |service_id|
      if provided_services_to_be_build.include?(service_id)
        self.provided_services.build(:service_id => service_id, :should_be_saved_in_db => false)
      end
    end
  end

  def build_available_vendor_provided_services(company_id)
    process_exisiting_provided_services
    company = Company.find_by_id(company_id)
    if company.is_a?(ServiceProvider)
      company_service_ids = company.provided_services.collect { |t| t.service.id }
    else
      company_service_ids = company.subscribed_services.collect { |t| t.service.id }
    end
    vendor_provided_service_ids = provided_services.collect { |t| t.service.id }

    vendor_provided_services_to_be_build = company_service_ids - vendor_provided_service_ids
    company_service_ids.each do |service_id|
      if vendor_provided_services_to_be_build.include?(service_id)
        self.provided_services.build(:service_id => service_id, :should_be_saved_in_db => false, outsourced: false)
      end
    end
  end

  def build_available_provided_supplementary_services(category_type = ServiceCategory::TYPE_SUPPLEMENTARY)
    process_existing_provided_supplementary_services
    all_service_ids = Service.services_for_category(category_type).collect { |t| t.id }
    provided_supplementary_service_ids = provided_supplementary_services.collect { |t| t.service.id }
    supplementary_services_still_to_be_provided = all_service_ids - provided_supplementary_service_ids
    all_service_ids.each do |service_id|
      if supplementary_services_still_to_be_provided.include?(service_id)
        self.provided_supplementary_services.build(:service_id => service_id, :should_be_saved_in_db => false)
      end
    end
  end
  def build_available_vendor_provided_supplementary_services(company_id)
    process_existing_provided_supplementary_services
    company = Company.find_by_id(company_id)
    if company.is_a?(ServiceProvider)
      company_service_ids = company.provided_supplementary_services.collect{|t| t.service.id}
    else
      company_service_ids = company.subscribed_supplementary_services.collect { |t| t.service.id }
    end
    provided_supplementary_services = self.provided_supplementary_services.select{|p| company_service_ids.include?(p.service_id) } 
    vendor_provided_supplementary_service_ids = provided_supplementary_services.collect{|t| t.service_id}
    vendor_supplementary_services_still_to_be_provided= company_service_ids - vendor_provided_supplementary_service_ids
    company_service_ids.each do |service_id|
      if vendor_supplementary_services_still_to_be_provided.include?(service_id)
        self.provided_supplementary_services.build(:service_id => service_id, :should_be_saved_in_db => false, outsourced: false)
      end
    end
  end

  def all_facility_states
    facilities.reject{|f| f.state.nil?}.map{|f| f.state }.uniq.map{|s| ::State.find_by_name(s)}
  end

  def find_lanes_for(facility)
    lanes.where(is_operation_lane: true).select { |lane| lane.unique_points(false).include?(facility.id) }
  end

  def find_lane_services_for(facility)
    lane_services.select { |ls| ls.lane.origin_facility_id == facility.id }
  end

  def eligible?(request,customer = request.requester)
    begin
      start_time = Time.current
      # Even if this is checked in quote, retain here as this method must be independently usable.
      # as regards performance, it should be ok as company relations is already preloaded in request.

      if holds.present?
        logger.info "########### Request #{request.id} #{name} **REJECTED** because Its on Held"
        return false
      end

      if !is_allowed_to_serve?(customer)
        logger.info "########### Request #{request.id} #{name} **REJECTED** because not allowed to serve"
        return false
      end

      if request.is_ftl?
        categories = select_truck_categories(request)
        if categories.empty?
          logger.info "########### Request #{request.id} #{name} **REJECTED** because doesnt have truck combination "
          return false
        end
      end

      _psos = provided_service_options_for_request(request)
      if _psos.empty?
        logger.info "########### Request #{request.id} #{name} *REJECTED* because doesnt have this service"
        return false
      end

      ###########################################
      origin_state_id = ::State.find_by_name(request.origin_state).try(:id)
      origin_serviced_state = ServicedState.find_by_service_provider_id_and_state_id(id, origin_state_id) if origin_state_id.present?

      destination_state_id = ::State.find_by_name(request.destination_state).try(:id)
      destination_serviced_state = ServicedState.find_by_service_provider_id_and_state_id(id, destination_state_id) if destination_state_id.present?

      if origin_serviced_state.blank? || destination_serviced_state.blank?
        logger.info "########### Request #{request.id} #{name} *REJECTED* because doesnt have serviced states. "
        return false
      else
        if origin_serviced_state.no_service? || destination_serviced_state.no_service?
          logger.info "########### Request #{request.id} #{name} *REJECTED* because doesnt service these state |origin #{origin_serviced_state.service_type}| destination #{destination_serviced_state.service_type}"
          return false
        elsif origin_serviced_state.full_service? && destination_serviced_state.full_service?
          logger.info "########### Request #{request.id} #{name}  *ACCEPTED* because serves in full origin and destination state"
          return true
=begin
          if has_facility_in_same_state?(request.origin_coordinate, check_ship_from=true)
            logger.info "########### Request #{request.id} #{name}  *ACCEPTED* because serves in full origin and destination state"
            return true
          else
            logger.info "########### Request #{request.id} #{name}  *REJECTED* because no pickup branch in origin state"
            return false
          end
=end
        elsif origin_serviced_state.only_lane_cities? || destination_serviced_state.only_lane_cities?
          request_arc = request.arc
          origin_data = request.origin_data_for_lane_matching
          destination_data = request.destination_data_for_lane_matching

          generic_lanes(request, _psos).each do |lane|
            if (lane.is_selectable?(request_arc, origin_data, destination_data))
              logger.info "########### Request #{request.id} #{name} *ACCEPTED* because serves this lane #{lane.name}"
              return true
            end
          end

          contract_lanes(request, _psos, customer).each do |lane|
            if (lane.is_selectable?(request_arc, origin_data, destination_data))
              logger.info "########### Request #{request.id} #{name} *ACCEPTED* because serves this lane #{lane.name}"
              return true
            end
          end
        end
      end

      logger.info "########### Request #{request.id} #{name}  *REJECTED* no condition was met."
      return false
    ensure
      end_time = Time.current
      logger.debug("eligible? -" + (end_time - start_time).to_s)
    end
  end

  def contract_lanes(request, psos=nil, customer = request.requester )
    psos = provided_service_options_for_request(request) if psos.nil?
    pso_ids = psos.map { |pso| pso.rateable_provided_service_option_id }.compact.uniq
    last_customer_id_in_chain = find_company_chain_from(customer).try(:last).try(:id)
    customer_ids_to_check_contracts =  [request.requester_id, customer.id, last_customer_id_in_chain].uniq.compact

    contracts = customer_contracts.where(customer_id: customer_ids_to_check_contracts).
                 valid_for_date(request.ready_for_pickup_at.to_date).
                 where(provided_service_option_id: pso_ids).
                 includes(rating_rules: { lane_service: :lane })

=begin
#    applicable_service_ids = psos.map(&:service_id)
#    contracts = customer_contracts.where(customer_id: customer_ids_to_check_contracts).select do |contract|
#                  contract.start_date <= request.ready_for_pickup_at.to_date &&
#                    contract.end_date >= request.ready_for_pickup_at.to_date &&
#                    applicable_service_ids.include?(contract.try(:provided_service_option).try(:service_option).try(:service_id))
#                end.flatten
#    _contract_lanes = contracts.map { |c| c.rating_rules.where(charge_type: RatingRule::FREIGHT_CHARGE).map(&:lane) }.flatten.compact.uniq
=end
    _contract_lanes = contracts.map { |c| c.rating_rules.select { |r| r.charge_type == RatingRule::FREIGHT_CHARGE }.map(&:lane) }.flatten.compact.uniq
    logger.info "############ Number of contract Lanes inspected = #{_contract_lanes.length} #{_contract_lanes.map(&:id)}"
    _contract_lanes
  end

  def generic_lanes(request, psos=nil)
    psos = provided_service_options_for_request(request) if psos.nil?
    _generic_lanes = lane_services.where(provided_service_option_id: psos).map(&:lane).uniq
    logger.info "############ Number of generic Lanes inspected = #{_generic_lanes.length} #{_generic_lanes.map(&:id)}"
    _generic_lanes
  end

=begin
#  def lane_services_to_inspect(request, psos=nil) )
#    applicable_service_ids = psos.map(&:service_id)
#
#    lane_services.select do |lane_service|
#      applicable_service_ids.include?(lane_service.provided_service_option.service_option.service_id)
#    end
#  end
=end

  def select_truck_categories(request)
    begin
      start_time = Time.current
      categories = []
      serviced_truck_categories.each do |stc|
        tc = stc.truck_category
        if request.is_ftl? && tc.present?
          ok = request.truck_type_id == tc.truck_type_id && request.truck_size_id == tc.truck_size_id
          categories.push(tc) if ok
        end
      end
      return categories
    ensure
      end_time = Time.current
      logger.debug("select_truck_categories -" + (end_time - start_time).to_s)
    end
  end

  def provided_service_options_for_request(request)
    _psos = provided_service_options.includes(provided_service: :service, service_option: :service)
    if request.service_option_id.present?
      _psos = _psos.where(service_option_id: request.service_option_id)
    elsif request.is_ftl? || request.is_a?(ProposalRequest)
      _psos = _psos.select(&:is_full_load_service?)
    else
      _psos = _psos.select { |pso| pso.try(:is_part_load_service?) || can_convert_to_ftl_request?(request) }
    end

    _psos = _psos.select { |pso| pso.is_full_load_service? || pso.provided_service.in_weight_range?(request.chargable_weight_in_kgs.to_f) }
    _psos = _psos.reject(&:is_hub_and_spoke?) if _psos.detect(&:is_hub_and_spoke?).present? &&
                                                  closest_facility(request.destination_coordinate,ShipX::Constants::MAX_ALLOWED_DISTANCE_TO_LOAD_STOP_FROM_NEAREST_FACILITY).blank?

    _psos
  end

=begin
#  def select_services(request)
#    begin
#      start_time = Time.current
#      if request.service_option.present?
#        services = services_provided_for(request.service_option, request.chargable_weight_in_kgs)
#      elsif request.is_ftl? || request.is_a?(ProposalRequest)
#        services = ftl_services
#      else
#        services = can_convert_to_ftl_request?(request) ? ftl_services : []
#        partial_provided_services.each do |provided_service|
#          service = provided_service.service
#          if provided_service.in_weight_range?(request.chargable_weight_in_kgs)
#            services.push(service)
#          end
#        end
#      end
#      unless services.select{|service| service.is_hub_and_spoke }.empty?
#        destination_facility = closest_facility(request.destination_coordinate,ShipX::Constants::MAX_ALLOWED_DISTANCE_TO_LOAD_STOP_FROM_NEAREST_FACILITY)
#        if destination_facility.nil? then
#          services.reject!{|service| service.is_hub_and_spoke }
#        end
#      end
#      services
#    ensure
#      end_time = Time.current
#      logger.debug("select_services -" + (end_time - start_time).to_s)
#    end
#
#  end
=end

  def services_provided_for(service_option, weight_in_kgs=nil)
    if weight_in_kgs.blank? || service_option.is_full_load_service?
      provided_service_options.select{|pso| pso.service_option == service_option}.map{|pso| pso.service_option.service}
    else
      provided_service_options.select{|pso| pso.service_option == service_option && pso.provided_service.in_weight_range?(weight_in_kgs) }.map{|pso| pso.service_option.service}
    end
  end

  def ftl_provided_services(source='all', service_for= ProvidedService::BOTH_SIDE)
    sourcing_clause = source == 'outsourced' ? {outsourced: true} : source == 'insourced' ? {outsourced: false} : {}
    service_for_clause = service_for == ProvidedService::BOTH_SIDE ? [ProvidedService::BUY_SIDE, ProvidedService::SELL_SIDE, ProvidedService::BOTH_SIDE] : (service_for == ProvidedService::BUY_SIDE ? [ProvidedService::BUY_SIDE,ProvidedService::BOTH_SIDE] : [ProvidedService::SELL_SIDE,ProvidedService::BOTH_SIDE])
    provided_services.includes([{ service: [:service_category] }, :provided_service_options]).where(sourcing_clause).where(service_for: service_for_clause).select { |ps| ps if ps.transportation_service? && ps.service.is_full_load }
  end

  def ftl_provided_service
    ftl_provided_services.first
  end

  def partial_provided_services(source='all', service_for= ProvidedService::BOTH_SIDE)
    sourcing_clause = source == 'outsourced' ? {outsourced: true} : source == 'insourced' ? {outsourced: false} : {}
    service_for_clause = service_for == ProvidedService::BOTH_SIDE ? [ProvidedService::BUY_SIDE, ProvidedService::SELL_SIDE, ProvidedService::BOTH_SIDE] : (service_for == ProvidedService::BUY_SIDE ? [ProvidedService::BUY_SIDE,ProvidedService::BOTH_SIDE] : [ProvidedService::SELL_SIDE,ProvidedService::BOTH_SIDE])
    provided_services.includes([{ service: [:service_category] }, :provided_service_options]).where(sourcing_clause).where(service_for: service_for_clause).select { |ps| ps if ps.transportation_service? && ps.service.is_partial_load }
  end

  def ftl_services
    ftl_provided_services.collect { |ps| ps.service }
  end

  def ftl_service
    ftl_services.first
  end

  def partial_provided_service
    partial_provided_services.first
  end

  def partial_services
    partial_provided_services.collect(&:service).uniq
  end

  def partial_service
    partial_services.first
  end

  def provided_services_for_transportation(is_full_load=nil, source='all', service_for= ProvidedService::BOTH_SIDE)
    if is_full_load.nil?
      (partial_provided_services(source, service_for) + ftl_provided_services(source, service_for)).uniq
    elsif is_full_load
      ftl_provided_services(source, service_for)
    else
      partial_provided_services(source, service_for)
    end
  end

  def all_provided_service_options_for
    @all_provided_service_options_for ||= all_provided_service_options.where(is_disabled: false).preload(service_option: {service: :service_category}, provided_service: {service: :service_category })
  end

  def all_provided_service_options_with_code_and_desc
    list = all_provided_service_options
    list.reject(&:is_disabled).map{ |pso| [ pso.display_service_code_and_desc ,pso.id] }.unshift(['Select', nil])
  end

  def provided_service_options_for(transportation=nil, is_full_load=nil, source='all', service_for= ProvidedService::BOTH_SIDE)
    sourcing_clause = source == 'outsourced' ? {"provided_services.outsourced" => true} : source == 'insourced' ? {"provided_services.outsourced" => false} : {}
    list = transportation ? provided_services_for_transportation(is_full_load, source, service_for).map(&:provided_service_options).flatten : provided_service_options.where(sourcing_clause)
    list.reject(&:is_disabled)
  end


  # source can take 3 values: 'all', 'outsourced', 'insourced'
  def provided_service_option_list(transportation=nil, is_full_load=nil, source='all', service_for= ProvidedService::BOTH_SIDE)
    provided_service_options_for(transportation, is_full_load, source, service_for).map { |pso| [pso.name, pso.id] }
  end

  def provided_service_option_list_with_attrs(transportation=nil, is_full_load=nil, source='all', service_for= ProvidedService::BOTH_SIDE)
    provided_service_options_for(transportation, is_full_load, source, service_for).map { |pso| [pso.name, pso.id, {"data-is_partial_load" => pso.service_option.service.is_partial_load}] }
  end

  def common_provided_service_option_list_with_attrs(transportation=nil, is_full_load=nil, source='all', service_for= ProvidedService::BOTH_SIDE)
    provided_service_options_for(transportation, is_full_load, source, service_for).map { |pso| [pso.name, pso.id, {"data-is_partial_load" => pso.service_option.service.is_partial_load},pso.service_option_id] }
  end

  def service_option_list(transportation=nil, is_full_load=nil)
    provided_service_options_for(transportation, is_full_load).map { |pso| [pso.name, pso.service_option_id] }
  end

  def minimum_weight_required_for_ftl
    serviced_truck_categories.select(&:max_weight).map(&:max_weight).min * 1000 * ShipX::Constants::WEIGHT_PERCENTAGE_REQUIRED_TO_BE_CONSIDERED_AS_FTL_REQUEST/100.00
  end

  def can_convert_to_ftl_request?(request)
    serviced_truck_categories.present? &&
      request.chargable_weight_in_kgs >= minimum_weight_required_for_ftl
  end

  def serving_facility_list(type = :origin)
    selected_facilities = []
    if type == :origin
      selected_facilities = facilities.map {|f| [f.print_name, f.id] if f.is_ship_from_address == true }.select { |f| f.present? }
      selected_facilities.unshift(["--Select branch--", nil])
    else
      selected_facilities = facilities.map {|f| [f.print_name, f.id] if f.is_ship_to_address == true }.select { |f| f.present? }
      vendor_facilities   = []
      vendors.each do |v|
        next if v.id == self.id
        v.facilities.each { |f| vendor_facilities.push(["#{v.name}, #{f.print_name}", f.id]) if f.is_ship_to_address == true}
      end
      selected_facilities = selected_facilities + [['--Select branch--', nil]] +  vendor_facilities
    end
  end

  def serving_facility_at_origin_selection_list
    serving_facility_list(:origin)
    #facilities.select{|f| f.is_ship_from_address == true }.collect { |f| [f.print_name, f.id] }.unshift(["Select branch", nil])
  end

  def serving_facility_at_destination_selection_list
    serving_facility_list(:destination)
  end

  def hub_and_facility_list
    Hub.list(country_codes) + [['--------', nil]] + branches.map { |b| [b.name, "Facility|#{b.id}"] }
  end

  def serviced_truck_category_list
    serviced_truck_categories.sort_by(&:max_weight).map { |s| [s.name, s.id] }
  end

  def serviced_truck_category_list_for(shipper = nil)
		serviced_truck_categories_for(shipper).compact.uniq.sort_by(&:max_weight).map { |s| [s.name, s.id] }
  end

  def serviced_truck_categories_for(shipper=nil)
		return serviced_truck_categories if shipper.blank?
		shipper_truck_category_ids = shipper.truck_categories.map(&:truck_category_id).compact.uniq
		return serviced_truck_categories if shipper_truck_category_ids.blank?
		serviced_truck_categories.where(truck_category_id: shipper_truck_category_ids)
  end

  def truck_category_list
    tcs = TruckCategory.joins(:serviced_truck_categories).where("serviced_truck_categories.service_provider_id = ?", self.id)
    tcs = tcs.select('truck_categories.id, truck_categories.name').order('max_weight').map { |s| [s.name, s.id] }.unshift(["Select", nil])
  end

  def shipper_truck_category_list(shipper)
    _shipper_tc_ids = shipper.present? ? shipper.truck_categories.map(&:truck_category_id).uniq.compact : []
    query = serviced_truck_categories
    query = serviced_truck_categories.where(truck_category_id: _shipper_tc_ids) if _shipper_tc_ids.present?
    query.sort_by(&:max_weight).map { |tc| [tc.name, tc.truck_category_id, {"data-max_weight_in_kgs" => (tc.max_weight.to_f * 1000)}] }.unshift(["Select", nil])
  end

  # show attached vehicles for the service provider at the top
  # if user is present, show attached vehicles of only user's
  # facility at the top
  def serviced_truck_categories_with_attached_vehicles_promoted(user=nil)
    truck_category_list = serviced_truck_categories.sort_by(&:max_weight)
    attached_vehicles = AttachedVehicle.where(service_receiver_id: self.id)
    if user.present?
      attached_vehicles = attached_vehicles.where(facility_id: user.facility_id)
    end
    attached_vehicle_categories = attached_vehicles.map { |av| av.truck_category_id }.compact.sort.uniq
    promoted_truck_category_list = truck_category_list.select { |c| attached_vehicle_categories.include?(c.truck_category_id) }
    promoted_truck_category_list + (truck_category_list - promoted_truck_category_list)
  end

  def serviced_truck_category_name_list
    serviced_truck_category_list.map(&:first)
  end

  def normal_provided_service_option(service)
    provided_service = provided_services.select { |ps| ps.service_id == service.id }.first
    provided_service = provided_services.first if provided_service.blank? ## to address the matic upgrade to ftl

    if provided_service.present?
      normal_service_option = service.service_options.where("lower(name) = ?", 'normal').first || service.service_options.first
      provided_service_option = provided_service.provided_service_options.where(:service_option_id => normal_service_option.id, 
                                                                                :is_disabled => false).first if normal_service_option.present?

      provided_service_option = provided_service.provided_service_options.reject(&:is_disabled).first if provided_service_option.blank? ## if "normal" is not provided, select first one
    end

    provided_service_option
  end

  def default_provided_service_option_for(service, service_option=nil)
    if service_option.nil?
      normal_provided_service_option(service)
    else
      provided_service_options.detect{|pso| pso.service_option_id == service_option.id}
    end
  end

  def default_ftl_provided_service_option
    default_provided_service_option_for(ftl_service)
  end

  def default_partial_provided_service_option
    default_provided_service_option_for(partial_service)
  end

  def valid_contracts_for(lr_or_response)
    transaction_date  = lr_or_response.transaction_date.try(:to_date)
    pso_ids = case id
              when lr_or_response.service_provider_id
                lr_or_response.provided_service_option.try(:rateable_provided_service_option_id)
              when lr_or_response.mediator_id
                provided_service_options.where(service_option_id: lr_or_response.provided_service_option.try(:service_option_id)).map(&:rateable_provided_service_option_id)
              else
                []
              end

    original_shipper_id  = if lr_or_response.is_a?(SuppServiceOrderBill) && lr_or_response.service_provider.is_a?(ServiceProvider)
                              lr_or_response.supplementary_service_order&.customer_id
                            elsif lr_or_response.respond_to?(:requestable_shipper_id)
                              lr_or_response.requestable_shipper_id
                            end

    original_shipper_group_id  = if lr_or_response.is_a?(SuppServiceOrderBill) && lr_or_response.service_provider.is_a?(ServiceProvider)
                          [lr_or_response.supplementary_service_order&.customer_group_id]
                        elsif lr_or_response.respond_to?(:requestable_shipper_group_id)
                          lr_or_response.requestable_shipper_group_id
                        end

    payment_mode = lr_or_response.payment_mode if lr_or_response.respond_to?(:payment_mode)

    valid_customer_contracts = customer_contracts(lr_or_response.shipper_id).
                                  where(provided_service_option_id: pso_ids).
                                  where(original_shipper_id: [original_shipper_id, nil].uniq).
                                  where(original_shipper_group_id: [original_shipper_group_id, nil].flatten.uniq).
                                  where(payment_mode: [payment_mode, nil,''].uniq).
                                  where("defined_by <> ?",  Contract::DEFINED_BY_ATTACHED_VEHICLE).
                                  valid_for_date(transaction_date).
                                  preload(invoice_from: [:holds], invoice_to: [:holds]).
                                  all

    valid_customer_contracts = valid_customer_contracts.sort_by{ |c| c.priority || 9999 }
    
    if original_shipper_id.present? || original_shipper_group_id.present?
        valid_customer_contracts = valid_customer_contracts.select{ |cont| cont.original_shipper_id.present? || cont.original_shipper_group_id.present?} +
                                   valid_customer_contracts.select { |cont| cont.original_shipper_id.blank? && cont.original_shipper_group_id.blank? }
    end

    if payment_mode.present?
      valid_customer_contracts = valid_customer_contracts.select{ |cont| cont.payment_mode == payment_mode } + 
                                   valid_customer_contracts.select{ |cont| cont.payment_mode.blank? }
    end

    valid_customer_contracts = valid_customer_contracts.reject{|cont| cont.try(:invoice_to).try(:is_commercial_hold?) || cont.try(:invoice_from).try(:is_commercial_hold?) } if valid_customer_contracts.present?

    valid_general_contracts = general_contracts.
                               where(provided_service_option_id: pso_ids).
                               where(payment_mode: [payment_mode, nil, ''].uniq).
                               where("defined_by <> ?",  Contract::DEFINED_BY_ATTACHED_VEHICLE).
                               valid_for_date(transaction_date).
                               preload(invoice_from: [:holds], invoice_to: [:holds]).
                               all

    valid_general_contracts = valid_general_contracts.sort_by{ |c| c.priority || 9999 }

    if payment_mode.present?
      valid_general_contracts = valid_general_contracts.select{ |cont| cont.payment_mode == payment_mode } + 
                                   valid_general_contracts.select{ |cont| cont.payment_mode.blank? }
    end

    valid_general_contracts = valid_general_contracts.reject{|cont| cont.try(:invoice_to).try(:is_commercial_hold?) || cont.try(:invoice_from).try(:is_commercial_hold?) } if valid_general_contracts.present?
    
    [valid_customer_contracts, valid_general_contracts]
  end

  def valid_contract_with(customer, transport_order)
    customer_contracts, general_contracts = valid_contracts_for(transport_order)
    customer_contracts.present? ? customer_contracts.first : general_contracts.first
  end

  def lane_list
    lanes.map { |l| [l.name, l.id] }.unshift(['Select Lane', nil])
  end

  def operation_lane_list
    lanes.select { |l| l.is_operation_lane? }.map { |l| [l.name, l.id] }.unshift(['Select Lane', nil])
  end

  def operation_lane_list_like(str)
    return [] if str.length < 3
    lanes.where("is_operation_lane = 1 and name LIKE ?", "#{str}%").all
  end

  def contract_lane_list_like(str)
    return [] if str.length < 3
    lanes.where("is_contract_lane = 1 and name LIKE ?", "#{str}%").limit(30).all
  end

  def generate_all_customer_invoices
    return unless generate_customer_invoices
    transport_orders  = lrs.where(*lr_invoice_conditions) +
                          incoming_challans.where(*challan_invoice_conditions)
    transport_orders.map { |to| to.generate_invoice_offline }
  end


  def default_manifest_service_option_id(lane_id=nil)
    Lane.find_by_id(lane_id).try(:default_manifest_service_option_id) ||
                        provided_service_options_for(transportation=true, is_ftl=true).sort_by { |x| x.normal? ? 0 : 1 }.first.try(:id)
  end

  def default_service_option_id(lane_id)
    Lane.find_by_id(lane_id).try(:default_trip_service).try(:id) if lane_id.present?
  end

  def service_lanes_for(provided_service_option_id, lane_for=nil, type=:all, purpose=nil)
    return [] if type == :shipper && lane_for.blank?

    _service_lanes = service_lanes

    if lane_for.is_a?(TransportOrder)
    _origin_city, _origin_state = purpose == :delivery ?
                                    [lane_for.try(:serving_facility_at_destination).try(:city), lane_for.try(:serving_facility_at_destination).try(:state)] :
                                    [lane_for.try(:consignor_city), lane_for.try(:consignor_state)]
    _destination_city, _destination_state = purpose == :pickup ?
                                    [lane_for.try(:serving_facility_at_origin).try(:city), lane_for.try(:serving_facility_at_origin).try(:state)] :
                                    [lane_for.try(:consignee_city), lane_for.try(:consignee_state)]

    _service_lanes = _service_lanes.where("(origin_city = ? or origin_city is null) && (origin_state = ? or origin_state is null) &&
                                          (destination_city = ? or destination_city is null) && (destination_state = ? or destination_state is null)",
                                          _origin_city, _origin_state,
                                          _destination_city, _destination_state)
    elsif lane_for.is_a?(Quote) && lane_for.quote?
    _origin_city, _origin_state =  [lane_for.try(:origin_facility).try(:city), lane_for.try(:origin_facility).try(:state)]
    _destination_city, _destination_state = [lane_for.try(:destination_facility).try(:city), lane_for.try(:destination_facility).try(:state)]

    _service_lanes = _service_lanes.where("(origin_city = ? or origin_city is null) && (origin_state = ? or origin_state is null) &&
                                          (destination_city = ? or destination_city is null) && (destination_state = ? or destination_state is null)",
                                          _origin_city, _origin_state,
                                          _destination_city, _destination_state)
    end
  if lane_for.is_a?(TransportOrder)
    company_groups = [lane_for.try(:original_company_group_id), lane_for.try(:company_group_id)].compact.uniq if type == :shipper
    shippers = [lane_for.try(:original_shipper_id), lane_for.try(:shipper_id)].compact.uniq if type == :shipper
  else
    company_groups = [lane_for.try(:company_group_id)].compact if type == :shipper
    shippers = [lane_for.try(:shipper_id)].compact.uniq if type == :shipper
  end

    _service_lanes = case type
                     when :shipper then company_groups.present? ?
                                        _service_lanes.where("shipper_id in (?) or company_group_id in (?)", shippers, company_groups) :
                                        _service_lanes.where("shipper_id in (?)", shippers)
                     when :blank   then _service_lanes.where('shipper_id is null or shipper_id = ?', '').where('company_group_id is null or company_group_id = ?', '')
                     else _service_lanes
                     end

    _service_lanes.
      eager_load(:lane_services).
      where(lane_services: { provided_service_option_id: provided_service_option_id }).
      order(:lane_priority).
      preload([{origin_coordinate: :coordinatable}, {destination_coordinate: :coordinatable}, :lane_addnl_attrs, {static_route: :stop_sequences}])
  end

  def operational_lanes
    lanes.where(is_operation_lane: true)
  end

  def contract_lane_services_for_service(service_option_id)
    lane_services.where(service_option_id: service_option_id).select(&:is_contract_lane?)
  end


  def lanes_for(type)
    if type == Lane::SERVICE
      lanes.where(is_service_lane: true).order('updated_at DESC')
    elsif type == Lane::CONTRACT
      lanes.where(is_contract_lane: true).order('updated_at DESC')
    else
      lanes.where(is_operation_lane: true).order('updated_at DESC')
    end
  end

  memoize :default_manifest_service_option_id

  def address_text
    primary_facility.present? ? primary_facility.short_address : ""
  end

  def find_tracking_consignment(number)
    consignment = lrs.where(number: number).where('state <> ?', Lr::CANCELED).first

    if consignment.blank? || consignment.outsourced?
      secondaries = challans_or_outgoing_lrs.where(number: number).where('state <> ?', Lr::CANCELED).order('id desc')
      consignment = secondaries.map(&:primary_lr).compact.select { |lr| !lr.canceled? && lr.service_provider_id == id }.detect{|lr| lr.number.downcase == number.strip.downcase}
    end
    consignment
  end
  
  def find_tracking_consignment_with_invoice(numbers, from_invoice=false)
    if from_invoice
      consignments = ConsignmentInvoice.where(invoice_number: numbers).preload(:lr).map(&:lr).compact.reject(&:canceled?).uniq
      from_secondary = consignments.select { |lr| lr.service_provider_id != self.id }.compact.map(&:secondary_transport_order).flatten.compact.try(:reject){|s| s.try(:canceled?)}.compact.uniq.select { |lr| lr.service_provider_id == self.id }
      consignments = (consignments.select{|lr| lr.service_provider_id == self.id} + from_secondary).uniq
    else
      consignments = lrs.where(number: numbers).uncanceled.reject(&:outsourced?)
      from_secondary = challans_or_outgoing_lrs.where(number: numbers).uncanceled.map(&:primary_lr).compact.uniq.reject(&:canceled?)
      downcase_numbers = numbers.map(&:downcase)
      from_secondary = from_secondary.select { |lr| lr.service_provider_id == self.id && downcase_numbers.include?(lr.number.downcase) }
      consignments = (consignments + from_secondary).uniq
    end
    consignments
  end

  def provided_service_options_by_name(service_name)
    regex_name = Regexp.new(service_name.gsub(/\s+/, "\\s+"), true)
    provided_service_options.includes(service_option: :service).select { |ps| ps.name.match(regex_name) }
  end

  def serviced_truck_categories_by_name(truck_name)
    regex_name = Regexp.new(truck_name.gsub(/\s+/, "\\s+"), true)
    serviced_truck_categories.includes(:truck_category).select { |st| st.name.match(regex_name) }
  end

  def get_tracking_url(args)
    tracking_url_scheme.gsub('@@lr', args[:lr]) if tracking_url_scheme
  end

  def tracking_integration_impl
    begin
      if tracking_integration_class.present?
        (tracking_integration_class + 'TrackingIntegration').constantize
      end
    rescue
      Rails.logger.error("Unknown Tracking Integration implementation for #{id}: #{name}")
      nil
    end
  end

  def ptl_tracking_integration_impl
    begin
      if ptl_tracking_integration_class.present?
        (ptl_tracking_integration_class + 'PtlTrackingIntegration').constantize
      end
    rescue
      Rails.logger.error("Unknown Ptl Tracking Integration implementation for #{id}: #{name}")
      nil
    end
  end

  def auto_track(lr)
    impl = tracking_integration_impl
    impl.new(self).get_update(lr) if impl.present?
  end

  def get_pod_image(lr)
    impl = tracking_integration_impl
    impl.new(self).get_pod_image(lr) if impl.present? && impl.respond_to?(:image_available?) && impl.image_available? && lr.delivered?
  end

  def auto_trip_creation_lanes
    lanes.where(is_operation_lane: true).includes(:lane_planning_attribute).select(&:can_auto_create_trips?)
  end

  def auto_create_trips!
    ServiceProvider.transaction do
      auto_trip_creation_lanes.map do |lane|
        lane.stop_schedules.map(&:schedule_code).uniq.each do |sc|
          next unless lane.can_create_trip_by_schedule?(sc) 
          [lane.id, lane.auto_create_trips!(default_ftl_normal_pso.try(:id), sc)]
        end
      end
    end
  end

  def auto_generate_lr_number?(facilities=[], provided_service_id=nil, customer=[])
    lr_ranges_for(:generation, facilities, provided_service_id, customer).present?
  end

  def default_ftl_normal_pso
    return @default_ftl_normal_pso if @default_ftl_normal_pso.present?
    psl = provided_services.
            eager_load(:service).
            where('services.is_partial_load = ?', false).
            where(outsourced: false).all
    ps = psl.detect { |s| s.name == 'FTL'}.presence || psl.first
    @default_ftl_normal_pso = normal_provided_service_option(ps.try(:service))
  end

  def is_fuel_company?
    state == ACTIVE_STATE.to_s && short_code == "FUEL"
  end

  def get_trip_types
    CategoryCode.where(category: TRIP_TYPE, company_id: self.id).map(&:name)
  end

  def get_company_types
    CategoryCode.where(category: CategoryCode::COMPANY_TYPE, company_id: CategoryCode.category_code_companies(self.id)).map(&:name)
  end

  def ship_from_branches_selection_list
    ship_from_branches.map {|f| [f.print_name, f.id]}
  end

  def ship_to_branches_selection_list
    ship_to_branches.map {|f| [f.print_name, f.id]}
  end
  private

  def delete_unselected_serviced_truck_categories
    serviced_truck_categories.each do |t|
      t.mark_for_destruction if t.should_be_saved_in_db == "false"
    end
  end
 

  def process_exisiting_serviced_truck_categories
    serviced_truck_categories.map {|t| t.should_be_saved_in_db = true }
  end

  def process_exisiting_provided_services
    provided_services.map {|t| t.should_be_saved_in_db = true }
  end

  def process_existing_provided_supplementary_services
    provided_supplementary_services.map{|t| t.should_be_saved_in_db = true}
  end

  def condition_for_sp_booking_dashboard_quotes(_facility_ids=nil)
    Array.new.tap do |conditions|
      conditions[0] = "is_booked = ? AND is_response_for_self_request = ? AND status in (#{Response::DASHBOARD_STATUSES})"
      conditions << true << false

      add_service_provider_or_mediator(conditions)

      # check request status
      conditions[0] << " AND exists (select '1' from requests where id = responses.request_id and status in (#{Request::DASHBOARD_STATUSES}))"

      add_permissions_for_responses(conditions, _facility_ids)
    end
  end

  def condition_for_sp_dashboard_quotes(_facility_ids=nil)
    Array.new.tap do |conditions|
      conditions[0] = "is_booked = ? and is_response_for_self_request = ? AND status in (#{Response::DASHBOARD_STATUSES})"
      conditions << false << false
      add_service_provider_or_mediator(conditions)
      add_permissions_for_responses(conditions, _facility_ids)

      conditions[0] << " AND not exists ( select '1' from entity_permissions where permissioned_entity_type = ?"
      conditions << Request.to_s
      conditions[0] << " and permissioned_entity_id = responses.request_id"
      conditions[0] << " and company_id = ?  and permission_bits & ? = ? )"
      conditions << self.id << MANAGE << MANAGE
    end
  end

  def add_service_provider_or_mediator(conditions)
    conditions[0] = "1 = 1" if conditions[0].blank?
    if is_mediator && is_mediator_for_atleast_one_company?
      conditions[0] << " AND (service_provider_id = ? or mediator_id = ?)"
      conditions << self.id << self.id
    else
      conditions[0] << " AND service_provider_id = ?"
      conditions << self.id
    end
  end

  def add_permissions_for_responses(conditions, _facility_ids=nil)
    conditions[0] = "1 = 1" if conditions[0].blank?
    conditions[0] << " AND exists (select '1' from entity_permissions where permissioned_entity_type = ? and permissioned_entity_id = responses.id"
    conditions << Response.to_s
    conditions[0] << " and company_id = ? and permission_bits & ? = ?"
    conditions << self.id << READ_WRITE << READ_WRITE
    if _facility_ids.present?
      conditions[0] << " and facility_id in (?) and facility_role_bits & ?"
      conditions << _facility_ids << FACILITY_ORIGIN
    end
    conditions[0] << ")"
  end

  def include_for_sp_booking_dashboard_quotes
    Array.new.tap do |includes|
      _request_array = [:events, :procurement_requests, :permissions]
      _request_array << {:lrs => [{:procurement_request => [:lrs, :challans]}, :events, {:manifest_lrs => :manifest}]}
      _request_array << :consignor_user << :origin_facility << :consignee_user << :destination_facility
      _request_array << :quote_service_provider_responses
      includes << {:request => _request_array}
      includes << :permissions
    end
  end

  def include_for_sp_dashboard_quotes
    Array.new.tap do |includes|
      includes << {:request => [:events, :lrs, :permissions, :quote_service_provider_responses]}
      includes << :service_provider << :mediator << :permissions
    end
  end

  memoize :include_for_sp_booking_dashboard_quotes, :include_for_sp_dashboard_quotes
end

# == Schema Information
#
# Table name: companies
#
#  id                                    :integer          not null, primary key
#  name                                  :string(255)
#  created_at                            :datetime
#  updated_at                            :datetime
#  creator_id                            :integer
#  updater_id                            :integer
#  type                                  :string(255)
#  tt_marketing_channel                  :string(20)
#  terms_and_conditions                  :boolean
#  state                                 :string(10)       default("created")
#  website                               :string(255)
#  is_booking_agent                      :boolean
#  frequency_of_shipping                 :string(255)
#  show_names                            :boolean          default(FALSE)
#  logo_file_name                        :string(255)
#  logo_content_type                     :string(255)
#  logo_file_size                        :integer
#  logo_updated_at                       :datetime
#  generate_customer_invoices            :boolean
#  generate_self_billing_invoices        :boolean
#  should_auto_book_requests             :boolean
#  cst_number                            :string(25)
#  st_number                             :string(25)
#  generate_documentation_info           :boolean          default(FALSE)
#  is_payment_enabled                    :boolean          default(FALSE)
#  is_mediator                           :boolean          default(FALSE)
#  is_transporter                        :boolean          default(FALSE)
#  is_fleet_owner                        :boolean          default(FALSE)
#  is_broker                             :boolean          default(FALSE)
#  outbound_api_url                      :string(150)
#  email_notification_sender_id          :string(255)
#  theme                                 :string(32)
#  short_code                            :string(25)
#  host_url                              :string(127)
#  sms_sender_id                         :string(6)
#  password_scheme                       :string(24)
#  code                                  :string(64)
#  gps_integration_class                 :string(48)
#  tracking_url_scheme                   :string(255)
#  ready_for_pickup_interval             :integer
#  tracking_integration_class            :string(255)
#  curvature                             :float
#  default_average_kms_per_day           :float
#  validate_vehicle_type                 :boolean          default(FALSE)
#  accepted_term_required                :boolean          default(FALSE)
#  appointment_lead_days                 :integer
#  accounting_category                   :string(255)
#  vertical                              :string(255)
#  analytics_enabled                     :boolean
#  shipment_should_have_customer_rate    :boolean          default(FALSE)
#  shipment_should_have_vendor_rate      :boolean          default(FALSE)
#  shipment_should_have_service_lane     :boolean          default(FALSE)
#  password_expiration_interval          :integer
#  lr_range_inherit_from_company_id      :integer
#  seal_number_not_required              :boolean          default(FALSE)
#  sms_integration_class                 :string(255)
#  eta_based_on                          :string(255)
#  is_generic_customer                   :boolean
#  consignor_address_type                :string(255)
#  consignee_address_type                :string(255)
#  system_generated_code                 :boolean          default(FALSE)
#  compute_google_based_eta              :boolean          default(FALSE)
#  unloading_hours                       :float
#  company_ref1                          :string(255)
#  company_ref2                          :string(255)
#  company_ref3                          :string(255)
#  company_group_id                      :integer
#  customer_book_closure_date            :date
#  payment_terms                         :string(255)
#  eway_bill_process_requirement         :string(255)
#  eway_api_integration_class_name       :string(255)
#  create_trip_always_for_vehicle_indent :boolean          default(FALSE)
#  provision_cycle_period                :string(255)
#  provision_cycle_starting_date         :integer
#  customer_delivery_feedback_required   :boolean          default(FALSE)
#  revenue_provision_required            :boolean          default(FALSE)
#  cost_provision_required               :boolean          default(FALSE)
#  can_request_revise_invoice            :boolean          default(FALSE)
#  auto_recompute_eta                    :boolean          default(FALSE)
#  auto_book_procurement                 :string(255)
#  e_invoice_integration_class           :string(255)
#  time_zone                             :string(255)
#  route_planning_api_integration_class  :string(255)
#  lr_invoice_number_uniqueness_by       :text
#  sso_config_id                         :integer
#  delivery_verification_required        :boolean
#  ptl_tracking_integration_class        :string(255)
#  allow_ewb_ownership_transfer          :boolean
#  use_acft                              :boolean          default(FALSE)
#  gst_pan_number_validation_type        :string(255)      default("none")
#  company_type                          :string(255)
#  default_tds_percentage_id             :integer
#  digital_signature_adapter             :string(255)
#
# Indexes
#
#  index_companies_on_name  (name)
#  index_companies_on_type  (type)
#
