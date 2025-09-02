class Lane < CoordinatePair

  include WithScopeConcern
  # include WithScopeConcern
  include TagConcern
  audited allow_mass_assignment: true
  has_associated_audits
  configure_tag manage_privileges: :manage_company_tags
  configure_tag tags_name: :consignor_included_tags, tag_relationships_name: :consignor_included_tag_relationships, purpose: :consignor_included_tags
  configure_tag tags_name: :consignor_excluded_tags, tag_relationships_name: :consignor_excluded_tag_relationships, purpose: :consignor_excluded_tags
  configure_tag tags_name: :consignee_included_tags, tag_relationships_name: :consignee_included_tag_relationships, purpose: :consignee_included_tags
  configure_tag tags_name: :consignee_excluded_tags, tag_relationships_name: :consignee_excluded_tag_relationships, purpose: :consignee_excluded_tags

  attr_accessor                 :facility_name, :origin_coordinatable_str, :destination_coordinatable_str, :origin_coordinatable_str_facility, 
                                :origin_coordinatable_str_city, :destination_coordinatable_str_facility, :destination_coordinatable_str_city,
                                :origin_coordinatable_str_region,:destination_coordinatable_str_region, :origin_coordinatable_str_state,
                                :destination_coordinatable_str_state, :origin_coordinatable_str_circle, :destination_coordinatable_str_circle
  attr_accessor                 :origin_type_list, :destination_type_list
  attr_accessor                 :has_origin_attrs, :has_destination_attrs, :skip_denormalized_update
  attr_accessor                 :is_from_lanes_controller
  belongs_to                    :customer_contract,   :class_name => 'Contract', :foreign_key => 'customer_contract_id'
  belongs_to                    :creator_company,     :class_name => 'Company',  :foreign_key => 'creator_company_id'
  belongs_to                    :default_trip_service, :foreign_key => 'default_trip_service_id', :class_name => 'ProvidedServiceOption'
  belongs_to                    :shipper
  belongs_to                    :appointment_slot
  has_many                      :lane_services, :dependent => :destroy, inverse_of: :lane
  has_many                      :lane_service_providers, :dependent => :destroy
  has_many                      :provided_service_options, :through => :lane_services
  has_many                      :lane_truck_types,         :through => :lane_services
  has_many                      :lane_addnl_attrs, :dependent => :destroy
  has_one                       :static_route, dependent: :destroy
  has_one                       :lane_planning_attribute, :dependent => :destroy
  # has_many                      :consignor_included_tag_relationships, :as => :taggable, conditions: {purpose: 'consignor_included_tags'}, class_name: 'TagRelationship'
  # has_many                      :consignor_included_tags, source: :tag, through: :consignor_included_tag_relationships, class_name: 'Tag'
  # has_many                      :consignor_excluded_tag_relationships, :as => :taggable, conditions: {purpose: 'consignor_excluded_tags'}, class_name: 'TagRelationship'
  # has_many                      :consignor_excluded_tags, source: :tag, through: :consignor_excluded_tag_relationships, class_name: 'Tag'
  # has_many                      :consignee_included_tag_relationships, :as => :taggable, conditions: {purpose: 'consignee_included_tags'}, class_name: 'TagRelationship'
  # has_many                      :consignee_included_tags, source: :tag, through: :consignee_included_tag_relationships, class_name: 'Tag'
  # has_many                      :consignee_excluded_tag_relationships, :as => :taggable, conditions: {purpose: 'consignee_excluded_tags'}, class_name: 'TagRelationship'
  # has_many                      :consignee_excluded_tags, source: :tag, through: :consignee_excluded_tag_relationships, class_name: 'Tag'
  has_many                      :stop_sequences, through: :static_route
  has_many                      :stop_schedules, dependent: :destroy
  has_many                      :manifests
  has_many                      :events,      as: :eventable,  dependent: :destroy


  before_validation             :fill_name_and_origin_coordinate
  before_validation             :fill_name_and_destination_coordinate
  before_validation             :set_name_if_blank, :if => Proc.new {|l| l.new_record?}
  before_validation             :round_trip_origin_destination_modification
  after_save                    :set_denormalized_city_state_offline
  validate                      :either_service_provider_or_creator_company_should_be_present
  validate                      :either_origin_or_destination_should_be_service_provider_branch
  validate                      :validate_if_outsourced_lane
  validate                      :origin_coordinate_should_be_facility_for_line_haul_lane
  validate                      :destination_coordinate_should_be_facility_for_line_haul_lane
  validate                      :lane_stops_should_not_be_same_as_origin
  validate                      :lane_stops_should_not_be_same_as_destination
  validate                      :consider_any_enroute_location_only_for_service_lane
  validate                      :if_operation_lane_operational_type_must_be_selected
  validate                      :validate_trip_level_billing, :unless => Proc.new { |l| l.is_operation_lane? && l.is_delivery_lane? }
  validate                      :validate_round_trip
  validate                      :validate_radius_if_circle_present
  validate                      :validate_origin_and_destination, on: :update, if: Proc.new{|l| l.is_from_lanes_controller.to_s != "true"}
  validate                      :validate_ptl_service_present_for_outsourced_delivery_lane, if: Proc.new{|l| l.is_outsourced_delivery_lane? && l.default_trip_service.present?}
  validates_presence_of         :name, on: :update
  before_save                   :validate_vehicle_request_only, :if => Proc.new { |l| l.vehicle_request_only? }
  before_validation             :set_feeder_as_line_haul, if: Proc.new { |l| l.is_feeder_lane? }
  # can be removed once on old lane clean up -- Subash
  
  validates_inclusion_of        :consider_permit_hold, :in => ['Y', 'N'], allow_blank: true, message: "^Valid values for permit hold are Y/N/All"
  validates_inclusion_of        :consider_draft_lr, :in => ['Y', 'N'], allow_blank: true, message: "^Valid values for Draft Lr are Y/N/All"

  accepts_nested_attributes_for :lane_addnl_attrs, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs['pin'].blank? && attrs['city'].blank? && attrs['state'].blank? && attrs['id'].blank? }
  accepts_nested_attributes_for :lane_services, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs['is_subscribed'] == 'false' && attrs['id'].blank? }
  accepts_nested_attributes_for :static_route, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs['to_be_created'] == 'false' && attrs['id'].blank? }
  accepts_nested_attributes_for :stop_schedules
  accepts_nested_attributes_for :lane_planning_attribute
  accepts_nested_attributes_for :lane_service_providers

  acts_as_xapian                :texts => [:name, :origin_name, :destination_name, :lane_type, :shipper_name, :shipper_names],
                                :terms => [[:service_provider_id_to_s, "T", "service_provider"]]
  

  ANY_ENROUTE_LOCATION          = 'any_enroute_location'
  SPECIFIC_ENROUTE_LOCATIONS    = 'specific_enroute_locations'
  NO_ENROUTE_LOCATION           = 'no_enroute_location'
  SERVICE                       = 'Service'
  OPERATION                     = 'Operation'
  CONTRACT                      = 'Contract'
  FILTER_TYPES                  = [SERVICE, OPERATION, CONTRACT]
  DEFAULT_TYPE                  = SERVICE
  AUTO_TRIP_CREATE_WINDOW       = 3

  STATUS_COMPLETED     = 'Completed'
  STATUS_IN_PROGRESS   = 'In-Progress'
  STATUS_REQUESTED     = 'Requested'

  include PermissionedEntity
  before_create :initialize_permissions

  # for xapian search
  def lane_type
    key = []
    key << "service" if is_service_lane
    key << "operation" if is_operation_lane
    key << "contract" if is_contract_lane 
    key = []
    key << "service" if is_service_lane
    key << "operation" if is_operation_lane
    key << "contract" if is_contract_lane 
    key << "pickup" if is_pickup_lane
    key << "delivery" if is_delivery_lane 
    key << "line_haul" if is_line_haul_lane
    key.join(" ")
  end

