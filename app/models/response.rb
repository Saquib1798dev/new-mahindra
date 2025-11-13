class Response < ActiveRecord::Base
  include AASM
  include AdditionalCharges
  include ChargeCalculation
  include PermissionedEntity
  include Xmlable

  # stampable
  #audited 
  CANCELED                  = 'canceled'
  REJECTED                  = 'rejected'
  REFINED                   = 'refined'
  CONSOLIDATED              = 'consolidated'
  INITIALIZED               = 'initialized'
  UNDER_REVIEW              = 'under_review'
  RESPONDED                 = 'responded'
  DECLINED                  = 'declined'
  CLOSED                    = 'closed'
  
  ACTIVE_STATUSES           = ['initialized', 'responded']
  DASHBOARD_STATUSES        = ACTIVE_STATUSES.map { |s| "'#{s}'" }.join(',')
  DASHBOARD_RESPONSES_TYPES = ["'QuoteServiceProviderResponse'", "'ProcurementResponse'"].join(',')

  belongs_to          :request
  belongs_to          :quote, :class_name => 'Request'
  belongs_to          :service_provider
  belongs_to          :mediator,              :class_name  => 'Company'
  belongs_to          :serving_facility,      :class_name  => 'Facility'
  belongs_to          :delivery_facility,     :class_name  => 'Facility'
  belongs_to          :creator_facility,      :class_name  => 'Facility'
  belongs_to          :rating_rule
  belongs_to          :contract
  belongs_to          :provided_service_option
  belongs_to          :refined_response,      :class_name => 'Response',  :foreign_key => 'refined_response_id'
  has_many            :child_responses,       :class_name => 'Response',  :foreign_key => 'refined_response_id'
  has_many            :charge_line_items,     :as         => :chargeable, :dependent => :destroy
  has_many            :events,                :as         => :eventable,  :dependent => :destroy
  has_many            :attachments,           :as         => :attachable, :dependent => :destroy, :class_name => '::Attachment'
  has_many            :message_details,  -> { includes([{:received_messages => :recipient}, {:sent_message => :sender}]) },     :as         => :messageable,:dependent => :destroy
  has_many            :market_vehicle_auths

  before_create       :set_provided_service_option
  before_create       :set_serving_and_delivery_facility_if_empty
  before_create       :initialize_service_provider_and_requester_permissions
  before_create       :initialize_mediator_permissions_if_required
  accepts_nested_attributes_for :charge_line_items, :allow_destroy => true

  validates_presence_of     :service_provider_id,       :unless => :initialized?
  validates_numericality_of :total, :greater_than_or_equal_to => 0, :unless => :initialized?, :allow_blank => true

  # relation with request is child class responsibility
  aasm :column => :status do
    state          :initialized, :initial => true
    state          :rejected
    state          :refined
    #state         :partially_responded
    #state         :expected
    #state         :expired
    state          :under_review
    state          :responded
    state          :declined
    state          :canceled
    state          :closed
    state          :consolidated
    
    event          :complete do
      transitions       :from => [:initialized],                        :to => :responded
    end
    event          :cancel   do
      transitions       :from => [:initialized, :under_review, :responded, :declined, :canceled], :to => :canceled
    end
    event          :close    do
      transitions       :from => [:initialized, :under_review, :responded, :declined, :closed],   :to => :closed
    end
    event          :reject   do
      transitions       :from => [:initialized, :under_review, :declined, :responded],            :to => :rejected
    end
    event          :refine   do
      transitions       :from => [:refined, :responded],                :to => :refined
    end
    event          :consolidate   do
      transitions       :from => [:initialized, :under_review, :responded, :canceled], :to => :consolidated
    end
  end
  
  # attr_protected :created_at #Hack so that rest of the parameters will be mass assigned. TODO: unsafe

  def displayable?
    responded? || closed? || (self.request.is_a?(Quote) && self.request.load_tendering_procurement_request? && under_review? && !total.nil?)
  end

  def disabled?
    canceled? || rejected? 
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :shipper, :company_id => shipper_id}
      array << {:role => :service_provider, :company_id => service_provider_id}
    end
  end

  #only for migration
  def migrate_permissions
    if [2, 1131].include?(service_provider_id)
      request.add_participant(service_provider_id, ANY_FACILITY, READ, COMPANY_SERVICE_PROVIDER) if request.present?
      add_participant(service_provider_id, serving_facility_id, READ_WRITE, COMPANY_SERVICE_PROVIDER, FACILITY_ORIGIN) 
      add_participant(service_provider_id, delivery_facility_id, READ, COMPANY_SERVICE_PROVIDER, FACILITY_DESTINATION) if delivery_facility.present?
      request.permissions.map { |p| p.save! }
    end
    add_participant(request.requester_id, ANY_FACILITY, READ_WRITE, COMPANY_REQUESTER) if request.present?
    self.permissions.map { |p| p.save! }
  end

  # We have to give read permission to service_provider in request as well, it requires a request.save, therefore that is done by request model.
  def initialize_service_provider_and_requester_permissions
    self.is_response_for_self_request = true if request.requester_id == service_provider_id
    add_participant(request.requester_id, ANY_FACILITY, READ_WRITE, COMPANY_REQUESTER)
    if request.origin_facility.present? && request.origin_facility.company.can_manage_procurements
      add_participant(request.origin_facility.company_id, request.origin_facility_id, READ_WRITE, COMPANY_CONSIGNOR, FACILITY_ORIGIN)
    end
    if request.destination_facility.present? && request.destination_facility.company.can_manage_procurements
      add_participant(request.destination_facility.company_id, request.destination_facility_id, READ_WRITE, COMPANY_CONSIGNEE, FACILITY_DESTINATION)
    end
    add_participant(service_provider_id, serving_facility_id, READ_WRITE, COMPANY_SERVICE_PROVIDER, FACILITY_ORIGIN) 
    add_participant(service_provider_id, delivery_facility_id, READ, COMPANY_SERVICE_PROVIDER, FACILITY_DESTINATION) if delivery_facility.present?
  end

  def initialize_mediator_permissions_if_required
    if mediator.present?
      mediator_serving_facility_id, mediator_delivery_facility_id = request.serving_facilities_for(mediator, nil)

      if mediator_serving_facility_id.present?
        add_participant(mediator_id, mediator_serving_facility_id, READ_WRITE, COMPANY_MEDIATOR, FACILITY_ORIGIN)
      end
      if mediator_delivery_facility_id.present?
        add_participant(mediator_id, mediator_delivery_facility_id,READ_WRITE, COMPANY_MEDIATOR, FACILITY_DESTINATION)
      end
      if mediator_serving_facility_id.blank? && mediator_delivery_facility_id.blank?
        add_participant(mediator_id, ANY_FACILITY, READ_WRITE, COMPANY_MEDIATOR)
      end
    end
  end