#  +----------------------------------------+------------------------------+--------+----------+------------+---------------------+
#  |                Scenario                | Operate From Pickup Location | Pickup | Delivery | Round Trip | Manifest Lr Purpose |
#  +----------------------------------------+------------------------------+--------+----------+------------+---------------------+
#  | First Mile Pickup (FMD)                | x                            | ✓      | x        | ✓          | P                   |
#  | Last Mile Delivery (LMD)               | x                            | x      | ✓        | ✓          | D                   |
#  | FMD & LMD in same trip                 | x                            | ✓      | ✓        | ✓          | P/D                 |
#  | Pickup & Delivery                      | ✓                            | ✓      | ✓        | x          | PD                  |
#  | SBO Pickup                             | ✓                            | ✓      | x        | x          | P                   |
#  +----------------------------------------+------------------------------+--------+----------+------------+---------------------+
#

  def manifest_lr_purpose(manifest, lr)
    case
    when is_line_haul_lane?
      ManifestLr::PURPOSE_FLAG_LINE_HAUL
    when is_pickup_lane? && !is_delivery_lane?  #FMD && SBO Pickup
      ManifestLr::PURPOSE_FLAG_PICKUP
    when !is_pickup_lane? && is_delivery_lane?  #LMD
      ManifestLr::PURPOSE_FLAG_DELIVERY
    when is_pickup_lane? && is_delivery_lane? && operate_from_pickup_location? #Pickup & Delivery for same lr
      ManifestLr::PURPOSE_FLAG_PICKUP_AND_DELIVERY
    when is_pickup_lane? && is_delivery_lane? && !operate_from_pickup_location? && is_round_trip?  #FMD & #LMD in same trip
      case
      when lr.is_draft?
        ManifestLr::PURPOSE_FLAG_PICKUP
      when lr.dispatched?
        ManifestLr::PURPOSE_FLAG_DELIVERY
      when manifest.present? && lr.current_location_facility_id == manifest.origin_facility_id
        ManifestLr::PURPOSE_FLAG_DELIVERY
      when lr.current_location_facility_id == self.origin_facility_id
        ManifestLr::PURPOSE_FLAG_DELIVERY
      else
        ManifestLr::PURPOSE_FLAG_PICKUP
      end
    else
      nil
    end
  end

  [:consignor_included_tag_relationships, :consignor_excluded_tag_relationships, :consignee_included_tag_relationships, :consignee_excluded_tag_relationships].each do |s|
    define_method("create_#{s}") do |current_company, param_ids|
      param_ids = param_ids.presence || []
      shipx_customer_id = current_company.shipx_customer.try(:id)
      to_be_created = []
      to_be_deleted = []
      if param_ids.present?
        ci_tags = Tag.where(id: param_ids, shipx_customer_id: shipx_customer_id)
        ci_tags.each do |tg|
          if self.send(s).where(tag_id: tg.try(:id)).blank?
            to_be_created << tg.try(:id)
          end
        end
      end
      if (self.send(s).map(&:tag_id).map(&:to_s) - param_ids.map(&:to_s)).present?
        to_be_deleted = self.send(s).map(&:tag_id).map(&:to_s) - param_ids.map(&:to_s)
      end
      flag              = true
      TagRelationship.transaction do
        to_be_created.each do |tag_id|
          flag = self.send(s).create(tag_id: tag_id) && flag
        end
        to_be_deleted.each do |tag_id|
          tr = self.send(s).find_by_tag_id(tag_id)
          if tr.present?
            flag = tr.destroy && flag
          end
        end
      end
      flag
    end
  end

  def self.coordinate_lane_record_exists?(coordinate)
    lanes = Lane.where("is_service_lane = true OR is_operation_lane = true OR is_contract_lane = true")
    lane = lanes.exists?(origin_coordinate_id: coordinate).presence || lanes.exists?(destination_coordinate_id: coordinate)
    lane
  end

  def service_provider_id_to_s
    service_provider_id.to_s
  end

  def valid_shipper_ids
    return [] if company_group_id.blank? || service_provider.blank?
    return @valid_shipper_ids if @valid_shipper_ids.present?
    @valid_shipper_ids = CompanyGroup.where(id: company_group_id).map(&:companies).flatten.map(&:id)
    @valid_shipper_ids = service_provider.primary_customer_ids & @valid_shipper_ids
  end

  def shipper_name
    Company.find_by_id(shipper_id).try(:name) if shipper_id.present?
  end

  def shippers
    @shippers ||= Company.where(id: valid_shipper_ids).all
  end

  def shipper_names
    shippers.map(&:name)
  end

  def shipper_or_group_at_primary_level?
		return false unless shipper_id.present? || company_group_id.present?
	  if shipper_id.present?
		  @shipper_or_group_at_primary_level = service_provider.primary_customer_ids.include?(shipper_id)
	  elsif company_group_id.present?
			@shipper_or_group_at_primary_level = service_provider_id == CompanyGroup.find_by_id(company_group_id).try(:holder_id)
		end
		@shipper_or_group_at_primary_level
  end

  def shipper_or_group_at_secondary_level?
		return false unless shipper_id.present? || company_group_id.present?
		return true unless shipper_or_group_at_primary_level?
  end

  def valid_shipper_ids_for_lane_selection
		return @valid_shipper_ids_for_lane_selection if @valid_shipper_ids_for_lane_selection.present?
	  if shipper_id.present?
		  @valid_shipper_ids_for_lane_selection = [shipper_id]
	  elsif company_group_id.present?
			@valid_shipper_ids_for_lane_selection = CompanyGroup.find_by_id(company_group_id)&.company_ids.to_a
    end
  end

  def valid_included_consignor_ids_for_lane_selection
    return @valid_included_consignor_ids_for_lane_selection if @valid_included_consignor_ids_for_lane_selection.present? || consignor_included_tags.blank?
    if consignor_included_tags.present?
      @valid_included_consignor_ids_for_lane_selection = service_provider.customers.includes(:tags).where(tags: {id: consignor_included_tags.map(&:id)}).map(&:id)
    end
  end

  def valid_excluded_consignor_ids_for_lane_selection
    return @valid_excluded_consignor_ids_for_lane_selection if @valid_excluded_consignor_ids_for_lane_selection.present? || consignor_excluded_tags.blank?
    if consignor_excluded_tags.present?
      @valid_excluded_consignor_ids_for_lane_selection = service_provider.customers.includes(:tags).where(tags: {id: consignor_excluded_tags.map(&:id)}).map(&:id)
    end
  end

  def valid_included_consignee_ids_for_lane_selection
    return @valid_included_consignee_ids_for_lane_selection if @valid_included_consignee_ids_for_lane_selection.present? || consignee_included_tags.blank?
    if consignee_included_tags.present?
      @valid_included_consignee_ids_for_lane_selection = service_provider.customers.includes(:tags).where(tags: {id: consignee_included_tags.map(&:id)}).map(&:id)
    end
  end

  def valid_excluded_consignee_ids_for_lane_selection
    return @valid_excluded_consignee_ids_for_lane_selection if @valid_excluded_consignee_ids_for_lane_selection.present? || consignee_excluded_tags.blank?
    if consignee_excluded_tags.present?
      @valid_excluded_consignee_ids_for_lane_selection = service_provider.customers.includes(:tags).where(tags: {id: consignee_excluded_tags.map(&:id)}).map(&:id)
    end
  end

  def shipper_ids_for_lane(user)
    return @shipper_ids_for_lane if @shipper_ids_for_lane.present?
    company = user&.employed_by || service_provider

    if shipper_id.present? && shipper_id != user&.employed_by_id
      @shipper_ids_for_lane = [shipper_id]
    elsif company_group_id.present?
      group_company_ids = CompanyGroup.find_by_id(company_group_id)&.company_ids
      group_company_ids = group_company_ids - [user&.employed_by_id] if group_company_ids.include?(user&.employed_by_id)
      @shipper_ids_for_lane = company.primary_customers.where(id: group_company_ids).pluck(:id)
    elsif self.pickup_points.present? || self.drop_points.present?
      facility_company_ids = Facility.where(id: (self.pickup_points + self.drop_points).compact.uniq).where('company_id <> ?', user&.employed_by_id).pluck(:company_id)
      @shipper_ids_for_lane = company.primary_customers.where(id: facility_company_ids).pluck(:id) if company.present? && facility_company_ids.present?
    end

    @shipper_ids_for_lane = user&.shipper_ids_for_facilities([destination_facility, origin_facility].compact.uniq) unless @shipper_ids_for_lane.present?
    @shipper_ids_for_lane = user&.shipper_ids_for_facilities(user&.facilities) unless @shipper_ids_for_lane.present?
    @shipper_ids_for_lane
  end

  def company_group_id
    read_attribute(:company_group_id)
  end

  def migrate_permissions 
    initialize_permissions
    save!
  end

  def initialize_permissions 
    add_participant(self.service_provider_id , ANY_FACILITY, customer_contract_id.blank? ? MANAGE : READ_WRITE,COMPANY_SERVICE_PROVIDER) if self.service_provider_id.present?
    add_participant(self.customer_contract.vendor_id , ANY_FACILITY, customer_contract_id.present? ? MANAGE : READ_WRITE,COMPANY_SERVICE_PROVIDER) if self.customer_contract.present?
    add_participant(self.creator_company_id , ANY_FACILITY, customer_contract_id.blank? ? MANAGE : READ_WRITE,COMPANY_CREATOR) if self.creator_company_id.present?
  end

  def should_consider_enroute_locations
    enroute_location_type == ANY_ENROUTE_LOCATION
  end

  def should_consider_specific_locations
    enroute_location_type == SPECIFIC_ENROUTE_LOCATIONS
  end

  def origin_region?
    origin_radius? || extended_origin_region?
  end

  def destination_region?
    destination_radius? || extended_destination_region?
  end

  def extended_origin_region?
    any_location_in_origin_city || any_location_in_origin_state || origin_is_a_region? || origin_addnl_attrs.present?
  end

  def extended_destination_region?
    any_location_in_destination_city || any_location_in_destination_state || destination_is_a_region? || destination_addnl_attrs.present?
  end

  def origin_is_a_region?
    origin_coordinate.try(:region?)
  end

  def destination_is_a_region?
    destination_coordinate.try(:region?)
  end

  def origin_radius?
    origin_region_radius.present? && origin_region_radius > 0
  end

  def destination_radius?
    destination_region_radius.present? && destination_region_radius > 0
  end

  def summary
    str = ""
    str << origin.try(:name)
    if origin_region?
      substr=""
      if any_location_in_origin_city || any_location_in_origin_state
        substr = "within " + (any_location_in_origin_city ?  "#{origin.try(:city)}" : "#{origin.try(:state)}")
      end
      if origin_radius?
        substr << " - " if substr.present?
        substr << "#{origin_region_radius} KMs"
      end
      str << " (#{substr})" if substr.present?
    end

    str << " to "
    str << destination.try(:name)
    if destination_region?
      substr=""
      if any_location_in_destination_city || any_location_in_destination_state
        substr = "within " + (any_location_in_destination_city ?  "#{destination.try(:city)}" : "#{destination.try(:state)}")
      end
      if destination_radius?
        substr << " - " if substr.present?
        substr << "#{destination_region_radius} KMs"
      end
      str << " (#{substr})" if substr.present?
    end
    str
  end

  def active_manifests
    _manifests = manifests.where(service_provider_id: service_provider_id, :status => Manifest::ACTIVE)
    _manifests.preload(:added_lrs, :truck_category, :lane, :visible_planned_stops, :holds, :service_option, :from_challan, {procurement_request: :transport_orders}, {dispatch_events: :event_location_facility})
  end

  def destination
    if @destination.nil?
      @destination = destination_coordinate.present? ? destination_coordinate.coordinatable : nil
    end
    @destination
  end

  def origin
    if @origin.nil?
      @origin = origin_coordinate.present? ? origin_coordinate.coordinatable : nil
    end
    @origin
  end

  def circular_route?
    #origin_coordinate.present? && destination_coordinate_id == origin_coordinate_id
    is_round_trip?
  end

  def origin_name
    origin.try(:name)
  end

  def destination_name
    destination.try(:name)
  end

  def origin_company_and_facility_name
    origin.is_a?(Facility) ? "#{origin.try(:company).try(:name)}: #{origin.try(:name)}" :
    origin.try(:name)
  end

  def destination_company_and_facility_name
    destination.is_a?(Facility) ? "#{destination.try(:company).try(:name)}: #{destination.try(:name)}" :
    destination.try(:name)
  end

  def destination_is_facility?
    destination_facility_id.present?
  end
  def origin_is_facility?
    origin_facility_id.present?
  end

  def origin_coordinate_is_facility?
    origin_coordinate.try(:coordinatable_type) == 'Facility'
  end

  def destination_coordinate_is_facility?
    destination_coordinate.try(:coordinatable_type) == 'Facility'
  end

  def company_group_name
    company_group = CompanyGroup.find_by_id(company_group_id)
    company_group.try(:description).present? ? "#{company_group.try(:name)}(#{company_group.try(:description)})" : company_group.try(:name)
  end

  def find_service_providers_like(str)
    return [] if str.blank? || str.size < 3
    all_vendors = []
    all_vendors = service_provider.vendors.where('companies.name LIKE ? and state =? ', "#{str}%" , Company::ACTIVE_STATE)
    lane_service_provider_ids = lane_service_providers.map(&:service_provider_id)
    all_vendors = all_vendors.reject {|v| lane_service_provider_ids.include?(v.id)}
    all_vendors
  end

=begin
  def destination_is_hub?
    @destination_is_hub ||= destination_hub.present? ? true : false
  end

  def origin_is_hub?
    @origin_is_hub ||= origin_hub.present? ? true : false
  end

  def destination_hub
    if @destination_hub.blank?
      c = destination_coordinate
      if c.present? && c.coordinatable_type == "Hub"
        @destination_hub = Hub.find(c.coordinatable_id)
      end
    end 
    @destination_hub
  end

  def origin_hub
    if @origin_hub.blank?
      c = origin_coordinate
      if c.present? && c.coordinatable_type == "Hub"
        @origin_hub = Hub.find(c.coordinatable_id)
      end
    end 
    @origin_hub
  end
=end

  def origin_facility_id
    if @origin_facility_id.blank?
      if origin_coordinate_is_facility?
        @origin_facility_id = origin_coordinate.coordinatable_id
      elsif is_round_trip? && destination_coordinate_is_facility?
        @origin_facility_id = destination_coordinate.coordinatable_id
      end
    end
    @origin_facility_id
  end

  def origin_facility
    return @origin_facility if @origin_facility_fetched
    @origin_facility_fetched = true

    if origin_coordinate_is_facility?
      @origin_facility = origin_coordinate.coordinatable
    elsif is_round_trip? && destination_coordinate_is_facility?
      @origin_facility = destination_coordinate.coordinatable
    end
    @origin_facility
  end

  def origin_service_provider_facility_id
    return nil unless origin_facility_id.present?
    cache = Thread.current[:facility_map_cache]
    cache_key = "#{service_provider_id}|#{origin_facility_id}" if cache.is_a?(Hash)
    return cache[cache_key] if cache_key.present? && cache.keys.include?(cache_key)
    sp_facility = origin_facility.facility_for(service_provider_id, check_city=true) if origin_facility.present?
    cache[cache_key] = sp_facility.try(:id) if cache_key.present?
    return sp_facility.try(:id)
  end

  def destination_service_provider_facility_id
    return nil unless destination_facility_id.present?
    cache = Thread.current[:facility_map_cache]
    cache_key = "#{service_provider_id}|#{destination_facility_id}" if cache.is_a?(Hash)
    return cache[cache_key] if cache_key.present? && cache.keys.include?(cache_key)
    sp_facility = destination_facility.facility_for(service_provider_id, check_city=true) if destination_facility.present?
    cache[cache_key] = sp_facility.try(:id) if cache_key.present?
    return sp_facility.try(:id)
  end

  def destination_facility_id
    if @destination_facility_id.blank?
      if destination_coordinate_is_facility?
        @destination_facility_id = destination_coordinate.coordinatable_id
      elsif is_round_trip? && origin_coordinate_is_facility?
        @destination_facility_id = origin_coordinate.coordinatable_id
      end
    end
    @destination_facility_id
  end

  def destination_facility
    return @destination_facility if @destination_facility_fetched
    @destination_facility_fetched = true

    if destination_coordinate_is_facility?
      @destination_facility = destination_coordinate.coordinatable
    elsif is_round_trip? && origin_coordinate_is_facility?
      @destination_facility = origin_coordinate.coordinatable
    end
    @destination_facility
  end

  def lane_arc 
    @lane_arc ||= arc
  end

  def is_selectable?(quote_arc, origin_data=nil, destination_data=nil)
    return false if quote_arc.blank?
    ok = false
    if is_inside_region?(quote_arc, origin_data, destination_data)
      ok = true
    elsif should_consider_enroute_locations == true && lane_arc.present?
      # Qo - Lo < Qd - Lo && Qd - Ld < Qo - Ld
      qo_2_lo = distance_between(quote_arc.origin, lane_arc.origin)
      lo_2_qo = qo_2_lo
      qd_2_lo = distance_between(quote_arc.destination, lane_arc.origin)
      qd_2_ld = distance_between(quote_arc.destination, lane_arc.destination)
      qo_2_ld = distance_between(quote_arc.origin, lane_arc.destination)


      ok = (qo_2_lo <= qd_2_lo) && (qd_2_ld <= qo_2_ld)
      # logger.info "#{qo_2_lo} <= #{qd_2_lo} , #{qd_2_ld} <= #{qo_2_ld} Is in right direction #{ok}"
      ok = ok && ( (lo_2_qo + quote_arc.length.to_f + qd_2_ld) < lane_arc.length.to_f * ShipX::Constants::MAX_DEVIATION_PERCENT_FROM_LANE )
      # logger.info "#{(lo_2_qo + quote_arc.length + qd_2_ld)} < #{(lane_arc.length * ShipX::Constants::MAX_DEVIATION_PERCENT_FROM_LANE)} Is selectable #{ok}"
    end
    ok
  end

  def is_inside_region?(quote_arc, origin_data=nil, destination_data=nil)
    is_inside_origin_region?(quote_arc.try(:origin), origin_data) && is_inside_destination_region?(quote_arc.try(:destination), destination_data)
  end

  def is_inside_origin_region?(geo_location, addnl_data=nil)
    if addnl_data.present? && addnl_data[:lane_id_for_rating] && self.id == addnl_data[:lane_id_for_rating]
      flag = true
    elsif extended_origin_region?
      flag = match_origin_extended_region?(geo_location, addnl_data)
      flag = flag && locations_within_limit?(geo_location, arc.try(:origin), origin_region_radius_value) if origin_radius?
    elsif !origin_radius? && origin_facility_id.present?
      flag = addnl_data.present? && addnl_data[:facility_id].present? &&
              ((origin_facility_id == addnl_data[:facility_id]) ||
                (origin_service_provider_facility_id == addnl_data[:facility_id]))
    else
      flag = locations_within_limit?(geo_location, arc.try(:origin), origin_region_radius_value)
    end
    flag
  end

  def is_inside_destination_region?(geo_location, addnl_data=nil)
    if addnl_data && addnl_data[:lane_id_for_rating] && self.id == addnl_data[:lane_id_for_rating]
      flag = true
    elsif extended_destination_region?
      flag = match_destination_extended_region?(geo_location, addnl_data)
      flag = flag && locations_within_limit?(geo_location, arc.try(:destination), destination_region_radius_value) if destination_radius?
    elsif !destination_radius? && destination_facility_id.present?
      flag = addnl_data.present? && addnl_data[:facility_id].present? &&
               ((destination_facility_id == addnl_data[:facility_id]) ||
                (destination_service_provider_facility_id == addnl_data[:facility_id]))
    else
      flag = locations_within_limit?(geo_location, arc.try(:destination), destination_region_radius_value)
    end
    flag
  end

  def is_facility_inside_origin_region?(f)
    facility = f.is_a?(Integer) ? Facility.find_by_id(f) : f
    facility.present? && is_inside_origin_region?(facility.geo_location, facility.data_for_lane_matching)
  end

  def is_facility_inside_destination_region?(f)
    facility = f.is_a?(Integer) ? Facility.find_by_id(f) : f
    facility.present? && is_inside_destination_region?(facility.geo_location, facility.data_for_lane_matching)
  end

  def match_origin(lr, facilities =[], current_stop_facility_id = nil, allow_direct_pickup_from_customer = false)
    return nil unless lr.present?


    ret = false
    if lr.current_location_facility_id

      ret = lr.current_location_facility_id if facilities.present? && facilities.include?(lr.current_location_facility_id)

      _pickup_points = current_stop_facility_id.present? && is_line_haul_lane? ? pickup_points_before_of_current_location_of_trip(current_stop_facility_id) : pickup_points
      ret = lr.current_location_facility_id if ret.blank? &&  (_pickup_points.include?(lr.current_location_facility_id) ||
                                                  (origin_region? && is_facility_inside_origin_region?(lr.current_location_facility)))

      # checking for direct pickup for linehaul   
      ret = lr.serving_facility_at_origin_id if ret.blank? &&
                                                is_line_haul_lane? && allow_direct_pickup_from_customer &&
                                                (pickup_points.include?(lr.serving_facility_at_origin_id) || facilities.include?(lr.serving_facility_at_origin_id)) &&
                                                !lr.left_origin?

      # to address situation where consignor facility is nil
      ret = lr.current_location_facility_id if ret.blank? && lr.consignor_address_id.blank? && (is_pickup_lane? || is_delivery_lane?) &&
                                                origin_region? && is_inside_origin_region?(lr.origin_geo_vector, lr.origin_data_for_lane_matching) &&
                                                !lr.left_origin?

      # if it is still at cosignor loc, also check against service porvider pick up branch
      ret = lr.serving_facility_at_origin_id if ret.blank? && (is_pickup_lane? || is_delivery_lane?) &&
                                                  lr.serving_facility_at_origin_id.present? &&
                                                  (pickup_points.include?(lr.serving_facility_at_origin_id) ||
                                                    (origin_region? && is_facility_inside_origin_region?(lr.serving_facility_at_origin))) &&
                                                  !lr.left_origin?
    end

    if ret.present? && !is_pickup_lane? && !allow_direct_pickup_from_customer && ret == lr.serving_facility_at_origin_id &&
        lr.consignor_address_id != lr.serving_facility_at_origin_id &&
        !lr.left_origin? && lr.try(:service).try(:is_hub_and_spoke?)
      ret = false
    end

    ret
  end

  def match_origin_new(lr)
    return nil unless lr.present?

    o_state = read_attribute(:origin_state)
    if (any_location_in_origin_city.present? || any_location_in_origin_state.present?) && o_state.present?
      return nil unless lr.consignor_state == o_state ||
                          lr.current_location_facility.try(:state) == o_state ||
                          lr.serving_facility_at_origin.try(:state) == o_state
    end

    ret = false
    if lr.current_location_facility_id
      ret = lr.current_location_facility_id if pickup_points.include?(lr.current_location_facility_id) || 
                                                  (origin_region? && is_facility_inside_origin_region?(lr.current_location_facility))

      # to address situation where consignor facility is nil
      ret = lr.current_location_facility_id if ret.blank? && lr.consignor_address_id.blank? && (is_pickup_lane? || is_delivery_lane?) && !lr.left_origin? &&
                                                origin_region? && is_inside_origin_region?(lr.origin_geo_vector, lr.origin_data_for_lane_matching)

      # if it is still at cosignor loc, also check against service porvider pick up branch
      ret = lr.serving_facility_at_origin_id if ret.blank? && (is_pickup_lane? || is_delivery_lane?) &&
                                                  lr.serving_facility_at_origin_id.present? && !lr.left_origin? &&
                                                  (pickup_points.include?(lr.serving_facility_at_origin_id) ||
                                                    (origin_region? && is_facility_inside_origin_region?(lr.serving_facility_at_origin)))
    end

    ret
  end

  def match_destination(lr, orig_point=nil, consider_drop_points=true, drop_to_facilities = [], skipped_facilities = [])
    return nil unless lr.present?

    if lr.consignee_address_id
      ret = lr.consignee_address_id if drop_to_facilities.present? && drop_to_facilities.include?(lr.consignee_address_id)

      _drop_points = is_line_haul_lane? ? drop_points_ahead_of_orig(orig_point) : drop_points
      ret = lr.consignee_address_id if (ret.blank? && _drop_points.include?(lr.consignee_address_id)) ||
                    (destination_region? && is_facility_inside_destination_region?(lr.consignee_address))
    else
      # if no facility at destination, check with city
      ret = lr.consignee_city_and_state if is_inside_destination_region?(lr.destination_geo_vector, lr.destination_data_for_lane_matching) 
    end
    if !ret && consider_drop_points
      _left_origin = lr.left_origin?
      _orig_point = lr.consignor_address_id.blank? && is_pickup_lane? && !_left_origin ? nil : orig_point
      alternate_drop_locations = []
      if is_pickup_lane? && !operate_from_pickup_location && !is_line_haul_lane? && !is_delivery_lane? && !_left_origin
        alternate_drop_locations = [lr.serving_facility_at_origin_id]
      else
        alternate_drop_locations = lr.alternate_drop_locations
      end

      ret = (alternate_drop_locations &  drop_to_facilities).last if drop_to_facilities.present?

      ret = (remove_drop_points_before_orig(alternate_drop_locations, _orig_point) & drop_points_ahead_of_orig(orig_point)).last if ret.blank?
      ret = skipped_facilities.present? && skipped_facilities.include?(ret) ? nil : ret