=begin
  def initialize_mediator_permissions(mediator_company, mediator_serving_facility, mediator_delivery_facility)
    if mediator_company.present?
      self.mediator_id = mediator_company.id
      add_participant(mediator_company.id, mediator_serving_facility.id, READ_WRITE, COMPANY_MEDIATOR, FACILITY_ORIGIN) 
      add_participant(mediator_company.id, mediator_delivery_facility.id,READ_WRITE, COMPANY_MEDIATOR, FACILITY_DESTINATION)  if mediator_delivery_facility.present?
    end
  end
=end

  def service_provider_on_hold?
    service_provider.try(:holds).present?
  end

  def refine_from(old_response)
    Response.shipx_transaction do
      self.complete
      if old_response.present?
        old_response.permissions.each do |p| 
          add_participant(p.company_id,p.facility_id,p.permission_bits, p.company_role_bits,p.facility_role_bits) 
        end
        save!
        old_response.refine!
        old_child_response_ids = old_response.child_response_ids
        old_child_response_ids.push(old_response.id)
        Response.where(:id => old_child_response_ids).update_all(refined_response_id: self.id)
      else
        save!
      end
    end
  end

  def total_charge
    total
  end

  def detention_unit_charge
    charge_line_items.detect { |c| c.description == RatingRule::DETENTION_CHARGE }.try(:unit_charge)
  end

  @_charge_line_items_hash = nil
  def charge_for(charge_type)
    unless @_charge_line_items_hash 
      @_charge_line_items_hash = {} 
      charge_line_items.each do |cl| 
        @_charge_line_items_hash[cl.description] = cl 
      end
    end
    line_item = @_charge_line_items_hash[charge_type] if charge_type.present?
    line_item.total_charge if line_item.present?
  end

  def customer_ids
    request.customer_ids
  end

  def requester_id
    request.requester_id
  end

  def requester
    request.requester
  end

  alias shipper_id requester_id
  alias shipper requester

  def sortable_status
    initialized? ? 0 : 1
  end

  def readable_status
    rstatus = (status == "responded") ? (is_booked? ? "accepted" : status ) : status
    rstatus.humanize
  end

  def charge
    total.present? ? total : 0.00
  end

# iQuote mehods -- begin

  def additional_charge_types
    return @additional_charge_types if @additional_charge_types.present?
    super_set = RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_RESPONSE)
    subscribed = shipx_customer.try(:subscribed_charge_types_for, provided_service_option.try(:provided_service))
    @additional_charge_types = subscribed.present? ? super_set & subscribed : super_set
  end

#TODO: Delete
  def self.response_addnl_charge_types(is_like_ftl)
    if is_like_ftl
      [ROAD_LR_CHARGE, MISCELLANEOUS_CHARGE, BROKERAGE_CHARGE, ADDITIONAL_STOP_CHARGE, LOADING_CHARGE, UNLOADING_CHARGE]
    else
      [ROAD_PICKUP_CHARGE, ROAD_DROP_CHARGE, MISCELLANEOUS_CHARGE, BROKERAGE_CHARGE]
    end
  end

  def addnl_charge_types(for_full_load=nil)
    for_full_load = request.is_full_load if for_full_load.nil?
    Response.response_addnl_charge_types(for_full_load || request.is_like_ftl?).map{|h| h[:description]}
  end

#  def addnl_contract_charge_types(for_full_load=nil)
#    specific_charges = []
#    for_full_load = request.is_full_load? if for_full_load.nil?
#
#    if for_full_load 
#      specific_charges << LOADING_CHARGE << UNLOADING_CHARGE 
#      specific_charges << ROAD_LR_CHARGE
#    elsif request.is_like_ftl?
#      specific_charges << ROAD_LR_CHARGE
#    else
#      specific_charges << ROAD_PICKUP_CHARGE << ROAD_DROP_CHARGE #<< FOHV_CHARGE
#    end
#      specific_charges << BROKERAGE_CHARGE
#    specific_charges
#  end
#
#
# End Delete

  def return_or_build_charge_line_items(for_full_load=nil, build_from_rating_rule=true)
    line_items = get_charge_line_items
    line_items.present? ? line_items : build_charge_line_items(for_full_load, build_from_rating_rule)
  end

  def return_or_build_charge_line_items_without_contract(for_full_load=nil)
    return_or_build_charge_line_items(for_full_load, build_from_rating_rule=false)
  end

  def compute_rate_offline(for_booked=false)
    return if Rails.application.config.disable_response_rating
    if for_booked || request.is_booked != true

      #test case 1
      #self.send_later_at(1.minutes.since, :compute_rate_and_save)

      #sidekiq
      if SidekiqWorker.is_worker_active?(ComputeRateAndSaveWorker)
        Rails.logger.info("response---ComputeRateAndSaveWorker---")
        ComputeRateAndSaveWorker.perform_in(30.seconds, self.class.name, self.id)
      else
        Rails.logger.info("response---compute_rate_and_save---")
        self.send_later_at(1.minutes.since, :compute_rate_and_save)
      end
    end
  end

  # Delayed job methods should be public
  def compute_rate_and_save
    return if Rails.application.config.disable_response_rating
    Response.transaction do
      return if self.disabled?
      blank_out_contract
      c, rules_and_contents_map = rate
      if c.present? && contract.present?
        line_items = get_charge_line_items.select { |line_item| line_item.description ==  RatingRule::FREIGHT_CHARGE || line_item.rating_rule_id.present? }
        if line_items.blank?
          line_item_array = build_charge_line_items(request.is_full_load, build_from_rating_rule=false, c, rules_and_contents_map)
          set_total_charge(line_item_array)
          set_ftl_flag
          self.complete if !responded? && self.total.present? && self.total > 0.0 && (status != Response::UNDER_REVIEW && !self.request.load_tendering_procurement_request?)
          save!
          self.reload
        else
          if rules_and_contents_map.present?
            new_charge_lines = replace_contract_charge_lines(rules_and_contents_map)
            set_total_charge(new_charge_lines)
            set_ftl_flag
            save!
          end
        end
      end
    end
  end

  def blank_out_contract(should_save=false)
    self.rating_rule  = nil
    self.contract_id  = nil
    self.total        = nil
    save! if should_save
  end

  def build_charge_line_items(for_full_load=nil, build_from_rating_rule=false, charge=nil, rules_and_contents_map=nil)
    charge, rules_and_contents_map = self.rate if build_from_rating_rule == true
    array = add_new_charge_line_items(charge, rules_and_contents_map, for_full_load)
    detention_charge = array.detect{|cl| cl.description == "detention_charge"} # For service response number of days defaulted to 1 by senthil
    detention_charge.units = 1 if detention_charge.present?
    self.number_of_trucks_suggested = for_full_load ? (request.number_of_trucks_required || 1) : nil
    array
  end

  def set_total_charge(line_items_array=nil)
    line_items = line_items_array.present? ? line_items_array : get_charge_line_items
    self.total = total_charges_for(line_items)
  end

  def total_charges_for(line_items)
    line_items.inject(0) { |sum, c| sum = sum + c.total_charge.to_f }.to_f
  end

  def find_line_item(description)
    self.charge_line_items.find_by_description(description)
  end

  def base_line_item
    @base_line_item ||= find_line_item(RatingRule::FREIGHT_CHARGE)
  end

  def service_tax_line_item
    find_line_item(RatingRule::SERVICE_TAX)
  end

  def tax_service
     service
  end

  def pickup_line_item
    find_line_item(PICKUP_CHARGE[:description])
  end

  def drop_line_item
    nil
  end

  def lr_charge_line_item
    find_line_item(ROAD_LR_CHARGE[:description])
  end

  def fohv_charge_line_item
    find_line_item(FOHV_CHARGE[:description])
  end

  def hamali_charge_line_item
    nil
  end

  def road_pickup_charge_line_item
    find_line_item(ROAD_PICKUP_CHARGE[:description])
  end

  def road_drop_charge_line_item
    find_line_item(ROAD_DROP_CHARGE[:description])
  end

  def pickup_charge
    find_charge(PICKUP_CHARGE[:description])
  end

  def drop_charge
    0.0
  end

  def insurance_charge
    find_charge(INSURANCE_CHARGE[:description])
  end

  # basic_charge means total charges excluding add-ons
  def basic_charge
    total.to_f - pickup_charge - drop_charge - insurance_charge
  end

  def iquote
    base_charge
  end

  def base_charge(return_nil_if_zero = true)
    if @base_charge.blank?
      line_item = base_line_item
      charge = line_item.present? && line_item.total_charge.present? ? line_item.total_charge : 0
      @base_charge = (charge == 0 && return_nil_if_zero) ? nil : charge
    end
    @base_charge
  end

  def freight_charge
    base_charge
  end

  def base_charge_per_kg
    if @base_charge_per_kg.blank?
      line_item = base_line_item
      @base_charge_per_kg = line_item.present? && line_item.unit_charge.present? ? line_item.unit_charge : 0
    end
    @base_charge_per_kg
  end

  def base_unit_charge
    if @base_unit_charge.blank?
      line_item = base_line_item
      if is_partial_load?
        @base_unit_charge = line_item.present? ? line_item.unit_charge : nil
      else
        @base_unit_charge = line_item.present? ? line_item.total_charge : nil
      end
    end
    @base_unit_charge
  end

  def base_currency
    line_item = base_line_item
    line_item.currency
  end

  def find_charge(description)
    line_item = find_line_item(description)
    if line_item
      line_item.total_charge.to_f
    else
      0 # or nil ?
    end
  end