#      if (_orig_point != lr.serving_facility_at_origin_id || _orig_point.blank?) && !operate_from_pickup_location && is_pickup_lane? && !is_delivery_lane? && lr.created?
#         ret = lr.serving_facility_at_origin if drop_points.include?(lr.serving_facility_at_origin_id)
#      elsif consider_drop_points
#         ret = (remove_drop_points_before_orig(lr.alternate_drop_locations, _orig_point) & drop_points_ahead_of_orig(orig_point)).last
#      end
    end
    ret
  end

  def all_point_list
    return @all_points_list unless @all_points_list.nil?
    @all_points_list = Array.new.tap do |arr|
      arr.push([origin_facility_id,true,false])
      if should_consider_specific_locations && static_route.present?
        stops =  static_route.stop_sequences.order(:position)
        stops.map{|f| arr.push([f.facility_id, f.is_pickup_point.present?,f.is_drop_point.present?])}
      end
      arr.push([destination_facility_id,false,true])
    end
    @all_points_list
  end

  def drop_points_ahead_of_orig(orig_point)
    _orig_point = all_point_list.detect { |p| p[0] == orig_point && p[1] }
    orig_indx = _orig_point.present? && all_point_list.index(_orig_point).presence || -1
    all_point_list[(orig_indx+1)..-1].select{ |p| p[2] }.map(&:first)
  end

  def pickup_points_before_of_current_location_of_trip(orig_point)
    _orig_point = all_point_list.detect { |p| p[0] == orig_point && p[1] }
    orig_indx = _orig_point.present? && all_point_list.index(_orig_point).presence || -1
    all_point_list[0..(orig_indx)].select{ |p| p[1] }.map(&:first)
  end

  def entry_point(lr, added_pickup_from_facilities = [])
    temp = match_origin(lr, added_pickup_from_facilities)
    _pickup_points = pickup_points + added_pickup_from_facilities
    _pickup_points.include?(temp) ? temp : origin_facility_id
  end

  def exit_point(lr, entry_point, added_drop_to_facilities = [])
    temp = match_destination(lr, entry_point, true, added_drop_to_facilities)
    _drop_points = drop_points + added_drop_to_facilities
    _drop_points.include?(temp) ? temp : destination_facility_id
  end

  def remove_drop_points_before_orig(locations_to_consider, orig_point) 
    orig_index = orig_point && locations_to_consider.rindex(orig_point) || -1
    (orig_index >= 0) ? locations_to_consider[orig_index + 1 .. -1] : locations_to_consider
  end

  def matches_trip_schedule?(lr, manifest_date, origin_point=nil, drop_point=nil)
    @consider_trip_schedule = TripSchedule.count > 0 if @consider_trip_schedule.nil?
    return true if @consider_trip_schedule.blank?
    schedule = nil
    origin_point = lr.consignor_address_id if origin_point.blank?
    drop_point = lr.consignee_address_id if drop_point.blank?

    if manifest_date.present? && should_consider_specific_locations && 
        origin_point.present? && drop_point.present?
      schedule = TripSchedule.where(origin_facility_id: origin_point).where(destination_facility_id: drop_point).first
    end
    schedule.blank? || schedule.services_on?(manifest_date.try(:to_date).try(:cwday))
  end

  def pickup_points(full_objects=false)
    pickup_points = []
    if should_consider_specific_locations && static_route.present?
      arr = stop_sequences.sort_by(&:position).select { |s| s.is_pickup_point }
      pickup_points = full_objects == true ? arr.map(&:facility) : arr.map(&:facility_id)
    end
    f  = full_objects == true ? origin_facility : origin_facility_id
    pickup_points.unshift(f) if f.present?
    pickup_points
  end

  def drop_points(full_objects=false)
    drop_points = []
    if should_consider_specific_locations && static_route.present?
      arr = stop_sequences.sort_by(&:position).select { |s| s.is_drop_point }
      drop_points = full_objects == true ? arr.map(&:facility) : arr.map(&:facility_id)
    end
    f = full_objects == true ? destination_facility : destination_facility_id
    drop_points.push(f) if f.present?
    drop_points
  end

  def non_origin_pickup_points(full_objects=false)
    _pickup_points = pickup_points(full_objects)
    _origin = full_objects ? origin_facility : origin_facility_id
    _pickup_points - [_origin]
  end

  def non_destination_drop_points(full_objects=false)
    _drop_points = drop_points(full_objects)
    _destination = full_objects ? destination_facility : destination_facility_id
    _drop_points - [_destination]
  end

  def transit_points(full_objects=false)
    transit_points = []
    if should_consider_specific_locations && static_route.present?
      arr = full_objects ? stop_sequences.sort_by(&:position).select(&:is_transit_point).map(&:facility) : 
                            stop_sequences.sort_by(&:position).select(&:is_transit_point).map(&:facility_id)
      transit_points.push(*arr)
    end
    transit_points.uniq
  end

  def extended_transit_points(lr=nil)
    return [] unless transit_points_extended?
    ExtensionManager.call_extension(:extended_transit_points, participants, {lane: self, lr: lr}).presence || []
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :shipper, :company_id => shipper_id}
      array << {:role => :service_provider, :company_id => service_provider_id}
    end
  end

  def pickup_point_list
    @pickup_point_list ||= pickup_points(full_objects=true).map { |f| [f.full_name, f.id] }.unshift(['Select', nil])
  end

  def drop_point_list
    @drop_point_list ||= drop_points(full_objects=true).map { |f| [f.full_name, f.id] }.unshift(['Select', nil])
  end

  def all_points(full_objects=false)
    # all lane stops including origin and destination.
    # nils or duplicate should NOT be removed
    if @all_points.nil?
      @all_points = Array.new.tap do |arr|
        arr.push(origin_facility_id)
        if should_consider_specific_locations && static_route.present?
          stops =  static_route.stop_sequences.sort_by(&:position)
          arr.push(stops.map(&:facility_id))
        end
        arr.push(destination_facility_id)
      end.flatten
    end
    full_objects ? Facility.where(id: @all_points).all : @all_points
  end

  def unique_points(full_objects=true)
    all_points(full_objects).compact.uniq
  end

  def all_coordinate_ids
    @all_coordinate_ids ||= ([origin_coordinate_id, destination_coordinate_id] + static_route_stop_coordinates).uniq
  end

  def static_route_stop_coordinates
    return @static_route_stop_coordinates unless @static_route_stop_coordinates.nil?

    if should_consider_specific_locations && static_route.present?
      @static_route_stop_coordinates = static_route.stop_sequences.map{|s| s.facility}.map{|f| \
                                                  f.set_coordinate if f.coordinate.blank?; f.coordinate.id}
    end

    @static_route_stop_coordinates ||= []
  end

  def origin_region_radius_value
    if @origin_region_radius_value.blank?
      radius = origin_region_radius
      @origin_region_radius_value = radius.blank? ? DEFAULT_REGION_RADIUS : radius
    end
    @origin_region_radius_value
  end

  def destination_region_radius_value
    if @destination_region_radius_value.blank?
      radius = destination_region_radius
      @destination_region_radius_value =  radius.blank? ? DEFAULT_REGION_RADIUS : radius
    end
    @destination_region_radius_value
  end

  def build_lane_services(current_company, _lane_type = nil)
    all_provided_services = _lane_type.present? && _lane_type != Lane::OPERATION ? 
                                                               provided_services_for_non_operation_lane(current_company, _lane_type) : 
                                                               current_company.provided_services_for_transportation
    subscribed_provided_service_option_ids = lane_services.map { |ls| ls.provided_service_option_id }

    all_provided_services.each do |ps|
      ps.provided_service_options.each do |pso|
        unless subscribed_provided_service_option_ids.include?(pso.id)
          self.lane_services.build(:provided_service_option_id => pso.id, :service_option_id => pso.service_option_id)
        end
      end
    end

    lane_services.map do |ls|
      ls.is_new_record  = ls.new_record? ? true  : false
      ls.is_subscribed  = ls.new_record? ? false : true
      ls
    end
  end

  def provided_services_for_non_operation_lane(company, _type)
    _pso = company.provided_service_options.map{|pso| pso.transit_provided_service_option.nil? ? pso : pso.transit_provided_service_option}.uniq if _type == Lane::SERVICE
    _pso = company.provided_service_options.map{|pso| pso.rateable_provided_service_option.nil? ? pso : pso.rateable_provided_service_option}.uniq if _type == Lane::CONTRACT
    _ps = _pso.map(&:provided_service).uniq
  end

  def update_lane_services!(lane_services_params)
    to_be_created     = lane_services_params.select { |k, v| v["is_new_record"] == "true" && v["is_subscribed"] == "true" }
    to_be_updated     = lane_services_params.select { |k, v| v["is_new_record"] == "false" && v["is_subscribed"] == "true" }
    to_be_deleted     = lane_services_params.select { |k, v| v["is_new_record"] == "false" && v["is_subscribed"] == "false" }
    flag              = true
    Lane.transaction do
      to_be_created.each do |key, value|
        flag = self.lane_services.create!(value) && flag
      end
      to_be_updated.each do |key, value|
        ls = self.lane_services.find_by_id(value['id'].to_i)
        if ls.present?
          flag = ls.update_attributes!(value) && flag
        end
      end
      to_be_deleted.each do |key, value|
        ls = self.lane_services.find_by_id(value['id'].to_i)
        if ls.present?
          flag = ls.destroy && flag
        end
      end
    end
    flag
  end

  def delete_all_orign_or_destination_addnl_attrs!(delete_all_origin, delete_all_destination)
    to_be_deleted = []
    to_be_deleted = lane_addnl_attrs if delete_all_origin && delete_all_destination
    to_be_deleted = to_be_deleted + origin_addnl_attrs if origin_addnl_attrs.present? && to_be_deleted.blank? && delete_all_origin
    to_be_deleted = to_be_deleted + destination_addnl_attrs if destination_addnl_attrs.present? && to_be_deleted.blank? && delete_all_destination
    to_be_deleted.map(&:destroy) if to_be_deleted.present?
  end

  def update_lane_addnl_attrs!(lane_addnl_attrs_params, delete_all_origin, delete_all_destination)
    lane_addnl_attrs_params = [] if lane_addnl_attrs_params.blank?
    to_be_created = lane_addnl_attrs_params.select { |k, v| v["id"].blank? && keep_lane_addnl_attr?(v, delete_all_origin, delete_all_destination) }
    to_be_deleted = lane_addnl_attrs_params.select { |k, v| v["id"].present? && !keep_lane_addnl_attr?(v, delete_all_origin, delete_all_destination) }
    flag = true
    Lane.transaction do
      to_be_created.each do |key, value|
        flag = flag && self.lane_addnl_attrs.create!(value)
      end

      to_be_deleted.each do |key, value|
        attr = self.lane_addnl_attrs.find_by_id(value['id'].to_i)
        if attr.present?
          flag = flag && attr.destroy
        end
      end
     flag = flag && delete_all_orign_or_destination_addnl_attrs!(delete_all_origin, delete_all_destination)
    end
    flag
  end

  def is_location_changed?(str, loc_type, loc_id)
    return false if str.nil?
    _type, _type_id = str.split('|')
    _type != loc_type || _type_id.to_i != loc_id
  end

  def save_lane_and_update_lane_services!(params, ctrlr=nil, org_dest_update=false)
    lane_services_params = params.delete(:lane_services_attributes)
    lane_addnl_attrs_params = params.delete(:lane_addnl_attrs_attributes)
    Lane.transaction do

      if ctrlr.nil?
        delete_all_origin_attrs = params[:has_origin_attrs].blank? || params[:has_origin_attrs] != "true"
        delete_all_destination_attrs = params[:has_destination_attrs].blank? || params[:has_destination_attrs] != "true"
      elsif ctrlr == "lanes2"
        delete_all_origin_attrs      = is_location_changed?(params[:origin_coordinatable_str], self.origin.class.name, self.origin.try(&:id))
        delete_all_destination_attrs = is_location_changed?(params[:destination_coordinatable_str], self.destination.class.name, self.destination.try(&:id))
      end

      self.skip_denormalized_update = true
      self.update_attributes!(params) 
      self.update_lane_services!(lane_services_params) && 
             update_lane_addnl_attrs!(lane_addnl_attrs_params, delete_all_origin_attrs, delete_all_destination_attrs) unless org_dest_update
      set_denormalized_city_state!
    end
  end

  def save_lane_and_update_lane_services(params, ctrlr=nil, org_dest_update=false)
    Lane.shipx_transaction do
      save_lane_and_update_lane_services!(params, ctrlr, org_dest_update)
    end
  end

  def customer_lane?
    customer_contract_id.present? && customer_contract.present?
  end

  def generic_lane?
    service_provider.present?
  end

  def has_partial_lane_service?
    lane_services.select { |s| !s.is_full_load_service? }.size > 0
  end

  def accessable?(company_id) 
    accessable = has_permission?(company_id) 
    accessable = accessable || (service_provider.present? && service_provider.vendor_ids.include?(company_id))
    accessable = accessable || (service_provider.present? && service_provider.customer_ids.include?(company_id))
    accessable 
  end

  def all_eligible_lrs(user=nil, manifest_date=nil, pickup_from_facilities=nil, drop_to_facilities=nil, skipped_facilities = nil)
    return [] if vehicle_request_only?
    include_arr = [{consignee_address: [:coordinate]}]
    include_arr << {service_lane: :stop_sequences}
    include_arr << :transport_order_extension
    include_arr << :provided_service
    include_arr << :manifest_lrs
    include_arr << :service
    include_arr << :quote
    include_arr << :vehicle_reached_events
    include_arr << :consignment_invoice
    include_arr << :lr_contents
    include_arr << :secondary_transport_orders unless is_outsourced_delivery_lane?

    if origin_region?
      include_arr << {current_location_facility: [:coordinate]} 
      include_arr << {:serving_facility_at_origin => [:coordinate]} if is_pickup_lane? || is_delivery_lane?
      include_arr << {:consignor_address => [:coordinate]} if is_pickup_lane? || is_delivery_lane?
    end

    if destination_region?
      include_arr << {:serving_facility_at_destination => [:coordinate]} 
    end

    _pso_ids = provided_service_options.reject(&:is_self_pickup?).map(&:id)
    _statuses = [TransportOrder::CREATED, TransportOrder::PICKUP_RECORDED]
    _statuses += [TransportOrder::DISPATCHED] if is_delivery_lane? || is_line_haul_lane?

    query = Lr.where(archive: false).
             where(service_provider_id: service_provider_id).
             where(state: _statuses).
             where(provided_service_option_id: _pso_ids).
             #where(is_full_load: false). # add ftl also into manifest
             select(:id)

    case consider_permit_hold
    when "Y"
      query = query.where('exists (select 1 from consignment_holds where lr_id = transport_orders.id and hold_type = ?) OR exists (select 1 from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id and hold_type = ?)', ConsignmentHold::HOLD_ON_PERMITS, ConsignmentHold::HOLD_ON_PERMITS)
    when "N"
      query = query.where('not exists (select 1 from consignment_holds where lr_id = transport_orders.id and hold_type = ?) AND not exists (select 1 from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id and hold_type = ?)', ConsignmentHold::HOLD_ON_PERMITS, ConsignmentHold::HOLD_ON_PERMITS)
    end

    case consider_draft_lr
    when "Y"
      query = query.where('exists (select 1 from transport_order_extensions where transport_order_id = transport_orders.id and draft = ?)', true)
    when "N"
      query = query.where('not exists (select 1 from transport_order_extensions where transport_order_id = transport_orders.id and draft = ?)', true)
    end

    if is_operation_lane?
      if shipper_or_group_at_primary_level?
        query = query.where(shipper_id: valid_shipper_ids_for_lane_selection)
      elsif shipper_or_group_at_secondary_level?
        query = query.where('outsourced_from_lr_id is not null')
        query = query.where('exists (select 1  from transport_orders outsourced where outsourced.id =  transport_orders.outsourced_from_lr_id and shipper_id in (?))', valid_shipper_ids_for_lane_selection)
      end
      query = query.where(consignor_company_id: valid_included_consignor_ids_for_lane_selection) if consignor_included_tags.present?        
      query = query.where(consignee_company_id: valid_included_consignee_ids_for_lane_selection) if consignee_included_tags.present?    
      query = query.where('consignor_company_id NOT IN (?)', valid_excluded_consignor_ids_for_lane_selection) if consignor_excluded_tags.present?       
      query = query.where('consignee_company_id NOT IN (?)', valid_excluded_consignee_ids_for_lane_selection) if consignee_excluded_tags.present?
    end
    query = query.where('not exists (select 1 from manifest_lrs where lr_id = transport_orders.id and status not in (?))', ManifestLr::UNLOADED_STATUS_LIST)

    query = query.where('is_drop_to_door = ? or is_drop_to_door is null', true) if is_delivery_lane?