# iQuote mehods -- end

  def set_ftl_flag
    self.is_full_load_response = request.is_full_load if self.total.present? && self.total > 0
  end

  def arc
    @arc ||= request.arc
  end

  ## TODO remove these two methods post migration
  def provided_service_option_id
    @provided_service_option_id = read_attribute(:provided_service_option_id)
    if @provided_service_option_id.blank?
      service = request.service
      @provided_service_option_id = self.service_provider.default_provided_service_option_for(service, request.service_option).try(:id) if service.present?
    end
    @provided_service_option_id
  end

  def provided_service_option
    if @provided_service_option.blank? && provided_service_option_id.present?
      @provided_service_option = ProvidedServiceOption.find(provided_service_option_id)
    end
    @provided_service_option
  end

### end of todo

  def find_contact_users
    if serving_facility_id
      serving_facility.primary_facility_user ? [serving_facility.primary_facility_user] : [serving_facility.users.first]
    end
  end

  def is_full_load?
    is_full_load_response
  end

  def is_partial_load?
    !is_full_load?
  end

  def transaction_date
    request.try(:transaction_date).presence || Time.current
  end

  def service_provider_contact_emails
    if @contact_emails.blank?
      contact_emails = service_provider.contact_emails(include_primary_user=false)
      if serving_facility.present?
        email = serving_facility.primary_user.email
        contact_emails.push(email) if email.present?
      end
      @contact_emails = contact_emails.join(", ")
    end
    @contact_emails
  end

  def old_responses
    #request.responses.find(:all, :conditions => ["status = 'refined' AND service_provider_id = ?", service_provider_id])
    child_responses
  end

  def self.search_responses(quotes, sp)
    request_ids = quotes.map { |q| q.id }
    where(:request_id => request_ids, :service_provider_id => sp.id).all
  end

  def computed_serviced_truck_category_id 
    if type_of_truck.present?
      truck_category_id = TruckCategory.find_by_name(type_of_truck).try(:id)
      computed_serviced_truck_category_id = ServicedTruckCategory.where(:service_provider_id => service_provider_id, 
                                                                        :truck_category_id => truck_category_id).first.try(:id)
    end
  end

  def participant_serving_facility_at_origin_id(company_id) 
    facility_with_role(company_id,FACILITY_ORIGIN)
  end

  def participant_serving_facility_at_destination_id(company_id) 
    facility_with_role(company_id,FACILITY_DESTINATION)
  end

  def can_be_refined?
    responded? && !is_booked
  end

  def build_for_refinement
    new_response = Response.new
    attrs = self.attributes
    attrs_keys = [:request_id, :service_provider_id, :total, :pickup_at, :delivery_at,
                  :terms_and_conditions, :route_description, :option_number, :is_booked,
                  :transit_time, :number_of_stops, :routing_information, :serving_facility_id,
                  :shipx_commission, :additional_notes, :is_service_tax_included, :type_of_truck,
                  :free_detention_time, :detention_charge, :is_transhipment_with_other_consignment,
                  :is_exclusive_of_hamali_charges, :fohv_percentage, :expires_at, 
                  :is_full_load_response, :number_of_trucks_suggested, :unit_for_rate_calculation,
                  :delivery_facility_id, :mediator_id, :type, :advance_hire_percentage].map(&:to_s)

    attrs.each do |k, v|
      if attrs_keys.include?(k)
        new_response.send("#{k}=", self.send("#{k}"))
      end
    end
    i=1
    array=[]
    self.get_charge_line_items.each do |c|
      array << new_response.charge_line_items.build(:description => c.description,
                                           :applicable_tax_rate => c.applicable_tax_rate,
                                           :units => c.units,
                                           :total_charge => c.total_charge,
                                           :unit_charge => c.unit_charge,
                                           :unit_measure => c.unit_measure,
                                           :estimated_units => c.estimated_units,
                                           :sequence_number => (c.sequence_number || i),
                                           :is_minimum_charge => c.is_minimum_charge,
                                           :rating_rule_id => nil)
      i = i + 1
    end
    [new_response, array]
  end

  def all_matching_vehicle_availabilities
    unless request.proposal_request?
      vehicle_availabilities = service_provider.current_vehicle_availabilities.select { |v| v.coordinate.present? }
      ready_for_pickup_date  = request.ready_for_pickup_at_or_created_at
      vehicle_availabilities.select { |v| request.matches_vehicle_availability?(v) }
    else
      []
    end
  end

  def requestable_shipper_id
    requestable = request.try(:requestable) if request.respond_to?(:requestable)
    return nil if requestable.blank? || !requestable.respond_to?(:shipper_id)
    requestable.shipper_id
  end

  def requestable_shipper_group_id
    requestable = request.try(:requestable) if request.respond_to?(:requestable)
    return nil if requestable.blank? || !requestable.respond_to?(:shipper_id)
    if requestable.is_a?(Manifest) && requestable.shipper_ids.present?
      group_id = requestable.try(:lane).try(:company_group_id)
      group_id ||= Company.find_by_id(requestable.shipper_id).try(:company_group_id) if requestable.respond_to?(:shipper_id)
    else
      Company.find_by_id(requestable.shipper_id).try(:company_group_id)
    end
  end

  def reason_for_reject_desc
    CategoryCode.find_by_category_and_id(RESPONSE_REJECT_REASON_CODE, reason_for_reject).try(:name)
  end

  def overpriced_procurement?(current_company = nil)
    if self.request.procurement_request? 
      if self.request.requestable.is_a?(Quote)
        @quote = self.request
        unless @quote&.requestable.try(:booked_response).present?
         current_quote_responses = @quote.requestable.responses.where(service_provider_id: current_company&.id).where("responses.status not in (?)", [Response::CANCELED, Response::REFINED]).collect { |response| response if response.request_id == @quote.requestable&.id }.reject{ |response| response.nil?}
         orig_response  = current_quote_responses.detect(&:responded?) ? current_quote_responses.detect(&:responded?) : current_quote_responses.detect { |r| !r.is_booked }
        else
         orig_response  = @quote.requestable.try(:booked_response)
        end
      end
      orig_response_total = orig_response ? orig_response.total.to_f : 0.0
      return true if orig_response_total > 0 && self.total.to_f > orig_response_total
    end
    false
  end

  def service_provider_rating
    service_provider.try(:rating).try(:star)
  end

  def index_view_sorter
    [-1 * all_matching_vehicle_availabilities.size, -1 * service_provider_rating.to_i ]
  end

  def auto_generate_lr_number?
    service_provider.auto_generate_lr_number?([request.origin_facility, serving_facility], provided_service_option.try(:provided_service_id), [request.requester])
  end

  def all_message_details_for(current_company)
    request.try(:all_message_details_for, current_company)
  end

  def all_charge_messages_for(current_company)
    all_message_details_for(current_company).select do |m|
      m.message_type == MessageDetail::INVOICE_ACTION_REQUIRED
    end
  end

  def charges_manually_updated?
    charge_line_items.detect(&:manually_updated?).present?
  end

  def record_rejected_event!
    self.events.create(description: "Response rejected by requester",
                       event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::REJECTED).try(:id),
                       occurred_at: Time.current)
  end

  def print_template(current_company=nil)
    'response_print'
  end

  def print_xml

    _proc = Proc.new do |op, rec|
      op[:builder].tag!('service_provider_name', service_provider.try(:name))
      op[:builder].tag!('request-number', quote.try(:number))
      op[:builder].tag!('origin', serving_facility.try(:name))
      op[:builder].tag!('destination', delivery_facility.try(:name))
      op[:builder].tag!('contract-name', delivery_facility.try(:name))

      op[:builder].tag!('service_provider_address', service_provider.try(:address_text))
      op[:builder].tag!('shipper_name', shipper.try(:name))
      op[:builder].tag!('ready_for_pickup_at', quote.try(:ready_for_pickup_at).strftime('%d/%m/%Y %H:%M' ))
      op[:builder].tag!('consignor_name', quote.try(:display_consignor_name))
      op[:builder].tag!('consignor_company_name', quote.try(:consignor_company_name))
      op[:builder].tag!('consignee_name', quote.try(:display_consignee_name))
      op[:builder].tag!('consignee_company_name', quote.try(:consignee_company_name))
      op[:builder].tag!('service_option', provided_service_option.try(:name))
      op[:builder].tag!('origin', quote.try(:origin))
      op[:builder].tag!('destination', quote.try(:destination))
      op[:builder].tag!('created_at', created_at.strftime('%d/%m/%Y'))
      op[:builder].tag!('service-provider-logo', service_provider.try(:logo).to_s)
      op[:builder].tag!('request-type',rec.request.try(:system_request_type))
      op[:builder].tag!('no-of-trucks',rec.request.try(:number_of_trucks_required))
    end

    _charge_line_proc = Proc.new do |op, rec|
      op[:builder].tag!('description_t', rec.description.titleize)
    end

    facility_methods = [:name, :code, :address]
    charge_line_methods = [:description, :units, :unit_measure, :unit_charge, :total_charge, :sequence_number]

    methods = [:summary, :status, :pickup_at, :delivery_at, :additional_notes, :type_of_truck, :number_of_trucks_suggested, :charges, :total]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], root: 'response', include: {

                    origin_facility: {only: {}, methods: facility_methods, dasherize: false},
                    charge_line_items: {only:{}, methods: charge_line_methods, procs:[_charge_line_proc], dasherize: false}
                    },
                    dasherize: false )
  end

  def charges
    Hash.new.tap do |charges_hash|
      get_charge_line_items.map do |cl|
        add_to_charges(charges_hash, cl.description, cl.total_charge, cl.is_tax_line?) if cl.total_charge.to_f > 0
      end
    end
  end

  def add_to_charges(charges_hash, description, amount, is_tax_line)
    charges_hash[description] ||= {:type => description, :display_name => ChargeHelperMethods.display_description(description), is_tax_line: is_tax_line.present?}
    charges_hash[description][:amount] = charges_hash[description][:amount].to_f + amount
    charges_hash[description][:rate] = charges_hash[description][:rate].to_f
  end

  def sms_xml(event=nil)
    quote.sms_xml
  end

  def shipx_message_xml(event=nil)
    quote.shipx_message_xml
  end

  def email_xml(base_url, user=nil)

    _proc = Proc.new do |op, rec|
      op[:builder].tag!('service_provider_name', service_provider.try(:name))
      op[:builder].tag!('service_provider_address', service_provider.try(:address_text))
      op[:builder].tag!('shipper_name', shipper.try(:name))
      op[:builder].tag!('ready_for_pickup_at', quote.try(:ready_for_pickup_at).strftime('%d/%m/%Y %H:%M' ))
      op[:builder].tag!('consignor_name', quote.try(:display_consignor_name))
      op[:builder].tag!('consignor_company_name', quote.try(:consignor_company_name))
      op[:builder].tag!('consignee_name', quote.try(:display_consignee_name))
      op[:builder].tag!('consignee_company_name', quote.try(:consignee_company_name))
      op[:builder].tag!('service_option', provided_service_option.try(:name))
      op[:builder].tag!('origin', quote.try(:origin))
      op[:builder].tag!('destination', quote.try(:destination))
      op[:builder].tag!('created_at', created_at.strftime('%d/%m/%Y'))
      op[:builder].tag!('service-provider-logo', base_url+service_provider.try(:logo).to_s)
      op[:builder].tag!('user-name', user.try(:name)) if user.present?
      op[:builder].tag!('user-mobile-number', user.try(:mobile_number)) if user.present?
      op[:builder].tag!('user-email', user.try(:email)) if user.present?
      op[:builder].tag!('request-type',rec.request.try(:system_request_type))
      op[:builder].tag!('pickup-request-type',rec.request.try(:pickup_request_type))
      op[:builder].tag!('no-of-trucks',rec.request.try(:number_of_trucks_required))
      op[:builder].tag!('additional-notes',rec.try(:additional_notes))
      op[:builder].tag!('currency-code',shipx_customer.try(:currency_code))
    end

    _charge_line_proc = Proc.new do |op, rec|
      op[:builder].tag!('description_t', rec.description.titleize)
    end

    facility_methods = [:name, :code, :address]
    charge_line_methods = [:description, :units, :unit_measure, :unit_charge, :total_charge, :sequence_number, :print_currency_code]
    methods = [:type_of_truck, :total]
    to_xml(skip_instruct:true, only: {}, methods: methods, procs: [_proc], root:'response', 
           include: {
                    
                    origin_facility: {only: {}, methods: facility_methods, dasherize: false}, 
                    charge_line_items: {only:{}, methods: charge_line_methods, procs:[_charge_line_proc], dasherize: false}
                    }, 
                    dasherize: false )

  end

  def shipx_customer
    return @shipx_customer if @shipx_customer.present?
    @shipx_customer = (mediator.try(:shipx_customer?) && mediator) ||
                        (service_provider.try(:shipx_customer?) && service_provider) ||
                        (shipper.try(:shipx_customer?) && shipper) ||
                        service_provider.try(:shipx_customer)
  end

  def origin_facility
    quote.try(:origin_facility)
  end

  def payment_mode
    request.try(:payment_mode)
  end

  def initailzed_or_responded?
    initialized? || responded?
  end

  def lane
    Lane.find_by_id(shipx_commission.to_i) if shipx_commission.to_i > 0
  end

  def get_and_assign_service_lane
    Response.transaction do
      _service_lane = get_service_lane
      if _service_lane.present?
        self.shipx_commission = _service_lane.try(:id)
        save!
      end
    end
  end

   def get_service_lane
    slane = service_lanes(:shipper).detect do |lane|
      lane.is_selectable?(request.arc, request.origin_data_for_lane_matching, request.destination_data_for_lane_matching)
    end
    slane = service_lanes(:blank).detect do |lane|
      lane.is_selectable?(request.arc, request.origin_data_for_lane_matching, request.destination_data_for_lane_matching)
    end unless slane.present?

    slane
  end

  def service_lanes(type=:all, purpose=:nil)
    return [] unless service_provider && provided_service_option
    return service_provider.service_lanes_for(provided_service_option.transit_provided_service_option_id, request, type, purpose).reject { |l| l.lane_priority.nil? }.sort_by(&:lane_priority)
  end

  protected

  def set_provided_service_option
    if read_attribute(:provided_service_option_id).blank?
      service = request.try(:service)
      self.provided_service_option_id = self.service_provider.default_provided_service_option_for(service, request.service_option).try(:id) if service.present?
    end
  end

  def set_serving_and_delivery_facility_if_empty

    if serving_facility_id.blank? || delivery_facility_id.blank?
      _serving_facility_id, _delivery_facility_id = request.serving_facilities_for(service_provider, nil)
      self.serving_facility_id = _serving_facility_id if serving_facility_id.blank?
      self.delivery_facility_id = _delivery_facility_id if delivery_facility_id.blank?
    end
  end