#### This should be last part of query since we are doing some union stuff in the end
    if origin_region? && pickup_from_facilities.nil?
      query = query.where('current_location_facility_id is not null')
    else
      _pickup_points = pickup_from_facilities.nil? ? pickup_points : pickup_from_facilities
      points = user.present? ? user.all_my_subscribed_facility_ids & _pickup_points : _pickup_points
      points = points.first if points.try(:size) == 1
      if points.blank?
        query = query.where("1 = 2")
      elsif is_pickup_lane? || is_delivery_lane?
        query1 = query.where(current_location_facility_id: points)
        query2 = query.where(serving_facility_at_origin_id: points).where('current_location_facility_id is not null')
        query = Lr.find_by_sql(query1.to_sql + " UNION " + query2.to_sql)
      else
        query = query.where(current_location_facility_id: points)
      end
    end
    lr_ids = query.map(&:id)
    lrs = []
    lr_ids.each_slice(2000) do |batch|
      query = Lr.where(id: batch).includes(include_arr)
      lrs += query.select { |lr| can_lr_be_selected?(lr) && selectable_for_manifest?(lr, manifest_date, true, pickup_from_facilities, drop_to_facilities, skipped_facilities) }
    end
    lrs
  end

  def can_lr_be_selected?(lr)
    return false if lr.internal? && lr.consignee_address_id.present? && lr.consignee_address_id == lr.current_location_facility_id
    lr.outsourced? || can_non_outsourced_lr_be_selected?(lr)
  end

  def can_lr_consignor_and_consignee_be_selected?(lr)
    can_lr_be_selected = consignor_included_tags.blank? || lr.consignor_company_id.in?(valid_included_consignor_ids_for_lane_selection)
    can_lr_be_selected &&= (consignor_excluded_tags.blank? || !lr.consignor_company_id.in?(valid_excluded_consignor_ids_for_lane_selection))
    can_lr_be_selected &&= (consignee_included_tags.blank? || lr.consignee_company_id.in?(valid_included_consignee_ids_for_lane_selection))
    can_lr_be_selected &&= (consignee_excluded_tags.blank? || !lr.consignee_company_id.in?(valid_excluded_consignee_ids_for_lane_selection))
    can_lr_be_selected
  end

  def can_non_outsourced_lr_be_selected?(lr)
    is_outsourced_delivery_lane? ? !lr.is_full_load? : !lr.direct_procured? # we do not have capability to create last mile LR/Challan for full load
  end

  def selectable_for_manifest?(lr, manifest_date=nil, consider_drop_points=true, pickup_from_facilities=[], drop_to_facilities=[], skipped_facilities = [])
    ret = (orig_point = match_origin(lr, pickup_from_facilities)) && 
          (drop_point = match_destination(lr, orig_point, consider_drop_points, drop_to_facilities, skipped_facilities)) && 
          (!should_consider_specific_locations || matches_trip_schedule?(lr, manifest_date, orig_point, drop_point)) 
    set_lr_drop_point(lr, drop_point) if ret.present?
    ret
  end

  def set_lr_drop_point(lr, drop_point_id)
    return unless is_line_haul_lane? #applicable to linehaul and feeder
    drop_facility = drop_points(true).detect { |f| f.id == drop_point_id }
    lr.drop_point, lr.drop_point_name = drop_facility&.id, drop_facility&.facility_name_with_city_state
  end

  def all_eligible_lrs_new(user=nil, manifest_date=nil, pickup_from_facilities=nil)
    return [] if vehicle_request_only?
    include_arr = [{consignee_address: [:coordinate]}]
    include_arr << {service_lane: :stop_sequences}
    include_arr << :provided_service
    include_arr << :manifest_lrs
    include_arr << :transport_order_extension
    include_arr << :secondary_transport_orders unless is_outsourced_delivery_lane?

    if origin_region?
      include_arr << {current_location_facility: [:coordinate]}
      include_arr << {:serving_facility_at_origin => [:coordinate]} if is_pickup_lane? || is_delivery_lane?
      include_arr << {:consignor_address => [:coordinate]} if is_pickup_lane? || is_delivery_lane?
    end

    if destination_region?
      include_arr << {:serving_facility_at_destination => [:coordinate]}
    end

    _pso_ids = provided_service_options.reject(&:is_self_pickup?).map(&:id)
    _statuses = [TransportOrder::CREATED, TransportOrder::PICKUP_RECORDED]
    _statuses += [TransportOrder::DISPATCHED] if is_delivery_lane? || is_line_haul_lane

    query = Lr.where(archive: false).
             where(service_provider_id: service_provider_id).
             where(state: _statuses).
             where(provided_service_option_id: _pso_ids).
             #where(is_full_load: false). # add ftl also into manifest
             includes(include_arr)

    case consider_permit_hold
    when "Y"
      query = query.where('exists (select 1 from consignment_holds where lr_id = transport_orders.id and hold_type = ?) OR exists (select 1 from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id and hold_type = ?)', ConsignmentHold::HOLD_ON_PERMITS, ConsignmentHold::HOLD_ON_PERMITS)
    when "N"
      query = query.where('not exists (select 1 from consignment_holds where lr_id = transport_orders.id and hold_type = ?) AND not exists (select 1 from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id and hold_type = ?)', ConsignmentHold::HOLD_ON_PERMITS, ConsignmentHold::HOLD_ON_PERMITS)
    end

    case consider_draft_lr
    when "Y"
      query = query.where('exists (select 1 from transport_order_extensions where transport_order_id = transport_orders.id and draft = ?)', true)
    when "N"
      query = query.where('not exists (select 1 from transport_order_extensions where transport_order_id = transport_orders.id and draft = ?)', true)
    end

    if is_operation_lane?
      if shipper_or_group_at_primary_leve?
        query = query.where(shipper_id: valid_shipper_ids_for_lane_selection)
      elsif shipper_or_group_at_secondary_level?
        query = query.where('outsourced_from_lr_id is not null')
        query = query.where('exists (select 1  from transport_orders outsourced where outsourced.id =  transport_orders.outsourced_from_lr_id and shipper_id in (?))', valid_shipper_ids_for_lane_selection)
      end
    end
    query = query.where('not exists (select 1 from manifest_lrs where lr_id = transport_orders.id and status <> ?)', 'unloaded')

    query = query.where('is_drop_to_door = ? or is_drop_to_door is null', true) if is_delivery_lane?

#### This should be last part of query since we are doing some union stuff in the end
    if origin_region? && pickup_from_facilities.nil?
      query = query.where('current_location_facility_id is not null')
    else
      _pickup_points = pickup_from_facilities.nil? ? pickup_points : pickup_from_facilities
      points = user.present? ? user.all_my_subscribed_facility_ids & _pickup_points : _pickup_points
      points = points.first if points.try(:size) == 1
      if points.blank?
        query = query.where("1 = 2")
      elsif is_pickup_lane? || is_delivery_lane?
        query1 = query.where(current_location_facility_id: points)

        #also find Lrs that has not left the origin with pickup branch same as pikcup points.
        query2 = query.where(serving_facility_at_origin_id: points).
                       where(state: [TransportOrder::CREATED, TransportOrder::PICKUP_RECORDED]).
                       where('consignor_address_id is null or consignor_address_id = current_location_facility_id')
        query = Lr.find_by_sql(query1.to_sql + " UNION " + query2.to_sql)
      else
        query = query.where(current_location_facility_id: points)
      end
    end
    #query.select { |lr| !lr.has_active_manifest? && selectable_for_manifest?(lr, manifest_date) }
    query.select { |lr| can_lr_be_selected?(lr) && selectable_for_manifest?(lr, manifest_date) }
  end

  def selectable_for_manifest_new?(lr, manifest_date=nil)
    (orig_point = match_origin_new(lr)) && (drop_point = match_destination(lr, orig_point)) && (!should_consider_specific_locations || matches_trip_schedule?(lr, manifest_date, orig_point, drop_point))
  end

  def consolidation_allowed?
    false # disable consolidation for now
    #@consolidation_allowed ||= (!destination_region?) && (destination_facility_id != origin_facility_id)
  end

  def circular_static_route?
    @ciruclar_static_route ||= circular_route? && should_consider_specific_locations && static_route.present?
  end

=begin
  def special_access_to_lane_origin?(user) 
    special_access_to_lane_endpoint?(user, 'origin')
  end

  def special_access_to_lane_destination?(user)
    special_access_to_lane_endpoint?(user, 'destination')
  end

  def special_access_to_lane_endpoint?(user, type)
    closest_facility = nil
    endpoint = send(type)
    endpoint_coordinate = send("#{type}_coordinate")
    check_ship_from = (type == 'origin')
    check_ship_to = !check_ship_from

    primary_facility = user.try(:primary_facility)
    if primary_facility.present? && primary_facility.state == endpoint_coordinate.try(:state) && 
            (!endpoint.is_a?(Facility) || endpoint.try(:company_id) != service_provider_id)
      facilities = service_provider.facilities.where(state: primary_facility.state).all
      
      if facilities.present?
        closest_facility = (facilities.size == 1) ? facilities.first : 
                  service_provider.closest_facility(endpoint_coordinate, 500, facilities, check_ship_from, check_ship_to)
      end
    end
    return closest_facility.present? && closest_facility.id == primary_facility.try(:id)
  end
=end

  def origin_addnl_attrs
    return @origin_addnl_attrs if @origin_addnl_attrs.present?
    @origin_addnl_attrs = lane_addnl_attrs.select{|x| x.for_origin?}
  end

  def destination_addnl_attrs
    return @destination_addnl_attrs if @destination_addnl_attrs.present?
    @destination_addnl_attrs = lane_addnl_attrs.select{|x| x.for_destination?}
  end

  def has_origin_attrs
    origin_addnl_attrs.present?
  end

  def has_destination_attrs
    destination_addnl_attrs.present?
  end

  def origin_extended_region_description
    if has_origin_attrs
      "Specific pincodes"
    elsif any_location_in_origin_city 
      "Same city"
    elsif any_location_in_origin_state
      "Same state"
    else
      ""
    end
  end

  def destination_extended_region_description
    if has_destination_attrs
      "Specific pincodes"
    elsif any_location_in_destination_city 
      "Same city"
    elsif any_location_in_destination_state
      "Same state"
    else
      ""
    end
  end

  def default_manifest_service_option_id
    get_active_default_trip_service || get_first_active_ftl_lane_service
  end

  def get_active_default_trip_service
    default_trip_service_id if default_trip_service.try(:active?)
  end

  def get_first_active_ftl_lane_service
    _lss = lane_services.compact.select{|ls| ls.provided_service_option.try(:active?) }
    _ls  = _lss.detect(&:is_full_load_service?) || _lss.first
    _ls.try(:provided_service_option_id)
  end

  def active_contracts
    return @active_contracts if @active_contracts.present?
    @active_contracts = is_contract_lane? ? Contract.contracts_for(self) : []
  end

  def customer_contracts
    active_contracts.select { |c| c.vendor_id == service_provider_id }
  end

  def vendor_contracts
    active_contracts.select { |c| c.customer_id == service_provider_id }
  end

  def lane_priority_val
    [origin_priority, desitination_priority].sort.join + radius_for_sorting
  end

#  def pickup_branch(full_objects=false)
#    return nil unless is_service_lane?
#    of = full_objects ? origin_facility : origin_facility_id
#    [of, transit_points(full_objects).first].detect do |facility|
#      facility.present? && service_provider.is_ship_from_branch?(facility)
#    end
#  end

  def pickup_branch_id_from_stops(lr, stops)
    [origin_facility_id, [stops].flatten.first].detect do |facility|
      facility.present? && service_provider.is_ship_from_branch?(facility)
    end
  end

#  def delivery_branch(full_objects=false)
#    return nil unless is_service_lane?
#    df = full_objects ? destination_facility : destination_facility_id
#    [df, transit_points(full_objects).last].detect do |facility|
#      facility.present? && service_provider.is_ship_to_branch?(facility)
#    end
#  end

  def delivery_branch_id_from_stops(lr, stops)
    [destination_facility_id, [stops].flatten.last].detect do |facility|
      facility.present? && service_provider.is_ship_to_branch?(facility)
    end
  end

  def display_lane_type
    types = []
    types << "Service" if is_service_lane?
    types << "Operation" if is_operation_lane?
    types << "Contract" if is_contract_lane?
    str_types = types.join("/")
    str_types.present? ? str_types << " Lane" : "--"
  end

  def display_lane_type_for_transporter
    if is_service_lane? && is_operation_lane?
      type = "Transit Time, Route"
    elsif is_service_lane?
      type = "Transit Time"
    elsif is_operation_lane?
      type = "Route"
    end
    type
  end

  def display_operation_type
    types = []
    types << "Pickup" if is_pickup_lane?
    types << "Delivery" if is_delivery_lane?
    types << "Line Haul" if is_line_haul_lane? && !is_feeder_lane?
    types << "Feeder" if is_feeder_lane?
    str_types = types.join("/")
    str_types.present? ? str_types << " Lane" : "--"
  end

  def customer_delivery?
    is_delivery_lane?
	  #return !(destination_facility.present? && destination_facility.company.is_a?(ServiceProvider) && destination_region_radius_value <= DEFAULT_REGION_RADIUS)
  end

  def single_pick?
    origin_is_facility? && !origin_region?
  end

  def single_drop?
    destination_is_facility? && !destination_region?
  end

  def single_pick_single_drop?
    single_pick? && single_drop?
  end

  def single_pick_multi_drop?
    is_delivery_lane? && single_pick? && !single_drop?
  end

  def multi_pick_single_drop?
    is_pickup_lane? && !single_pick? && single_drop?
  end

  def all_origin_schedules
    #stop_schedules.find_all_by_stop_type(StopSchedule::ORIGIN)
    stop_schedules.where(stop_type: StopSchedule::ORIGIN)
  end

  def origin_schedule(schedule_code=nil)
    origin_schedule = schedule_code.present? ? stop_schedules.find_by_stop_type_and_schedule_code(StopSchedule::ORIGIN, schedule_code) :
                                               nil
    origin_schedule
  end

  def destination_schedule(schedule_code=nil)
    dest_schedule = schedule_code.present? ? stop_schedules.find_by_stop_type_and_schedule_code(StopSchedule::DESTINATION, schedule_code):
                                             nil
  end

  def add_stop(attr) 
   Lane.shipx_transaction do 
    create_static_route! if static_route.blank?
    static_route.stop_sequences.create!(:facility_id => attr[:facility_id], :position => "#{Time.now.to_i}", :is_pickup_point => attr[:is_pickup_point] == "1" ? true : false, :is_drop_point => attr[:is_drop_point] == "1" ? true : false, :is_transit_point => attr[:is_transit_point] == "1" ? true : false)
   end
  end

  def create_specific_route
    create_static_route!  if static_route.blank?  
  end

  def originating_from(current_facility_id)
    origin_facility_id.present? && current_facility_id == origin_facility_id ? 0 : 1
  end

  def planner_sort_sequence(current_facility_id)
    [originating_from(current_facility_id), stop_sequences.size, name]
  end

  def get_origin_display(current_company_id)
    if origin_extended_region_description.blank?
      origin.try(:show_name, current_company_id)
    elsif origin_extended_region_description == "Same city"
      "#{origin_coordinate.try(:city)}, #{origin_coordinate.try(:state)}" 
    elsif origin_extended_region_description == "Same state"
      "#{origin_coordinate.try(:state)}" 
    elsif origin_extended_region_description == "Specific pincodes"
      "Specific Pincodes"
    end 
  end

  def get_destination_display(current_company_id)
    if destination_extended_region_description.blank?
      destination.try(:show_name, current_company_id)
    elsif destination_extended_region_description == "Same city"
      "#{destination_coordinate.try(:city)}, #{destination_coordinate.try(:state)}" 
    elsif destination_extended_region_description == "Same state"
      "#{destination_coordinate.try(:state)}" 
    elsif destination_extended_region_description == "Specific pincodes"
      "Specific Pincodes"
    end 
  end

  def show_lane_type?
    is_service_lane || is_operation_lane || is_contract_lane
  end

  def show_operation_type?
    is_pickup_lane || is_delivery_lane || is_line_haul_lane
  end

  def consider_permit_hold_readable
    case consider_permit_hold
    when "Y" then "Only Held"
    when "N" then "Not Held"
    else "All"
    end
  end

  def consider_draft_lr_readable
    case consider_draft_lr
    when "Y" then "Included"
    when "N" then "Excluded"
    else "All"
    end
  end

  def get_lane_planning_attribute
    return lane_planning_attribute if lane_planning_attribute.present?
    self.build_lane_planning_attribute
  end

  def save_or_update_lane_planning_attribute!(attrs)
    if lane_planning_attribute.present?
      lane_planning_attribute.update_attributes!(attrs)
    else
      self.build_lane_planning_attribute(attrs).save!
    end
  end

  def can_auto_create_trips?
    is_operation_lane? &&
      lane_planning_attribute.try(:auto_create_trip?).present? &&
      lane_planning_attribute.try(:no_of_vehicles).to_i > 0 &&
      lane_planning_attribute.try(:truck_category_id).present?
  end

  def can_create_trip_by_schedule?(schedule_code)
    auto_create_trip_by_schedule?(schedule_code) &&
      !automatic_trips_created_for_today?(auto_trip_departure_time(schedule_code).try(:to_date), schedule_code)
  end

  def auto_create_trips!(pso_id, schedule_code)
    no_of_trips = lane_planning_attribute.try(:no_of_vehicles).to_i
    truck_category_id = lane_planning_attribute.try(:truck_category_id)
    return unless no_of_trips > 0 && truck_category_id.present?

    trips_created = 0
    (1..no_of_trips).each do |trip|
      manifest_params = { manifest_date: auto_trip_manifest_date,
                          provided_service_option_id: pso_id,
                          truck_category_id: truck_category_id,
                          service_provider_id: self.service_provider_id,
                          schedule_code: schedule_code
                        }
      manifest = self.manifests.create!(manifest_params)
      trips_created += 1
    end
    trips_created
  end

  def facility_pair
    return @facility_pair if @facility_pair.present?
    if origin_coordinate_id.present? && destination_coordinate_id.present?
      @facility_pair = FacilityPair.where(origin_coordinate_id: origin_coordinate_id).
                          where(destination_coordinate_id: destination_coordinate_id).
                          where(service_provider_id: service_provider_id).first
    end
    @facility_pair = @facility_pair.presence || FacilityPair.new
  end

  def distance
    case
    when map_distance.to_f > 0.0 then map_distance
    when facility_pair.try(:distance).to_f > 0.0 then facility_pair.distance
    else 0.0
    end
  end

  def latlng_distance
    arc.try(:length).to_f
  end

  def set_denormalized_city_state!
    self.origin_city, self.origin_state = get_origin_city, get_origin_state
    self.destination_city, self.destination_state = get_destination_city, get_destination_state
    self.lane_priority = lane_priority_val
    self.skip_denormalized_update = true
    save!
  end

  def compute_trip_distance?
    is_operation_lane? && lane_planning_attribute.try(:compute_trip_distance?).present?
  end

  def consider_pickup_points_only_consignor?
    is_operation_lane? && (lane_planning_attribute.blank? || lane_planning_attribute.try(:consider_pickup_points_only_consignor?).present?)
  end

  def consider_drop_points_only_consignee?
    is_operation_lane? && (lane_planning_attribute.blank? || lane_planning_attribute.try(:consider_drop_points_only_consignee?).present?)
  end
  
  def can_edit?(company)
    return false if company.blank?
    editable?(company.id) ||
      (company.shipx_customer? && !service_provider.shipx_customer? &&
        company.vendors.where(id: service_provider_id).present?)
  end

  def fetch_planner_data(user)
    lrs = all_eligible_lrs(user, Time.current)
    lrs_weight = lrs.map { |lr| lr.weight_in_tonnes.to_f}.sum
    lrs_volume = lrs.map { |lr| lr.volume_in_cft.to_f}.sum
    lrs_charges = lrs.map {|lr| lr.total_charges.to_f}.sum
    if is_line_haul_lane?
      drop_points_lrs = lrs.group_by(&:drop_point).map do |drop_point_id, _lrs|
        f = drop_points(true).detect { |d| d.id == drop_point_id }
        {:lane_name => self.name, :stop_name => f&.full_name, :lane_stop_lrs_count => _lrs.size, :lane_stop_lrs_weights =>  _lrs.map { |lr| lr.weight_in_tonnes.to_f}.sum.round(3)}
      end
    end
    drop_points_lrs = [{:lane_name => self.name, :stop_name => "", :lane_stop_lrs_count => 0, :lane_stop_lrs_weights =>  "0.0"}] unless drop_points_lrs.present?
    {:number_of_consignments => lrs.size, :number_of_weights => lrs_weight.round(3).to_f, :number_of_manifests => active_manifests.size, :number_of_volumes => lrs_volume.round(3).to_f, :total_charges => lrs_charges.round(3).to_f, :drop_points_lrs => drop_points_lrs}
  end

  def ftl_provided_service_option_list
    ftl_pso_list = self.lane_services.select { |s| s.is_full_load_service? }
    return ftl_pso_list.unshift(['Select Service',""]) if ftl_pso_list.blank?
    ftl_pso_list = ftl_pso_list.map(&:provided_service_option).reject(&:is_disabled?).collect { | pso | [pso.name, pso.id]}
    ftl_pso_list = self.default_trip_service.try(:id).present? ? ftl_pso_list.unshift([self.default_trip_service.name, self.default_trip_service_id]).uniq : ftl_pso_list.unshift(['Select Service',""])
    ftl_pso_list
  end

  def lane_sp_ftl_service_option_list
    lane_sp_ftl = self.service_provider.provided_service_options.select { |s| s.is_full_load_service? }
    lane_sp_ftl = lane_sp_ftl.collect { | pso | [pso.name, pso.id]}.unshift(['Select Service',nil])
    lane_sp_ftl
  end

  def all_service_option_list
    lane_sp_ptl = self.service_provider.provided_service_options
    lane_sp_ptl = lane_sp_ptl.collect { | pso | [pso.name, pso.id]}.unshift(['Select Service',nil])
    lane_sp_ptl
  end



  def validate_radius_if_circle_present
    errors.add(:base, "Mandatory field: Radius should be selected") if (origin_coordinatable_str_circle.present? && origin_region_radius.nil?) ||
                                                                   (destination_coordinatable_str_circle.present? && destination_region_radius.nil?)
  end

  def can_deactivate_lane_for(lane_type)
    if lane_type == Lane::OPERATION
      !Manifest.where(lane_id: self.id, status: 'active').exists?
    elsif lane_type == Lane::SERVICE
      !TransportOrder.where(service_lane_id: self.id).where(state: [TransportOrder::CREATED, TransportOrder::PICKUP_RECORDED, TransportOrder::DISPATCHED]).exists?
    else
      true
    end
  end

  def deactivate_lane(lane_type)
    if lane_type == Lane::SERVICE
      self.is_service_lane = false
    elsif lane_type == Lane::CONTRACT
      self.is_contract_lane = false
    elsif lane_type == Lane::OPERATION
      self.is_operation_lane, self.is_planner_lane = false
    end
    self.save
  end

  def deactivate_lane_attr
    self.update_attributes!(is_service_lane: false,is_contract_lane: false,is_operation_lane: false, is_planner_lane: false)
  end

  def get_closest_schedule_code(time = Time.now)
    curr_time_in_minutes = (time.hour)*60 + time.min
    nearest_schedule_code = nil
    all_origin_schedules.each do |os|
      _hr, _min = os.departure_time.split(":").map(&:to_i)
      diff = (((_hr*60 + _min) - curr_time_in_minutes ).abs).to_i
      if @diff_in_min.nil? || @diff_in_min > diff
        nearest_schedule_code = os.schedule_code
        @diff_in_min = diff 
      end
    end
    nearest_schedule_code
  end

  def validate_origin_and_destination
    if origin_coordinate_id_changed? || origin_region_radius_changed? || any_location_in_origin_state_changed? ||
        any_location_in_origin_city_changed? || origin_coordinatable_str.present?
      _o_type, _o_id = origin_coordinatable_str.split("|") if origin_coordinatable_str.present?
      if _o_type == "State" && _o_id.nil?
         errors.add(:base, "Origin State is mandatory")
      elsif _o_type == "City" && _o_id.nil?
         errors.add(:base, "Origin City is mandatory")
      elsif _o_type == "Region" && _o_id.nil?
         errors.add(:base, "Origin Region is mandatory")
      elsif _o_type == "Circle" && _o_id.nil?
         errors.add(:base, "Origin Circle's Facility is mandatory")
      elsif !origin_coordinatable_str.nil? && _o_type.nil? && (origin_coordinatable_str_circle.nil? || origin_coordinatable_str_facility.nil?)
         errors.add(:base, "Origin Facility is mandatory")
      end
    end

    if destination_coordinate_id_changed? || destination_region_radius_changed? || any_location_in_destination_state_changed? ||
        any_location_in_destination_city_changed? || destination_coordinatable_str.present?
      _d_type, _d_id = destination_coordinatable_str.split("|") if destination_coordinatable_str.present?
      if _d_type == "State" && _d_id.nil?
         errors.add(:base, "Destination State is mandatory")
      elsif _d_type == "City" && _d_id.nil?
         errors.add(:base, "Destination City is mandatory")
      elsif _d_type == "Region" && _d_id.nil?
         errors.add(:base, "Destination Region is mandatory")
      elsif _d_type == "Circle" && _d_id.nil?
         errors.add(:base, "Destination Circle's Facility is mandatory")
      elsif !destination_coordinatable_str.nil? && _d_type.nil? && (destination_coordinatable_str_circle.nil? || destination_coordinatable_str_facility.nil?)
         errors.add(:base, "Destination Facility is mandatory")
      end
    end
  end

  def validate_ptl_service_present_for_outsourced_delivery_lane
    return unless is_outsourced_delivery_lane? && default_trip_service.present?
    errors.add(:base, "Outsourced delivery lane should have FTL as Default Service") unless default_trip_service.is_full_load_service?
  end

  def trip_schedule_list
    list = stop_schedules.map{|ss| [ss.schedule_code, ss.schedule_code]}
    list << [Manifest::ADHOC, ""]
    list.uniq
  end

  def company_group_holder
    cg = CompanyGroup.find_by_id(company_group_id)
    Company.find_by_id(cg.try(:holder_id))
  end

  def route_planning_required?
    is_operation_lane? && lane_planning_attribute&.route_planning_required? && service_provider.route_planning_integration_impl.present?
  end

  def route_planning_requested?
    route_planning_status == STATUS_REQUESTED
  end

  def can_request_route_planning?
    route_planning_status.blank? || route_planning_status == STATUS_COMPLETED
  end

  def plan_trips(replan_trip_ids=[], user, manifest_truck_category_list, manifest_date, appointment_slot)
    return unless service_provider.present? && route_planning_required? &&  can_request_route_planning?
    
    Lane.transaction do      
      manifests = Manifest.where(id: replan_trip_ids).preload(:dispatch_events, :manifest_lrs).select(&:cancelable?) if replan_trip_ids.present?
      manifests.map(&:cancel!) if manifests.present?

      self.update_attributes!(:route_planning_status => STATUS_REQUESTED)
      self.create_general_event({description: "Route Planning Requested."},user)
      if SidekiqWorker.is_worker_active?(PlanTripsForLaneWorker)
        Rails.logger.info("Lane---plan_trips---PlanTripsForLaneWorker---")
        PlanTripsForLaneWorker.perform_async(
          service_provider.id,
          service_provider.class.name,
          self.id,
          manifest_truck_category_list,
          manifest_date,
          appointment_slot
        )
      else
        Rails.logger.info("Lane---plan_trips---DelayedJob---")
        service_provider.send_later(
          :plan_trips_for_lane,
          self.id,
          manifest_truck_category_list,
          manifest_date,
          appointment_slot
        )
      end
    end
  end

  def create_general_event(attrs, user=nil, event_type=Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => user.try(:id),
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.current,
                        :reported_by => attrs[:reported_by].presence || user.try(:name),
                        :event_location => attrs[:event_location].presence || user.try(:facility).try(:full_name),
                        :description => attrs[:description])
  end

  def is_only_line_haul_or_feeder_lane?
    (!is_pickup_lane && !is_delivery_lane) && (is_line_haul_lane || is_feeder_lane)
  end

  def is_pickup_or_delivery_lane?
    (is_pickup_lane || is_delivery_lane)
  end

  def all_appointment_slots
    company_ids = [service_provider_id, shipper_id, valid_shipper_ids].flatten.uniq.select(&:present?)
    AppointmentSlot.get_all_appointment_slots_only_for(company_ids)
  end

  def active_slots
    companies = Company.where(id: [service_provider_id, shipper_id, valid_shipper_ids].flatten.uniq.select(&:present?)).all
    pso = ProvidedServiceOption.find_by_id default_manifest_service_option_id
    AppointmentSlot.get_appointment_slots_for(companies, pso)
  end

  def shipper_truck_categories
    shippers = Company.where(id: valid_shipper_ids_for_lane_selection).all
    shippers.map(&:truck_categories).flatten.compact.map { |s| [s.name, s.truck_category_id] }.uniq
  end

   def shipx_customer
    @shipx_customer ||= (service_provider.try(:shipx_customer?) && service_provider).presence ||
                         (shipper.try(:shipx_customer?) && shipper).presence ||
                         service_provider.try(:shipx_customer).presence ||
                         shipper.try(:shipx_customer).presence
    @shipx_customer
  end

  private

  def auto_create_trip_by_schedule?(schedule_code)
    auto_trip_departure_time(schedule_code).present? &&
      auto_trip_departure_time(schedule_code) - Time.current <= AUTO_TRIP_CREATE_WINDOW.hours
  end

  def automatic_trips_created_for_today?(manifest_date=Date.current, schedule_code=nil)
    manifests.where('schedule_code = ? AND manifest_date between ? and ?', schedule_code, manifest_date.beginning_of_day, manifest_date.end_of_day).exists?
  end

  def auto_trip_departure_time(schedule_code=nil)
    return @auto_trip_departure_time if @auto_trip_departure_time.present? && @s_code == schedule_code
    orig_schedule = stop_schedules.where(stop_type: "origin").detect{|ss| ss.schedule_code == schedule_code}
    @s_code = orig_schedule.try(&:schedule_code)
    @auto_trip_departure_time = orig_schedule.present? ? orig_schedule.try(:scheduled_departure_time) : nil
    @auto_trip_departure_time += 1.days if @auto_trip_departure_time.present? && @auto_trip_departure_time < Time.current
    @auto_trip_departure_time
  end

  def auto_trip_manifest_date
    auto_trip_departure_time.try(:to_date).presence || Time.current
  end

  def origin_class
    if origin_radius?
      if any_location_in_origin_city
        :city_with_radius
      elsif any_location_in_origin_state
        :state_with_radius
      else
        :basic_radius
      end
    else
      if has_origin_attrs || origin_region.try(:pins?)
        :list_of_pins
      elsif any_location_in_origin_city || origin_region.try(:cities?)
        :city_with_no_radius
      elsif any_location_in_origin_state || origin_region.try(:states?)
        :state_with_no_radius
      else
        :single_point
      end
    end
  end

  def destination_class
    if destination_radius?
      if any_location_in_destination_city
        :city_with_radius
      elsif any_location_in_destination_state
        :state_with_radius
      else
        :basic_radius
      end
    else
      if has_destination_attrs || destination_region.try(:pins?)
        :list_of_pins
      elsif any_location_in_destination_city || destination_region.try(:cities?)
        :city_with_no_radius
      elsif any_location_in_destination_state || destination_region.try(:states?)
        :state_with_no_radius
      else
        :single_point
      end
    end
  end

  def origin_priority
    LANE_CLASS_PRIORITY[origin_class] || 'Z'
  end

  def desitination_priority
    LANE_CLASS_PRIORITY[destination_class] || 'Z'
  end

  def radius_for_sorting
    (origin_region_radius.to_i + destination_region_radius.to_i).to_s.rjust(5, '0')
  end

  def get_origin_city
    origin_coordinate.try(:city) if !origin_region? || any_location_in_origin_city?
  end

  def get_origin_state
    return origin.state if origin_is_a_region? && origin.state.present?
    origin_coordinate.try(:state) if !origin_region? || any_location_in_origin_city? || any_location_in_origin_state?
  end

  def get_destination_city
    destination_coordinate.try(:city) if !destination_region? || any_location_in_destination_city?
  end

  def get_destination_state
    return destination.state if destination_is_a_region? && destination.state.present?
    destination_coordinate.try(:state) if !destination_region? || any_location_in_destination_city? || any_location_in_destination_state?
  end

  def set_denormalized_city_state_offline
    unless skip_denormalized_update
      if SidekiqWorker.is_worker_active?(SetDenormalizedCityStateWorker)
        Rails.logger.info("Lane---set_denormalized_city_state_offline---SetDenormalizedCityStateWorker---")
        SetDenormalizedCityStateWorker.perform_async(self.id)
      else
        Rails.logger.info("Lane---set_denormalized_city_state_offline---DelayedJob---")
        self.send_later(:set_denormalized_city_state!)
      end
    end    
  end

  def fill_name_and_origin_coordinate
    origin_obj = get_coordinatable(origin_coordinatable_str)
    return if origin_obj.blank?
    origin_obj.set_coordinate if origin_obj.coordinate.blank?
    self.origin_coordinate_id      = origin_obj.coordinate.try(:id)
    self.origin_city = nil # Setting nil due to refresh issue - However set_denormalize_city_state! will reassign while save - Subash

  end

  def round_trip_origin_destination_modification
    return unless is_round_trip?
    return if origin_coordinate_id_changed? && destination_coordinate_id_changed? || self.new_record?

    if origin_coordinate_id_changed?
      self.destination_coordinate_id = self.origin_coordinate_id if self.origin_coordinate_id_was == self.destination_coordinate_id && origin_coordinate_is_facility? && destination_coordinate_is_facility?
      self.destination_city = nil
      self.destination_state = nil

    elsif destination_coordinate_id_changed?
      self.origin_coordinate_id = self.destination_coordinate_id if self.destination_coordinate_id_was == self.origin_coordinate_id && origin_coordinate_is_facility? && destination_coordinate_is_facility?
      self.origin_city = nil
      self.origin_state = nil
    end
  end

  def fill_name_and_destination_coordinate
    destination_obj = get_coordinatable(destination_coordinatable_str)
    return if destination_obj.blank?
    destination_obj.set_coordinate if destination_obj.coordinate.blank?
    self.destination_coordinate_id = destination_obj.coordinate.try(:id)
    self.destination_city = nil # Setting nil due to refresh issue - However set_denormalize_city_state! will reassign while save - Subash 

  end

  def set_name_if_blank
    _origin_name = get_coordinatable(origin_coordinatable_str).try(:name)
    _dest_name   = get_coordinatable(destination_coordinatable_str).try(:name)

    if name.blank? && _origin_name.present? && _dest_name.present?
      self.name = _origin_name + " to " + _dest_name
    end
  end

  def set_city_and_state_details(_obj, obj_type)
    case obj_type
    when 'org'
      if any_location_in_origin_city
        self.origin_city = _obj.name
      elsif any_location_in_origin_state
        self.origin_city = _obj.try(&:name)
        self.origin_state = _obj.try(&:state)
      end
    when 'dest'
      if any_location_in_destination_city
        self.destination_city = _obj.name
      elsif any_location_in_destination_state
        self.destination_city = _obj.try(&:name)
        self.destination_state = _obj.try(&:state)
      end
    end
  end

  def get_coordinatable(coordinatable_str)
    obj = nil
    if coordinatable_str.present?
      model_type, model_id = coordinatable_str.split('|')
      if model_type == 'Hub'
        hub = Hub.find_by_id(model_id)
        obj = hub.present? && hub.city_obj.presence || hub.presence
      elsif model_type == 'Facility' || model_type == 'Circle'
        obj = Facility.find_by_id(model_id) # security bug: ideally should search inside service_provider facilities..
      elsif model_type == 'City' || model_type == 'State'
        obj = City.find_by_id(model_id)
      elsif model_type == 'Region'
        obj = Region.find_by_id(model_id)
      end
    end
    obj
  end

  def either_origin_or_destination_should_be_service_provider_branch
    origin_service_provider_id      = origin.company_id      if origin.respond_to?(:company_id)
    destination_service_provider_id = destination.company_id if destination.respond_to?(:company_id)

    if customer_lane?
      vendor_and_customer_ids = customer_contract.vendor_and_customer_ids
      vendor_and_customer_ids += customer_contract.customer.customers.map(&:id) if customer_contract.customer_id.present?
      if vendor_and_customer_ids.exclude?(origin_service_provider_id)
        if vendor_and_customer_ids.exclude?(destination_service_provider_id)
          errors.add(:base, "Either origin or destination should be one of your or customer's facility/branch")
        end
      end