end

# == Schema Information
#
# Table name: responses
#
#  id                                     :integer          not null, primary key
#  request_id                             :integer
#  service_provider_id                    :integer
#  total                                  :decimal(12, 3)
#  pickup_at                              :datetime
#  delivery_at                            :datetime
#  status                                 :string(255)
#  creator_id                             :integer
#  updater_id                             :integer
#  created_at                             :datetime
#  updated_at                             :datetime
#  terms_and_conditions                   :text
#  route_description                      :text
#  option_number                          :integer
#  is_booked                              :boolean          default(FALSE)
#  transit_time                           :string(255)
#  number_of_stops                        :string(255)
#  routing_information                    :string(255)
#  serving_facility_id                    :integer
#  shipx_commission                       :integer
#  additional_notes                       :text
#  is_service_tax_included                :boolean          default(FALSE)
#  type_of_truck                          :string(255)
#  free_detention_time                    :string(255)
#  detention_charge                       :string(100)
#  is_transhipment_with_other_consignment :boolean          default(FALSE)
#  is_exclusive_of_hamali_charges         :boolean          default(TRUE)
#  fohv_percentage                        :decimal(12, 3)
#  expires_at                             :datetime
#  is_full_load_response                  :boolean
#  number_of_trucks_suggested             :integer
#  unit_for_rate_calculation              :string(10)
#  delivery_facility_id                   :integer
#  type                                   :string(30)
#  contract_id                            :integer
#  rating_rule_id                         :integer
#  mediator_id                            :integer
#  refined_response_id                    :integer
#  is_response_for_self_request           :boolean          default(FALSE)
#  provided_service_option_id             :integer
#  reason_for_reject                      :string(15)
#  reason_for_reject_additional_text      :string(255)
#  advance_hire_percentage                :decimal(12, 3)
#
# Indexes
#
#  index_quote_service_provider_responses_on_quote_id  (request_id)
#  index_responses_on_mediator_id                      (mediator_id)
#  index_responses_on_refined_response_id              (refined_response_id)
#  index_responses_on_status_and_mediator_id           (status,mediator_id)
#  index_responses_on_status_and_service_provider_id   (status,service_provider_id)
#