#    elsif generic_lane?
#      vendor_and_primary_customer_ids = [service_provider_id] + service_provider.vendor_ids + service_provider.primary_customers.map { |c| c.id }
# Can be changed back once we start marking them as primary
#      vendor_and_primary_customer_ids = [service_provider_id] + service_provider.vendor_ids + service_provider.customers.map { |c| c.id }
#      if !vendor_and_primary_customer_ids.include?(origin_service_provider_id)
#        if !vendor_and_primary_customer_ids.include?(destination_service_provider_id)
#          errors.add(:base, "Either origin or destination should be one of your or your vendors/customers branch")
#        end
#      end
    end
  end

  def either_service_provider_or_creator_company_should_be_present
    if customer_contract_id.present?
      if creator_company_id.blank?
        errors.add(:base, "Creator company must be present")
      end
    else
      if service_provider_id.blank?
        errors.add(:base, "Service Provider can't be blank")
      end
    end
  end

  def validate_if_outsourced_lane
    if is_outsourced_delivery_lane.present? && is_delivery_lane.blank?
      errors.add(:base, "Only delivery lanes can be marked as outsourced lanes")
    end
  end

  def validate_trip_level_billing
    if trip_level_billing.present?
      errors.add(:base, "Only delivery lanes can be marked as bill at trip level")
    end
  end

  def validate_vehicle_request_only
    unless trip_level_billing.present?
      errors.add(:base, "Vehicle Request lanes must have bill at trip level") 
    end
  end

  def set_feeder_as_line_haul
    self.is_line_haul_lane = true if is_feeder_lane?
  end

  def origin_coordinate_should_be_facility_for_line_haul_lane
    if is_line_haul_lane && origin_coordinate.try(:coordinatable_type) != "Facility"
      errors.add(:origin_coordinate, "must be of facility type for line haul lane")
    end
  end

  def destination_coordinate_should_be_facility_for_line_haul_lane
    if is_line_haul_lane && destination_coordinate.try(:coordinatable_type) != "Facility"
      errors.add(:destination_coordinate, "must be of facility type for line haul lane")
    end
  end

  def lane_stops_should_not_be_same_as_origin
    if !origin_region? && static_route.present? && static_route.stop_sequences.any? { |s| s.facility.try(:coordinate) == origin_coordinate }
      errors.add(:stop_sequences, "cannot be same as origin")
    end
  end

  def lane_stops_should_not_be_same_as_destination
    if !destination_region? && static_route.present? && static_route.stop_sequences.any? { |s| s.facility.try(:coordinate) == destination_coordinate }
      errors.add(:stop_sequences, "cannot be same as destination")
    end
  end

  def consider_any_enroute_location_only_for_service_lane
    if enroute_location_type == "any_enroute_location"  && !is_service_lane
      errors.add(:enroute_location_type, "can be selected only for service lane")
    end
  end

  def if_operation_lane_operational_type_must_be_selected
    if is_operation_lane && !(is_pickup_lane || is_delivery_lane || is_line_haul_lane || is_feeder_lane)
      errors.add(:is_operation_lane, "requires operational type")
    end
  end

  def validate_trip_level_billing
    if trip_level_billing.present?
      errors.add(:base, "Only delivery lanes can be marked as bill at trip level")
    end
  end

  def validate_round_trip
    if is_round_trip? && origin_coordinate_is_facility? && destination_coordinate_is_facility? && origin_coordinate_id != destination_coordinate_id
      errors.add(:base, "Origin and destination should be same for round trips")
    end
  end

  def service_provider_or_creator_company
    service_provider || creator_company
  end

  def service_provider_or_creator_company_id
    service_provider_id || creator_company_id
  end

  def set_enroute_location_type
    if enroute_location_type.blank?
      if should_consider_enroute_locations
        self.enroute_location_type = ANY_ENROUTE_LOCATION
      else
        self.enroute_location_type = NO_ENROUTE_LOCATION
      end
    end
  end

  def locations_within_limit?(location1, location2, limit)
    return false unless location1.present? && location2.present?
    geoarc = ShipX::GeoArc.new(location1, location2)
    geoarc.present? && geoarc.length.present? && geoarc.length.round <= limit
  end

  def origin_city_bc
    return @origin_city_bc if @origin_city_bc.present?
    @origin_city_bc = read_attribute(:origin_city).presence || origin_coordinate.try(:city)
  end

  def origin_state_bc
    return @origin_state_bc if @origin_state_bc.present?
    @origin_state_bc = read_attribute(:origin_state).presence || origin_coordinate.try(:state)
  end

  def destination_city_bc
    return @destination_city_bc if @destination_city_bc.present?
    @destination_city_bc = read_attribute(:destination_city).presence || destination_coordinate.try(:city)
  end

  def destination_state_bc
    return @destination_state_bc if @destination_state_bc.present?
    @destination_state_bc = read_attribute(:destination_state).presence || destination_coordinate.try(:state)
  end
  
  def city_state_list(geo_location, addnl_data=nil)
    #city_state_list => [["city", "state"],..]
    @city_state_list = addnl_data.present? ? [[addnl_data[:city], addnl_data[:state]]] : geo_location.try(:city_state_list)
    @city_state_list.presence || []
  end

  def match_origin_extended_region?(geo_location, addnl_data=nil)
    flag = false
    if any_location_in_origin_city && origin_city_bc.present? && origin_state_bc.present?
      flag = city_state_list(geo_location, addnl_data).detect { |a| a[0].try(:downcase) == origin_city_bc.downcase && a[1].try(:downcase) == origin_state_bc.downcase }.present? 
    elsif any_location_in_origin_state && origin_state_bc.present?
      flag = city_state_list(geo_location, addnl_data).map(&:last).compact.map(&:downcase).include?(origin_state_bc.downcase) 
    elsif origin_is_a_region?
      flag = match_region?(origin_region, addnl_data)
    elsif origin_include_pins.present?
      flag = origin_include_pins.map(&:pin).include?(addnl_data[:pin]) if addnl_data[:pin].present?
    end
    flag
  end

  def match_destination_extended_region?(geo_location, addnl_data=nil)
    flag = false
    if any_location_in_destination_city && destination_city_bc.present? && destination_state_bc.present?
      flag = city_state_list(geo_location, addnl_data).detect { |a| a[0].try(:downcase) == destination_city_bc.downcase && a[1].try(:downcase) == destination_state_bc.downcase }.present?
    elsif any_location_in_destination_state && destination_state_bc.present?
      flag = city_state_list(geo_location, addnl_data).map(&:last).compact.map(&:downcase).include?(destination_state_bc.downcase) 
    elsif destination_is_a_region?
      flag = match_region?(destination_region, addnl_data)
    elsif destination_include_pins.present?
      flag = destination_include_pins.map(&:pin).include?(addnl_data[:pin]) if addnl_data[:pin].present?
    end
    flag
  end

  def origin_region
    origin_is_a_region? ? origin_coordinate.try(:region) : nil
  end

  def destination_region
    destination_is_a_region? ? destination_coordinate.try(:region) : nil
  end

  def match_region?(region, addnl_data=nil)
    return false unless region.present? && addnl_data.present?
    region.matches?(city: addnl_data[:city], state: addnl_data[:state], pin: addnl_data[:pin])
  end

  def keep_lane_addnl_attr?(value_hash, delete_all_origin, delete_all_destination)
    temp = LaneAddnlAttr.new(value_hash)
    !(delete_all_origin && temp.for_origin?) && !(delete_all_destination && temp.for_destination?) && temp.valid?
  end

  def origin_include_pins
    origin_addnl_attrs.select{|x| x.include? && x.pin.present?}
  end

  def destination_include_pins
    destination_addnl_attrs.select{|x| x.include? && x.pin.present?}
  end

end

# == Schema Information
#
# Table name: coordinate_pairs
#
#  id                                         :integer          not null, primary key
#  name                                       :string(255)
#  service_provider_id                        :integer
#  origin_coordinate_id                       :integer
#  destination_coordinate_id                  :integer
#  created_at                                 :datetime
#  updated_at                                 :datetime
#  type                                       :string(20)
#  map_distance                               :decimal(12, 3)
#  origin_region_radius                       :integer
#  destination_region_radius                  :integer
#  should_consider_enroute_locations_old_flag :boolean          default(TRUE)
#  customer_contract_id                       :integer
#  creator_company_id                         :integer
#  enroute_location_type                      :string(30)
#  is_service_lane                            :boolean          default(TRUE)
#  is_operation_lane                          :boolean          default(TRUE)
#  any_location_in_origin_city                :boolean          default(FALSE)
#  any_location_in_origin_state               :boolean          default(FALSE)
#  any_location_in_destination_city           :boolean          default(FALSE)
#  any_location_in_destination_state          :boolean          default(FALSE)
#  is_contract_lane                           :boolean
#  is_pickup_lane                             :boolean
#  is_delivery_lane                           :boolean
#  is_line_haul_lane                          :boolean
#  is_outsourced_delivery_lane                :boolean          default(FALSE)
#  is_planner_lane                            :boolean          default(FALSE)
#  trip_level_billing                         :boolean          default(FALSE)
#  consider_permit_hold                       :string(1)
#  shipper_id                                 :integer
#  trip_settlement_required                   :boolean          default(FALSE)
#  origin_city                                :string(50)
#  origin_state                               :string(50)
#  destination_city                           :string(50)
#  destination_state                          :string(50)
#  lane_priority                              :string(32)
#  consider_draft_lr                          :string(255)      default("N")
#  is_round_trip                              :boolean
#  operate_from_pickup_location               :boolean          default(TRUE)
#  default_trip_service_id                    :integer
#  vehicle_request_only                       :boolean          default(FALSE)
#  consider_aggregate_stop_distance           :boolean          default(FALSE)
#  delivery_by_package_scan                   :boolean          default(FALSE)
#  is_generic_lane                            :boolean          default(FALSE)
#  recompute_transit_time_for_pick_branch     :boolean
#  recompute_transit_time_for_delivery_branch :boolean
#  is_feeder_lane                             :boolean
#  company_group_id                           :integer
#  is_seal_not_required                       :boolean          default(FALSE)
#  route_planning_status                      :string(255)
#  appointment_slot_id                        :integer
#  transit_points_extended                    :boolean
#  transit_time_extended                      :boolean
#
# Indexes
#
#  index_coordinate_pairs_on_customer_contract_id  (customer_contract_id)
#  index_coordinate_pairs_on_service_provider_id   (service_provider_id)
#
