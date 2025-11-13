class Quote < Request
  REJECT_DELAY_DAYS = 1
  SYSTEM_TYPE_VEHICLE = 'VEHICLE'
  include AdditionalRefConcern
  belongs_to :requestable, :polymorphic => true
  has_many   :quote_service_provider_responses, :foreign_key => 'request_id', :dependent => :destroy

  has_many   :lrs,      :foreign_key => 'request_id', :dependent => :destroy
  has_many   :challans, :foreign_key => 'request_id', :dependent => :destroy
  has_many   :transport_orders, :foreign_key => 'request_id', :dependent => :destroy
  has_many      :supplementary_service_orders,   :as => :provided_for, :dependent => :destroy
  belongs_to :consolidated_parent_request, :class_name => 'Quote', :foreign_key => 'parent_request_id'
  has_many   :child_requests,              :class_name => 'Quote', :foreign_key => 'parent_request_id'
  has_many   :procurement_requests,   :as => :requestable, :dependent => :destroy, :class_name => 'Quote'
  # has_many   :market_vehicle_authorizations, :dependent => :destroy

  #=============================================#

  attr_accessor :pickup_and_delivery_preference,
                :is_request,
                :is_pickup_request,
                :pickup_request_transporter_id,
                :is_consignor_primary_customer,
                :is_consignee_primary_customer,
                :is_lastmile_request,
                :skip_unit_validation,
                :check_auto_book

  #=============================================#
  serialize                   :documentation_ids
  before_create               :set_pickup_request_attributes,         :if => Proc.new { |q| (q.quote? || q.is_lastmile_request.present?) && (q.is_pickup_request.present? || q.is_service_provider_created_request.present?) }
  before_create               :create_consignor_consignee_attributes, :if => Proc.new { |q| q.quote? && q.is_service_provider_created_request.present? }
  before_create               :check_uniqueness_for_requestable, if: Proc.new { |q| q.requestable_type.present? }
  after_create                :set_documentation_attributes_offline,  :if => Proc.new { |q| q.quote? }
  after_create                :rate_response_for_pickup_request,      :if => Proc.new { |q| q.quote? && (q.is_pickup_request.present? || q.is_service_provider_created_request.present?) }
  after_commit             :invoke_quote_creation_extension_point, on: :create
  after_create                :auto_book_if_required,           :if => Proc.new { |q| q.quote? && q.check_auto_book }
  after_save                  :create_draft_consignment_if_booked
  after_create                :set_number_if_empty
  has_many                    :analytics_jobs, as: :entity, :dependent => :destroy
  after_save                  :trigger_analytics_job
  after_destroy               :create_delete_analytics_job
  before_validation           :generate_and_set_pr_number,      :if => Proc.new { |q| q.quote? && (q.is_pickup_request.present? || q.is_service_provider_created_request.present?) }
  before_validation           :assign_and_validate_request_type,      :if => Proc.new { |q| q.quote? && q.requestable.blank? && !q.is_canceled? }
  # Add validation that consignor_company owns origin_facility.
  #=============================================#

  validates_presence_of     :consignor_name, :if => Proc.new { |q| q.is_service_provider_created_request.present? }, :message => '^Consignor contact name must be present'
  #validates_presence_of     :attr_consignee_user_name, :if => Proc.new { |q| q.is_service_provider_created_request.present? }, :message => '^Consignee contact name must be present'
  validates_presence_of     :pickup_area, :on => :create
  validates_presence_of     :delivery_area, :on => :create, :unless => Proc.new { |q| q.quote? && q.is_service_provider_created_request.present? }
  validates_presence_of     :weight, :service_option_id
  validate                  :validate_state_pin_combo, :if => Proc.new {|s| s.changes.keys.map{|k| ['origin_input', 'pickup_area', 'delivery_area', 'destination_input'].include?(k)}}
  validate                  :additional_mobile_number_format
  validate                  :validate_uniqueness_of_pickup_request_number
  validate                  :extended_validation_on_pickup_request_create, on: :create
  validates_uniqueness_of   :invoice_number, :scope => [:requester_id], :if => Proc.new { |q| !q.is_canceled? },
                            :message => '^Request already created for this external reference number', :allow_blank => true
  validate                  :check_consignee_input, on: :create, :if => Proc.new { |q| (q.is_pickup_request.present? && q.is_pickup_request.to_s == 'true') || (q.is_service_provider_created_request.present? && q.is_service_provider_created_request.to_s == 'true') }
  validates_presence_of     :consignor_phone, :if => Proc.new { |q| q.respond_to?(:pickup_request_only?) && q.pickup_request_only?}, :message => '^Consignor Phone must be present'

  accepts_nested_attributes_for :lrs, :allow_destroy => true
  configure_additional_ref [:shipper_id, :service_provider_id], 'Quote', {manage_privileges: :manage_request_additional_ref}
  
  def responses;      quote_service_provider_responses; end

# NOTE Procurement requirements
#########################################
  def additional_mobile_number_format
    unless additional_mobile.blank?
      prefix = '+' if addnl_country_code.blank?
      errors.add(:base, "Please enter the valid phone number") unless TranstechHelper.valid_for_country?([prefix, additional_mobile].join, addnl_country_code)   
    end
  end

  def trigger_analytics_job
    return unless is_booked && status.in?(Quote::DASHBOARD_STATUS_ARRAY)
    return unless quote_service_provider_responses.where(is_booked: true, is_response_for_self_request: false, status: Response::ACTIVE_STATUSES).present?
    return unless Rails.application.config.analytics_enabled && needs_analytics_trigger?
    analytics_jobs.create!(shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::OPEN, true_entity_type: 'Quote')
    @analytics_job_triggered = true
  end

  def needs_analytics_trigger?
    return unless is_booked && status.in?(Quote::DASHBOARD_STATUS_ARRAY)
    Rails.application.config.analytics_enabled && !@analytics_job_triggered && shipx_customer.try(:analytics_enabled?) &&  [Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym).try(:[], :entities)].flatten.compact.include?("Quote")
  end

  def create_delete_analytics_job
    return unless Rails.application.config.analytics_enabled && shipx_customer.try(:analytics_enabled?) && [Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym).try(:[], :entities_for_delete)].flatten.compact.include?("Quote")
    AnalyticsJob.create(entity_id:self.id, entity_type: self.class.name, shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::DELETE_OPEN, true_entity_type: 'Quote')
  end

  def lr
    lrs.first
  end

  def challan
    challans.first
  end

  def weight_capacity
    truck_category.try(:max_weight).to_f
  end

  def weight_utilized
    weight_in_tonnes.to_f
  end

  def transport_order
    #TransportOrder.find(:first, :conditions => ["request_id = ?", self.id])
    transport_orders.first
  end

  def requestable_is_closed_or_canceled?
    _requestable = requestable
    if procurement_request? && _requestable.present?
      if _requestable.is_a?(Manifest)
        r.closed?
      elsif _requestable.is_a?(TransportOrder)
        _requestable.delivered? || _requestable.canceled?
      elsif _requestable.is_a?(Quote)
        _requestable.is_closed? || _requestable.is_canceled?
      else
        false
      end
    else
      false
    end
  end

  def pickup_request_only?
    cc_name = case
              when requestable.respond_to?(:pickup_request_type) then requestable.pickup_request_type
              when self.respond_to?(:pickup_request_type) then self.pickup_request_type
              else nil
              end

    cc = CategoryCode.code_objects_for_name(cc_name, "RequestType", shipx_customer).last if cc_name.present? && cc_name != "Truck"
    cc.present? && cc.require_pickup_request_only?
  end

  def set_origin_or_delivery_input(city, state)
    city = city.split(",").first
    [city, state].join(',')
  end

  def consignments
    _requestable = requestable
    if procurement_request? && _requestable.present?
      if _requestable.is_a?(Manifest) || _requestable.is_a?(Quote)
        _requestable.lrs
      elsif _requestable.is_a?(TransportOrder)
        [_requestable]
      else
        []
      end
    else
      []
    end
  end

  def number_of_consignments
    if procurement_request? && requestable.present?
      if @number_of_consignments.blank?
        if requestable.is_a?(Manifest) || requestable.is_a?(Quote)
          @number_of_consignments = requestable.lrs.size
        elsif requestable.is_a?(TransportOrder)
          @number_of_consignments = 1
        else
          @number_of_consignments = 0
        end
      end
    else
      @number_of_consignments = 0
    end
    @number_of_consignments
  end

  def display_service_option_name(company=nil)
    return nil unless service_option_id.present?
    return service_option_name unless company.present?
    company.associated_service_options.find_by_service_option_id(service_option_id).try(:name).presence || service_option_name
  end

  def service_option_name
    service_option.try(:full_name)
  end

  def number_of_packages
    if @number_of_packages.blank?
      if procurement_request?
        @number_of_packages = requestable.present? ? requestable.number_of_packages : 0
      else
        @number_of_packages = number_of_pieces.to_i
      end
    end
    @number_of_packages
  end

  def assign_and_validate_request_type
    if pickup_request_type.present?
      req = CategoryCode.code_objects_for(CategoryCode::REQUEST_TYPE,shipx_customer.try(:id)).select{|cc| cc.name == pickup_request_type }
      errors.add(:base,"Invalid Pickup Request Type") if req.blank? || (req.first.try(:reference_1) == SYSTEM_TYPE_VEHICLE && !is_ftl?) ||  (req.first.try(:reference_1) == "CONSIGNMENT" && is_ftl?)
      self.system_request_type = req.first.try(:reference_1) if req.present?
    else
      req = CategoryCode.code_objects_for(CategoryCode::REQUEST_TYPE,shipx_customer.try(:id))
      self.system_request_type = (req.detect { |r| r.reference_1 == SYSTEM_TYPE_VEHICLE } || req.first).try(:reference_1) if req.present?
      self.system_request_type = SYSTEM_TYPE_VEHICLE if system_request_type.blank?
      errors.add(:base,"Invalid Pickup Request Type") if (system_request_type == SYSTEM_TYPE_VEHICLE && !is_ftl?) ||  (system_request_type == "CONSIGNMENT" && is_ftl?)
    end
  end

  def shipx_customer
    @shipx_customer = super.present? ? super : requestable.try(:shipx_customer)
  end

  [:id, :name].each{|prop| define_method("shipx_customer_#{prop}") {shipx_customer&.send(prop) } }

  def number_of_packages_for(product_category_id)
    if procurement_request?
      requestable.present? ? requestable.number_of_packages_for(product_category_id) : 0
    else
      super
    end
  end

  def contents
    if procurement_request?
      @contents ||= requestable.present? ? requestable.contents : []
    else
      super
    end
  end

  def product_category_ids
    if procurement_request?
      @product_category_ids ||= requestable.present? ? requestable.product_category_ids : []
    else
      super
    end
  end

  def contents_for(product_category_id)
    if procurement_request?
      requestable.present? ? requestable.contents_for(product_category_id) : []
    else
      super
    end
  end

  def total_weight
    "#{weight} #{weight_measure}"
  end

=begin
  def readable_status
    if is_booked
      "Booked with #{self.booked_with_service_provider.try(:name)}"
    elsif status == PROCESSED
      'Created'
    else
      status.try(:humanize)
    end
  end
=end

  def belongs_to_partial_load_category?
    (is_partial_load? && weight_in_tonnes < 3.0 ) ? true : false
  end

  def readable_status
    if created? && !is_booked
      'Created'
    elsif consignments_created?
      'Consignments Created'
    elsif is_closed? || is_canceled? || consolidated?
      status.humanize
    elsif is_booked
      'Assigned'
    else
      status.humanize
    end
  end

  def service_order_display_string
    "Request: #{number}"
  end

  def volumetric_weight
    total = 0
    # total = consignment_contents.inject(0) do |sum, content|
    #   uom_multiplier = content.dimensional_uom == "inches" ? 16.387 : 1.0
    #   sum += (uom_multiplier * content.units.to_i * content.length.to_i * content.width.to_i * content.height.to_i)/6000
    # end

    # TODO Set volumetric_weight in a proper way.
    # Right now, volumetric weight is freshly calculated 
    # whenever volumetric_weight method is called.
    self.volumetric_weight = (total * 2).to_i / 2.0
  end


  def pickup_and_delivery_preference= (value)
    self.is_pickup_from_door, self.is_drop_to_door = case value
      when "Door to Door" then [true, true]
      when "Door to Port" then [true, false]
      when "Hub to Door" then [false, true]
      when "Hub to Hub" then [false, false]
      else [false, false]
    end
  end

  def pickup_and_delivery_preference
    if is_pickup_from_door && is_drop_to_door
      "Door to Door"
    elsif is_pickup_from_door && !is_drop_to_door
      "Door to Hub"
    elsif !is_pickup_from_door && is_drop_to_door
      "Hub to Door"
    else
      "Hub to Hub"
    end
  end

  def pickup_and_delivery_preference_for_sms
    case pickup_and_delivery_preference
      when "Door to Door" then "Door2Door"
      when "Door to Hub" then "Door2Hub"
      when "Hub to Door" then "Hub2Door"
      when "Hub to Hub" then "Hub2Hub"
    end
  end


  def shipper_contact_emails
    emails = []
    emails.push quote_creator.email if quote_creator.present? && quote_creator.email.present?
    emails.push additional_email if additional_email.present?
    emails.join(',')
  end


  def all_events(current_user)
    quote_events = events + (is_booked && lrs.present? ? lrs.map{|lr| lr.events}.flatten : [])
    quote_events.select{ |e| current_user.subscribed_event_type?(e.entity_type, e.event_type) }.sort_by(&:occurred_at)
  end

  def number_of_delivery_feedback_events
    events.find_all_by_description(Event::DELIVERY_FEEDBACK).size
  end

  def events_count
    lrs_event_size = 0
    if is_booked
      all_lr_ids = lr_ids
      if all_lr_ids.present?
        lrs_event_size = Event.where(:eventable_id => all_lr_ids, :eventable_type => TransportOrder.name).count
      end
    end
    events.size + lrs_event_size
  end

  def set_pickup_request_attributes
    if self.is_pickup_request || self.is_service_provider_created_request
      service_provider = ServiceProvider.find_by_id(pickup_request_transporter_id) if pickup_request_transporter_id.present?
      if service_provider.present? && requester_id.present?
        if !service_provider.is_mediator_for?(requester_id)
          self.is_booked = true
          set_origin_coordinate      if origin_coordinate.blank? # safeguard
          set_destination_coordinate if destination_coordinate.blank? # safeguard

          serving_facility_id, delivery_facility_id = serving_facilities_for(service_provider, nil)
          response = self.quote_service_provider_responses.build(:serving_facility_id   => serving_facility_id,
                                                      :delivery_facility_id  => delivery_facility_id,
                                                      :is_booked             => true,
                                                      :is_full_load_response => self.is_full_load,
                                                      :number_of_trucks_suggested => self.number_of_trucks_required,
                                                      :option_number         => 1,
                                                      :service_provider_id  => service_provider.id)
          response.type_of_truck = self.truck_category.try(:name) if is_ftl?

          add_participant(service_provider.id, ANY_FACILITY, READ, COMPANY_SERVICE_PROVIDER)
          build_booking_event
        end
        if self.is_service_provider_created_request.present?
          # do nothing..
        elsif self.is_pickup_request.present?
          self.consignor_user_id = ((f = Facility.find_by_id(origin_facility_id)) && f.primary_user.present?) ?
                                   f.primary_user_id : creator_id # passed as hidden variable in the form..
          self.consignee_user_id = ((f = Facility.find_by_id(destination_facility_id)) && f.primary_user.present?) ?
                                   f.primary_user_id : creator_id
          if self.consignee_company_name.blank?
            self.consignee_company_name = destination_facility.try(:name)
          end
        end
      end
    end
  end

  def set_number_if_empty
    read_attribute(:number).presence || default_pr_number
  end

  def pickup_request_number
    read_attribute(:number).presence || "R#{self.id}"
  end

  def validate_uniqueness_of_pickup_request_number
    return if read_attribute(:number).blank?
    return unless is_pickup_request || is_service_provider_created_request

    service_provider = ServiceProvider.find_by_id(pickup_request_transporter_id) if pickup_request_transporter_id.present?
    return unless service_provider.present?

    number = read_attribute(:number).presence
    quote = Quote.where(number: number).includes(:quote_service_provider_responses).select{|a| a.quote_service_provider_responses.last.service_provider_id == service_provider.id}

    if quote.present?
      errors.add(:base, "Pickup Request Number should be unique")
    end
  end

  #-- Generate PickupRequest Number Based on Ranges--#
  def generate_and_set_pr_number
    service_provider = ServiceProvider.find_by_id(pickup_request_transporter_id) if pickup_request_transporter_id.present?
    return unless service_provider.present?

    serving_facility_id = serving_facilities_for(service_provider, nil)
    if read_attribute(:number).blank?
      self.number = pr_number_from_range(service_provider, serving_facility_id)
    end
  end

  def pr_number_from_range(service_provider, serving_facility_id)
      pr_ranges = pr_ranges_for(:generation, service_provider, serving_facility_id)
      NumericRange.next(pr_ranges).presence if pr_ranges.present?
  end

  def pr_ranges_for(purpose=:generation, service_provider, serving_facility_id)
    pr_ranges = nil
    provided_service = ProvidedService.where(service_id: self.service&.id, service_provider_id: service_provider&.id).last
    _company = consignor_company.presence || consignee_company.presence
    pr_ranges = service_provider.pr_ranges_for(purpose, [_company.try(:primary_facility).try(:id), serving_facility_id], provided_service.try(:id), [self.requester])
    pr_ranges
  end
#----- Ends ----#

  def default_pr_number
    "R#{self.id}"
  end

  def tracking_code
    sum = 0
    base_code = id_to_s
    base_code.each_char {|c| sum += c.to_i }
    mod7  = (sum % 7) + 1 # so that it's not zero
    mod10 = (sum % 10)
    mod7.to_s + base_code + mod10.to_s
  end

  def self.find_by_tracking_code(code)
    if code.present?
      id_number = (code.to_i/10)%10000 # hardcoded, confirm it's a generic one
      q = Quote.find_by_id(id_number)
      (q.present? && q.is_booked && q.tracking_code == code) ? q : nil
    end
  end

  def can_cancel?
    # since there's no direct relationship with transport_orders, it generates 1+N query. 
    # let me see what can be done here, but for now - comment it.
    # super && transport_orders.all? { |tc| tc.created? || tc.canceled?}
    super && lrs.all? { |tc| tc.created? || tc.canceled?}
  end

  def selectable_event_types
    EventMasterRecord.selectable_by_type('Quote').where(name: eligible_event_types)
  end

  def can_display_close_event?
    !is_closed? && is_booked? && !consignments_created? && challan_created?
  end

  def challan_created?
    return true unless valid_procurement_requests.present?
    valid_procurement_requests.map{|pr| pr.transport_orders.select{|to| to.is_a?(Challan) && to.state != TransportOrder::CREATED}}.flatten.compact.present?
  end

  def eligible_event_types
    active_event_types = [Event::GENERAL, Event::CONFIRMED, Event::VESSEL_ARRIVED, Event::STUFFING_COMPLETED, Event::FINAL_BAYAN_RECEIVED, Event::CRN_SENT_TO_VENDOR, Event::CUSTOMS_FILE_SUBMITTED]
    active_event_types << Event::CLOSE if can_display_close_event?
    return active_event_types
  end

  def all_lrs_delivered?
    lrs.all? { |lr| lr.delivered? }
  end

  def all_lrs_delivered_or_canceled?
    challan_all = procurement_requests.reject(&:is_transloading_request?).map(&:transport_orders).flatten
    challan_all.count == 0 ? lrs.all? { |lr| lr.delivered? || lr.canceled? } : lrs.all? { |lr| lr.delivered? || lr.canceled? } && challan_all.all? { |ch| ch.delivered? || ch.canceled? } && number_of_trucks_required == challan_all.count
  end

  def all_transport_orders_delivered_or_canceled?
    transport_orders.all? { |tc| tc.delivered? || tc.canceled? }
  end

  def cancel(params)
    if can_cancel?
      Quote.shipx_transaction do
        cancelled = super
        if cancelled
          lrs.each do |lr|
            next if lr.canceled?
            invoice_number = lr.invoice_number
	    cancelled = cancelled && lr.force_cancel!({:state => TransportOrder::CANCELED, :reason_for_canceling => Lr.cancel_reason_other(shipx_customer.try(:id)), :reason_for_canceling_additional_text => "Invoice number: #{invoice_number}", :invoice_number => nil})
          end
          cancel_challans
          cancelled
        end
        ct_tasks.where(status: Ct::Task::OPEN).all.map(&:close!)
      end
    else
      false
    end
  end

  def cancel_challans
    procurement_requests.each do |req|
      if req.challans.present?
        req.challans.map do |ch| 
          ch.update_attributes!({state: TransportOrder::CANCELED})
          m = ch.requestable_for_billing if ch.requestable_for_billing.is_a?(Manifest)
          m.close!(nil, true, nil, false, true) if m.present?
        end
      else
        #If no challans created, proc request will be in created/booked. We need to cancel it.
        req.cancel_procurement_request
      end
    end
  end

  def can_edit_reference_number?
    return true if  status != CANCELED && status != CLOSED
  end

  def cancel_procurement_request
    if procurement_request? && can_cancel?
      Request.transaction do
        Response.where(:request_id => self.id).update_all(:status => Response::CANCELED)
        self.update_attributes!(:status => CANCELED, :reason_for_closing => Request.close_reason_other(shipx_customer.try(:id)))
        build_cancelation_event
      end
    end
  end

  def valid_tos
    transport_orders.select{ |to| !to.canceled? }
  end

  def valid_lrs
    lrs.select { |lr| !lr.canceled? }
  end

  def pending_ba?
    procurement_requests.blank? || procurement_requests.reject(&:is_booked?).present?
  end 

  def pending_vehicle_placed?
    # When number of challans matches number_of_trucks, pr status will be closed. Till then user should see indent list to create more challans
    procurement_requests.select(&:is_booked?).select{ |pr| pr.challans.size < pr.number_of_trucks_required }.present?
  end

  def no_of_pending_ba
    return number_of_trucks_required if procurement_requests.blank?
    procurement_requests.reject{ |pr| pr.is_booked? || pr.is_transloading_request? }.flatten.sum(&:number_of_trucks_required)
  end

  def no_of_pending_vehicle_placed
    procurement_requests.reject(&:is_closed?).select{ |pr| pr.is_booked? && !pr.is_transloading_request? }.map{ |pr| pr.number_of_trucks_required - pr.challans.size }.flatten.sum
  end

  def pending_vehicle_arrived?
    pending_vehicle_arrival.present?
  end

  def pending_dispatch?
    procurement_requests.map(&:challans).flatten.compact.select { |ch| ch.created? && ch.respond_to?(:vehicle_placed?) && ch.vehicle_placed? }.flatten.present?
  end

  #-- Vehicle placement report - placed count
  def indent_placement
     request =   procurement_requests.reject(&:is_transloading_request?).map(&:challans).flatten.compact.select{|ch| ch.state != Lr::CANCELED}
     request.flatten
  end

  #-- Vehicle placement report - dispatched/delivered
  def indent_status
    request = procurement_requests.map{|pr| pr.challans.select{|ch| [Lr::DISPATCHED, Lr::DELIVERED].include?(ch.state)}}
    request.flatten
  end
  
  #-- Vehicle placement report - pending to be placed count
  def indent_pending_placement
     procurement_requests.blank? || procurement_requests.reject(&:is_transloading_request?).size < number_of_trucks_required || procurement_requests.reject(&:is_transloading_request?).map{|pr| pr.challans.select{|ch| [Lr::CANCELED].include?(ch.state)}}
  end

  def pending_vehicle_arrival
    procurement_requests.map(&:challans).flatten.compact.select{ |ch| ch.created? && ch.respond_to?(:vehicle_placed?) && !ch.vehicle_placed? }.flatten
  end

  def valid_procurement_requests
    procurement_requests.select  { |pr| !pr.is_canceled? }
  end

  def is_parcel?
    (is_ltl? && weight_in_tonnes < PARCEL_WEIGHT_LIMIT) ? true : false
  end

  def consignments_created?
    status == CONSIGNMENTS_CREATED
  end

  def truck_category_name
    self.truck_category.try(:name)
  end

  def build_response_for_service_provider(service_provider, is_booked=true)
    if service_provider.present?
      serving_facility_id, delivery_facility_id = serving_facilities_for(service_provider, nil)
      response = self.quote_service_provider_responses.build(:serving_facility_id   => serving_facility_id,
                                                             :delivery_facility_id  => delivery_facility_id,
                                                             :is_booked             => is_booked,
                                                             :is_full_load_response => self.is_full_load,
                                                             :number_of_trucks_suggested => self.number_of_trucks_required,
                                                             :service_provider_id  => service_provider.id)
      response.type_of_truck = self.truck_category.try(:name) if is_ftl?
      response
    end
  end

  def reassign_service_provider(transporter_id)
    if is_booked # add lrs conditions as well...
      Quote.transaction do
        flag = true
        current_booked_response = booked_service_provider_response
        if current_booked_response.present?
          flag = flag && current_booked_response.update_attributes(:status => Response::REJECTED, :is_booked => false)
        end
        service_provider = ServiceProvider.find_by_id(transporter_id) if transporter_id.present?
        if service_provider.present?
	  response = build_response_for_service_provider(service_provider)
	  flag = flag && response.save
	end
        return flag
      end
    end
    false
  end

  def can_be_consolidated_with_other_requests?
    consolidatable_requests.present?
  end

  def consolidatable_requests
    if consolidatable?
      requests = Quote.where(:is_booked => true, :is_full_load => false, :origin_facility_id => origin_facility_id,
                             :destination_facility_id => destination_facility_id, :status => Request::DASHBOARD_STATUS_ARRAY, :service_option_id => service_option_id).all
      requests = requests - [self]
      requests.select { |r| self.consolidatable_with?(r) }
    else
      []
    end
  end

  def consolidatable?
    is_partial_load? && is_booked? &&
    !already_consolidated_with_other_requests? &&
    origin_facility_id.present? && destination_facility_id.present? &&
    ((created? && lrs.size == 0) ||
    (consignments_created? && lrs.size == 1 && lrs.first.created?))
  end

  def consolidatable_with?(second_request)
    self.id != second_request.id &&
    consolidatable? && second_request.consolidatable? &&
    lrs.size + second_request.lrs.size <= 1 && 
    second_request.origin_facility_id == self.origin_facility_id &&
    second_request.destination_facility_id == self.destination_facility_id &&
    second_request.booked_with_service_provider.id == self.booked_with_service_provider.id
  end

  # FIXME: I don't like current_user
  def consolidate(second_request, current_user)
    if self.is_consolidated_request?
      return nil
    else
      consolidated_request = nil
      Request.transaction do
        if second_request.present? && consolidatable_with?(second_request)
          if second_request.is_consolidated_request? # add contents in this request itself
            consolidated_request = second_request

            copy_consignment_contents(self, consolidated_request)

            consolidated_request.weight_updated_manually = weight_updated_manually? || second_request.weight_updated_manually?
            if consolidated_request.weight_updated_manually?
              consolidated_request.weight  = second_request.weight.to_f + self.send("weight_in_" + second_request.weight_measure.downcase).to_f
            end

            if second_request.consignment_value.present? || self.consignment_value.present?
              consolidated_request.consignment_value = second_request.consignment_value.to_i + self.consignment_value.to_i
            end

            consolidated_request.invoice_number = nil
            consolidated_request.save!
            self.update_attributes!(:parent_request_id => second_request.id,
                                   :status => CONSOLIDATED)
            self.quote_service_provider_responses.update_all(:status => Response::CONSOLIDATED)
          else # create a new request and consolidate
            consolidated_request = second_request.dup
            consolidated_request.current_user = current_user
            consolidated_request.quote_service_provider_responses.build(second_request.booked_service_provider_response.attributes)

            consolidated_request.weight_updated_manually = weight_updated_manually? || second_request.weight_updated_manually?
            if consolidated_request.weight_updated_manually?
              consolidated_request.weight          = second_request.weight.to_f + self.send("weight_in_" + second_request.weight_measure.downcase).to_f
              consolidated_request.weight_measure  = second_request.weight_measure
            else
              consolidated_request.weight = 0.0 # will be recomputed
            end

            if second_request.consignment_value.present? || self.consignment_value.present?
              consolidated_request.consignment_value = second_request.consignment_value.to_i + self.consignment_value.to_i
            end

            consolidated_request.is_consolidated_request  = true
            consolidated_request.invoice_number           = nil
            copy_consignment_contents(second_request, consolidated_request)
            copy_consignment_contents(self, consolidated_request)
            consolidated_request.save!
            consolidated_request.reload
            child_ids = [self.id, second_request.id]
            Request.where(:id => child_ids).update_all(:parent_request_id => consolidated_request.id, :status => CONSOLIDATED)
            Response.where(:request_id => child_ids).update_all(:status => Response::CONSOLIDATED)
            if second_request.lrs.present?
              lr = second_request.lrs.first
              lr.update_attributes!(:request_id => consolidated_request.id,
                                   :response_id => consolidated_request.booked_service_provider_response.id)
            end
            consolidated_request = Quote.find(consolidated_request.id) #hack. without this consolidated_request.lrs is returning nil
          end
        end
        if consolidated_request.present? && consolidated_request.lrs.present?
          lr = consolidated_request.lrs.first
          lr.weight_updated_manually ||= consolidated_request.weight_updated_manually?

          if lr.weight_updated_manually?
            lr.weight = lr.weight + self.send("weight_in_" + lr.weight_measure.downcase)
          end
          build_lr_contents(lr)
          generate_consolidation_event(consolidated_request.id, self.id, second_request.id, lr)
          lr.save!
          lr.compute_rate_offline
        end
        generate_message(consolidated_request, second_request) if consolidated_request.present?
        return consolidated_request
      end
    end
  end

  def build_empty_and_get_consignment_contents
    old_contents  = self.consignment_contents
    empty_content = self.consignment_contents.build
    [empty_content, old_contents]
  end

  def all_facilities(current_company_id=nil)
    if @all_facilities.blank?
      f_ids = [origin_facility_id, destination_facility_id]
      if is_booked && (current_company_id == requester_id || current_company_id == booked_with_service_provider_id)
        r = booked_service_provider_response
        if r.present?
          f_ids.push(r.serving_facility_id)
          f_ids.push(r.delivery_facility_id)
        end
      end
      f_ids = f_ids.reject(&:nil?).uniq
      @all_facilities = Facility.where(:id => f_ids).all
    end
    @all_facilities
  end

  def set_documentation_attributes_offline
    #send_later :set_documentation_attributes
    #sidekiq
    if SidekiqWorker.is_worker_active?(SetDocumentationWorker)
      Rails.logger.info("quote---SetDocumentationWorker---")
      SetDocumentationWorker.perform_async(self.id)
    else
      Rails.logger.info("quote---set_documentation_attributes---")
      send_later :set_documentation_attributes
    end 
  end

  def set_documentation_attributes
    o_state = origin_facility.present? ? origin_facility.state : origin_state
    d_state = destination_facility.present? ? destination_facility.state : destination_state
    if o_state != d_state
      origin_ids             = Documentation.find_for_outgoing(o_state)
      destination_ids        = Documentation.find_for_incoming(d_state)
      self.documentation_ids = origin_ids + destination_ids
      save
    end
  end

  def documentation_remarks
    if @documentation_remarks.blank?
      if documentation_ids.present?
        text_array = Documentation.documentation_remarks_for(documentation_ids)
        @documentation_remarks = text_array.join("\n\n")
      else
        @documentation_remarks = false
      end
    end
    @documentation_remarks
  end

  def all_matching_vehicle_availabilities
    return [] if proposal_request? || responses.size == 0
      vehicle_availabilities = VehicleAvailability.where(service_provider_id: responses.map(&:service_provider_id)).
                                 where(status: VehicleAvailability::DROPDOWN_STATUSES_FOR_VA).
                                 where('expiry_date > ?', Time.current).
                                 where('coordinate_id is not null').
                                 where(truck_category_id: [nil, truck_category_id]).
                                 preload(:coordinate).
                                 select { |v| v.coordinate.present? }
      vehicle_availabilities.select { |v| matches_vehicle_availability?(v) }
  end

  def matches_vehicle_availability?(vehicle_availability)
    if vehicle_availability.present? && 
          (transaction_date.to_date - vehicle_availability.available_date.to_date).to_i.abs <= 1 &&
          (vehicle_availability.truck_category_id.blank? || truck_category_id == vehicle_availability.truck_category_id)

      vehicle_coordinate = vehicle_availability.coordinate
      if origin_coordinate.present? && vehicle_coordinate.present?
        return true if vehicle_availability.is_attached_vehicle?(requester_id) && vehicle_availability.status == 'booked' && challans.map(&:vehicle_id).include?(vehicle_availability.vehicle_id) 
        return false if vehicle_availability.status == 'booked'
        vehicle_distance = ShipX::GeoArc.new(origin_coordinate.geo_vector, vehicle_availability.coordinate.geo_vector).length
        return vehicle_distance <= VEHICLE_AVAILABILITY_RADIUS
      end
    end
    false
  end

  def reject_delay_met?
    ([pickup_requested_at, created_at, ready_for_pickup_at].compact.max || Time.current) < (Time.current - REJECT_DELAY_DAYS.days)
  end

  def procurable?(ignore_number_of_trucks=false, user = nil)
   ((user.present? && user.has_privilege?(:procure_against_quote) && !is_booked?) || is_booked?) && quote? &&  is_full_load &&
      (ignore_number_of_trucks || procurement_requests.blank? || number_of_trucks_required != procurement_requests.sum(&:number_of_trucks_required))# only booked. So that there will be SP.id
  end

  def reduce_number_of_trucks_required!
    self.update_attributes!(number_of_trucks_required: number_of_trucks_required - 1) if number_of_trucks_required.to_i > 0
  end

  def destroy_procurement_request
    Quote.transaction do
     destroyable_procurement_request = procurement_requests.select { |pr| pr.requires_reprocurement? && !pr.is_booked? }
     destroyable_procurement_request.map(&:destroy) if number_of_trucks_required == destroyable_procurement_request.sum(&:number_of_trucks_required)
    end
  end

  def build_new_procurement_request(ignore_number_of_trucks = false, response = nil, user = nil)
    if procurable?(ignore_number_of_trucks, user)
      self.procurement_requests.build(:requester_id           => response&.service_provider_id.presence || booked_response.service_provider_id, # only booked. So there will be SP.id
                                   :origin_facility_id        => origin_facility_id,
                                   :pickup_area               => pickup_area,
                                   :origin_input              => origin_input,
                                   :destination_facility_id   => destination_facility_id,
                                   :delivery_area             => delivery_area,
                                   :destination_input         => destination_input,
                                   :truck_category_id         => truck_category_id,
                                   :truck_size_id             => truck_category.try(:truck_size_id),
                                   :truck_type_id             => truck_category.try(:truck_type_id),
                                   :number_of_trucks_required => number_of_trucks_required,
                                   :distance                  => distance,
                                   :weight                    => weight,
                                   :weight_measure            => weight_measure,
                                   :is_full_load              => is_full_load,
                                   :consignor_company_id      => consignor_company_id,
                                   :consignee_company_id      => consignee_company_id,
                                   :consignor_name            => display_consignor_name,
                                   :consignor_phone           => display_consignor_phone,
                                   :consignor_email           => display_consignor_email,
                                   :consignee_name            => display_consignee_name,
                                   :consignee_phone           => display_consignee_phone,
                                   :consignee_email           => display_consignee_email,
                                   :ready_for_pickup_at       => transaction_date,
                                   :service_option_id         => service_option_id,
                                   :creator_shipper_facility_id => response&.serving_facility_id.presence || booked_response&.serving_facility_id
                                  )
    end
  end

  def create_pr_for_multiple_vendor(procurement_request ,rnotr,current_user )
    if procurement_request.challans.blank?  && procurement_request.number_of_trucks_required > 1 
            procurement_request.update_attributes!(number_of_trucks_required: rnotr) if rnotr.present? && rnotr != 0
            notr = self.number_of_trucks_required - self.procurement_requests.reject(&:is_transloading_request?).sum(&:number_of_trucks_required)
      unless notr == 0
        pr = self.build_new_procurement_request
        pr.number_of_trucks_required = notr
        pr.current_user = current_user
        pr.can_request_create_responses = false
        response_new = procurement_request.responses.reject{|r| r.is_booked? || r.status == Response::REJECTED }
        response_old = procurement_request.responses.detect{|r| r.is_booked? && r.try(:service_provider).try(:is_broker?) }
        pr.status= Request::PROCESSED
        pr.save
        response_new.map{|res|res.update_attributes(request_id: pr.id)}
        if response_old.present?
          res_new = pr.responses.build(response_old.try(:attributes))
          res_new.update_attributes(request_id: pr.id, is_booked: false, status: Response::INITIALIZED)
          response_old.charge_line_items.map{|cl| cl.dup.update_attributes(chargeable_id: res_new.id)}
          res_new.set_total_charge
          res_new.complete if !res_new.responded? && res_new.total.present? && res_new.total > 0.0
          res_new.save!
          response_new << res_new if res_new.present?
        end
        response_new.map{|res| add_manage_permission_to_ba(res) }
      end
    end
  end

    def create_pr_for_av_multiple_vendor(procurement_request ,rnotr,current_user )
        procurement_request.update_attributes!(number_of_trucks_required: rnotr) if rnotr.present? && rnotr != 0
        notr = self.number_of_trucks_required - self.procurement_requests.reject(&:is_transloading_request?).sum(&:number_of_trucks_required)
      unless notr == 0
        pr = self.build_new_procurement_request
        pr.number_of_trucks_required = notr
        pr.current_user = current_user
        pr.can_request_create_responses = false
        response_new = procurement_request.responses.reject{|r| r.is_booked?} 
        response_old = procurement_request.responses.detect{|r| r.is_booked?}
        pr.status= Request::PROCESSED
        pr.save
        response_new.map{|res|res.update_attributes(request_id: pr.id)}
        res_new = pr.responses.build(response_old.attributes)
        res_new.update_attributes(request_id: pr.id, is_booked: false, status: Response::INITIALIZED)
        response_old.charge_line_items.map{|cl| cl.dup.update_attributes(chargeable_id: res_new.id)}
        res_new.set_total_charge
        res_new.complete if !res_new.responded? && res_new.total.present? && res_new.total > 0.0
        res_new.save!     
      end
  end

  def last_document_for_request?
    if procurement_request?
      !created? || requestable.is_a?(Manifest) || requestable.is_a?(TransportOrder) || 
            number_of_trucks_required.blank? || challans.size >= number_of_trucks_required - 1 
    elsif quote?
      !created? || !is_ftl? || number_of_trucks_required.blank? || lrs.size >= number_of_trucks_required - 1
    else
      true
    end
  end

  def requires_reprocurement?
    true if procurement_request? && !is_booked? &&
           ((requestable.respond_to?(:provided_service_option) && service_option_id != requestable.provided_service_option.service_option_id) || 
            (requestable.respond_to?(:service_option_id) && service_option_id != requestable.service_option_id) || 
            (requestable.respond_to?(:requires_reprocurement?) && requestable.requires_reprocurement?) || 
            (requestable.respond_to?(:truck_category_id) && truck_category_id != requestable.truck_category_id) ||
            (requestable.respond_to?(:number_of_trucks_required) && number_of_trucks_required != requestable.number_of_trucks_required) ||
            origin_address_changed? ||
            destination_address_changed?
            )
  end

  def origin_address_changed?
    if origin_facility.present?
      _proc_facility = case requestable
                       when Quote then requestable.origin_facility
                       when Lr then requestable.procurement_origin_facility
                       else nil
                       end
      _proc_facility.present? && (_proc_facility != origin_facility || _proc_facility.try(:city) != origin_city)
    else
      return false unless requestable.respond_to?(:consignor_city) || requestable.respond_to?(:consignor_state)
      requestable.try(:consignor_city) != origin_city || requestable.try(:consignor_state) != origin_state
    end
  end

  def destination_address_changed?
     if destination_facility.present?
      _proc_facility = case requestable
                       when Quote then requestable.destination_facility
                       when Lr then requestable.procurement_destination_facility
                       else nil
                       end
      _proc_facility.present? && (_proc_facility != destination_facility || _proc_facility.try(:city) != destination_city)
    else
      return false unless requestable.respond_to?(:consignee_city) || requestable.respond_to?(:consignee_state)
      requestable.try(:consignee_city) != destination_city || requestable.try(:consignee_state) != destination_state
    end
  end

  def can_reject_booking?
    procurement_request? && booked_response.present? && 
      (!requestable.is_a?(Quote) || !lr_or_trip_created_for_indent?)
  end

  def lr_or_trip_created_for_indent?
    return unless requestable.is_a?(Quote)

    challan_ids = transport_orders.pluck(:id)

    challan_ids.present? &&
      (Manifest.where(from_challan_id: challan_ids).present? ||
       requestable.transport_orders.where(from_challan_id: challan_ids).present?)
  end

  def can_reject_quote_booking?
     requestable.is_a?(Quote) && !lr_or_trip_created_for_indent?
  end

  def shipper_name
    requester_name
  end

  def shipper_code
    requester_code
  end

  def booked_service_provider_response
    booked_response
  end

  def service_provider_id
    booked_with_service_provider_id
  end

  def quote_creator
    request_creator
  end

  def set_consignor_details_by(origin_facility, primary_customer_ids=[])
    return nil if origin_facility.blank?
    self.origin_facility_id                 = origin_facility.id
    self.consignor_company_id               = origin_facility.company_id
    self.consignor_company_name             = origin_facility.company_name
    self.consignor_user_id                  = origin_facility.primary_user_id
    self.is_consignor_primary_customer      = primary_customer_ids.include?(origin_facility.company_id)
    self.origin_input                       = "#{origin_facility.city}, #{origin_facility.state}"
    self.pickup_area                        = "#{origin_facility.address_line3} [#{origin_facility.pin}]"
    self.attr_origin_state                  = origin_facility.state
    self.attr_origin_pin                    = origin_facility.pin
    self.attr_origin_address_line1          = origin_facility.address_line1
    self.attr_origin_address_line2          = origin_facility.address_line2
    self.attr_origin_address_line3          = origin_facility.address_line3
    self.consignor_name                     = origin_facility.primary_user_name
    self.consignor_phone                    = origin_facility.primary_user.try(:mobile_number)
    self.consignor_email                    = origin_facility.primary_user.try(:email)
  end

  def procurement_req_is_booked?
    procurement_requests.detect(&:is_booked).present?
  end

  def book_response_now(service_provider)
    Quote.transaction do
    raise ShipxException.new("Service Provider is not selected", self) if service_provider.blank?
      self.responses.destroy_all
      self.reload

      response = build_response_for_service_provider(service_provider, false)
      valid_contracts = response.find_valid_contracts_for_rate  
      
      raise ShipxException.new("Cannot request for MarketVehicle Approval, there is no Valid Contracts present", self) if valid_contracts.blank? && self.procurement_request? && (self&.requestable.is_a?(Quote) || self&.requestable.is_a?(Manifest)) && self&.requestable&.spot_authorization_required?

      response.save!
      self.book(response)
      response
    end
  end

  def self.fetch_primary_shipper(attrs,current_user)
    requester_object = ""
    creator_company = current_user.employed_by
    consignee_company = Company.find(attrs[:consignee_company_id]) if attrs[:consignee_company_id].present?
    consignor_company = Company.find(attrs[:consignor_company_id]) if attrs[:consignor_company_id].present?
    if creator_company.is_a?(ServiceProvider)
        [attrs[:consignor_company_id] , attrs[:consignee_company_id] ].each do | cust_id |
          if cust_id && creator_company.customer_relationships.where(:customer_id => cust_id, :is_primary_customer => true).first
             requester_object = (cust_id == attrs[:consignor_company_id] ? consignor_company : consignee_company)
             break
          end
        end
    elsif attrs[:consignor_company_id].present? || attrs[:consignee_company_id].present? || creator_company.present?
      if consignee_company.present? && consignee_company.is_a?(Shipper) && Transtech.shipx_customer?(attrs[:consignee_company_id]) &&
         consignor_company.present? && consignor_company.is_a?(Shipper) && Transtech.shipx_customer?(attrs[:consignor_company_id])
        requester_object = consignor_company
      elsif consignee_company.present? && consignee_company.is_a?(Shipper) && Transtech.shipx_customer?(attrs[:consignee_company_id])
        requester_object = consignee_company
      elsif consignor_company.present? && consignor_company.is_a?(Shipper) && Transtech.shipx_customer?(attrs[:consignor_company_id])
        requester_object = consignor_company
      elsif creator_company.is_a?(Shipper) && Transtech.shipx_customer?(creator_company.id) # new addition
        requester_object = creator_company
      end
    end
    #if requester_object.blank?
    #  requester_object = consignor_company || consignee_company || creator_company
    #end
    requester_object
  end

  def mark_as_consignments_created!
    Request.transaction do
      self.status = Quote::CONSIGNMENTS_CREATED
      build_consignment_created_event
      self.save!
      if self.all_lrs_delivered_or_canceled?
        self.update_attributes!(:status => Request::CLOSED)
        self.booked_response.close! if self.booked_response.present?
      end
      true
    end
  end

  def build_consignment_created_event
    self.events.build(:occurred_at => Time.current,
                    :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name('Request', Event::CONSIGNMENTS_CREATED).try(:id),
                    :event_type  =>  Event::CONSIGNMENTS_CREATED)
  end

  def create_market_vehicle_request_event(user)
    self.events.create!(:occurred_at => Time.current,
                    :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name('Quote', Event::MARKET_VEHICLE_REQUEST_CREATED).try(:id),
                    :event_type  =>  Event::MARKET_VEHICLE_REQUEST_CREATED,
                    :event_location_facility_id => user.try(:facility_id),
                    :event_location => user.try(:facility).try(:name)
                    )
  end

  def create_lrs_from_quote(lrs_attrs, user, draft_lrs=false, compute_charge=false)
    return false if lrs_attrs.blank?
    Lr.transaction do
      flag = false
      lrs_attrs.each do |lr_attr|
        lr = Lr.build_lr_from_quote(self)
        lr.assign_attributes(lr_attr)
        if draft_lrs
          lr.should_generate_lr_number = false
          lr.draft_lr = true
          lr.number = nil
        end
        lr.invoice_number = nil
        flag = lr.create_and_record_pickup_if_required(user)
        break unless flag

        if SidekiqWorker.is_worker_active?(ComputeRateAndSaveWorker)
          Rails.logger.info("quote-model---ComputeRateAndSaveWorker---")
          ComputeRateAndSaveWorker.perform_in(30.seconds, lr.class.name, lr.id) if flag && draft_lrs && compute_charge
        else
          Rails.logger.info("quote---compute_rate_and_save---")
          lr.send_later_at(1.minutes.since, :compute_rate_and_save) if flag && draft_lrs && compute_charge
        end
        #test case 1 

        #sidekiq
        # Schedule the job to run after 1 minute
        lr.close_pickup_request_only
        flag
      end
      flag
    end
  end

  def exclude_shipx_customer_responses?
    is_ftl_outsourced? || requestable.is_a?(VehicleOrder) || (requestable.is_a?(Lr) && requestable.is_ftl_outsourced?) || requestable.is_a?(Request)
  end

  def send_quote_summary_mail(quote,email_ids)
    email_subject = "#{TranstechHelper.email_prefix(quote)} Quote summary ref #{quote.id}"
    email_template = "quote_summary"
    send_email(email_ids,email_template, email_subject, quote_summary_xml) if email_ids.present?
  end

  def send_email(email_ids,email_template_base_name, email_subject, xml=nil, reference=nil, template_date = Date.current)
    companies = [self.try(:requester).try(:id), self.try(:booked_response).try(:service_provider_id)]
    template = TemplateHelper.template(EMAIL, email_template_base_name, companies, reference, template_date)
    @content = ShipX::Xslt.new(template).apply_to(xml) if template.present? && xml.present?
    NotificationMailer.quote_summary_email(email_ids, email_subject, @content, self).deliver
  end

  def quote_summary_xml
    response_content_methods = [:option_number, :total, :base_charge_per_kg, :transit_time]
    _proc = Proc.new do |op, rec|
      op[:builder].tag!('quote-id', self.try(:id))
      op[:builder].tag!('quote-number', self.try(:number))
      op[:builder].tag!('quote-mode', self.try(:mode))
      op[:builder].tag!('quote-vehicle-type', self.try(:truck_category).try(:name))
      op[:builder].tag!('quote-origin-city', self.try(:origin_city))
      op[:builder].tag!('quote-destination-city', self.try(:destination_city))
      op[:builder].tag!('quote-chargable-weight', self.try(:chargable_weight))
      op[:builder].tag!('quote-weight-measure', self.try(:weight_measure))
      op[:builder].tag!('quote-consignment-contents-sizes', self.try(:consignment_contents).try(:size))
      op[:builder].tag!('ready-for-pickup-at', TranstechHelper.notify_date(self.try(:ready_for_pickup_at)))
      sl_no = 1
      @toal_units = 0
      _lr_content_proc = Proc.new do |op, rec2|
        op[:builder].tag!('product-name', rec2.try(:product).try(:name))
        op[:builder].tag!('product-category', rec2.try(:product).product_category.try(:name))
        op[:builder].tag!('product-units', rec2.try(:units).to_i)
        @toal_units += rec2.try(:units).to_i
        op[:builder].tag!('product-uom', rec2.try(:unit_type))
        op[:builder].tag!('sl_no', sl_no)
        sl_no += 1
      end
      rec.contents.each do |ct|
        ct.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_lr_content_proc])
      end
 
      op[:builder].tag!('total-units', @toal_units)
      self.quote_service_provider_responses.select(&:responded?).to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: response_content_methods)

    end
    methods = [:number_of_trucks_required, :consignor_company_name, :consignee_company_name, :origin_city, :origin_state, :destination_city, :destination_state, :consignor_address_text, :consignee_address_text]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], root: 'quote')
  end

  def auto_book_if_required
    if self.responses.size == 1 && !self.requester.procurement_hold? && (self.requester.should_auto_book_requests.present? || self.responses.first.try(:service_provider).try(:should_auto_book_requests).present?)
      res = self.responses.first
      res.compute_rate_and_save
      self.book(res) if res.contract.present? && (res.total_charge.to_f > 0 || res.contract.is_cost_plus_model)
    else
      self.responses.map(&:compute_rate_and_save)
    end
  end

  def book_against_dedicated_ba_if_required
    return unless self.is_a?(Quote) && requestable_original_shipper.try(:auto_book_against_dedicated_ba?)
    return if quote? || procurement_lane.nil? || booked_response.present? || responses.blank?

    dedicated_ba_list  = procurement_lane.lane_service_providers.where(service_provider_id: responses.map(&:service_provider_id), priority: 1)
    dedicated_service_provider_ids = dedicated_ba_list.map(&:service_provider_id)
    responses_with_first_priority  = responses.select{ |r| dedicated_service_provider_ids.include?(r.service_provider_id) }

     if requestable_original_shipper.try(:auto_book_against_dedicatd_ba_always?) && responses_with_first_priority.size == 1
        response = responses_with_first_priority.first
     elsif requestable_original_shipper.try(:auto_book_against_dedicated_ba_if_contract?)
        rated_responses = responses_with_first_priority.select { |r| r.contract_id.present? && r.total_charge.to_f > 0 }
        if rated_responses.size == 1
           response = rated_responses.first
        else
          _responses = responses_with_first_priority.map { |r| r.try(:compute_rate_and_save) } if rate_responses?
          rated_responses = responses_with_first_priority.select { |r| r.contract_id.present? && r.total_charge.to_f > 0 }
          response = rated_responses.first if rated_responses.size == 1
        end
     end

     if response.present?
         response.is_booked                   = true
         response.is_full_load_response       = self.is_full_load
         response.number_of_trucks_suggested  = self.number_of_trucks_required
         response.option_number               = 1
         response.type_of_truck               = self.truck_category.name if is_ftl?
         self.is_booked                       = true
         if events.find_by_event_type(Event::BOOKED).blank?
           e = build_booking_event
           e.creator_id = creator_id if e.present?
         end
        response.save! if response.changes.present?
        save!
     end
     response
  end

  def requestable_original_shipper
    return unless requestable.present?

    case requestable
    when VehicleOrder then requestable.shipper
    when TransportOrder then requestable.original_shipper
    when Manifest then requestable.shipper
    when Request then requestable.shipper
    else nil
    end
  end

  def procured_from_service_providers
    procurement_requests.map(&:booked_response).compact.map(&:service_provider).compact
  end

  def procured_from_service_provider_names
    procured_from_service_providers.map(&:name).uniq.join(", ")
  end

  def create_additional_ref_modified_event!(current_user=nil, notes=nil)
    return nil if notes.blank? || current_user.blank?
    Lr.transaction do
      self.events.create!(:creator_id => current_user.try(:id),
                          :event_type => Event::GENERAL,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::GENERAL).try(:id),
                          :occurred_at => Time.now,
                          :reported_by => current_user.try(:name),
                          :event_location => current_user.try(:facility).try(:full_name),
                          :event_location_facility_id => current_user.try(:facility).try(:id),
                          :description => notes
                          )
    end
  end

  def get_current_user
    return unless Quote.respond_to?(:stamper_class) && Quote.stamper_class.respond_to?(:stamper)
    User.find_by_id(Quote.stamper_class.stamper) if Quote.stamper_class.stamper.present?
  end

  def extended_validation_on_pickup_request_create
    ExtensionManager.call_extension(:validate_pickup_request_on_create, participants, quote: self, user: get_current_user)
  end

  def load_tendering_request?
    return false if procurement_request?
    req_type = CategoryCode.code_objects_for(CategoryCode::REQUEST_TYPE,shipx_customer.try(:id)).select{|cc| cc.name == pickup_request_type }
    reference = req_type.last.reference_2 if req_type.present?
    reference.present? && (reference.upcase == "YES" || reference.upcase == "Y")
  end

  def load_tendering_procurement_request?
    return false unless procurement_request?
    respond_to?(:requestable) && requestable.is_a?(Quote) ? requestable.load_tendering_request? : false
  end

  def is_transloading_request?
    return @is_transloading_request if @is_transloading_request_fetched
    @is_transloading_request_fetched = true
    @is_transloading_request = !quote? && challan&.manifests_from_challan&.map(&:parent_trip)&.flatten&.compact.present?
  end

  def service_lane_name
    service_lane.try(:name)
  end

  def service_lane
    return @service_lane if @service_lane.present?
    service_lane = Lane.where(id: booked_response.try(:shipx_commission)).last if quote? && booked_response.present?
    return service_lane
  end

  def procurement_lane
    return unless requestable.present?

    case requestable
    when TransportOrder then requestable.service_lane
    when Manifest then requestable.lane
    when Request then requestable.booked_response_lane
    else nil
    end
  end

  def requestable_number
    return nil unless requestable.present?
    if requestable.is_a?(Lr)
      requestable.outsourced? && requestable.request.present? ? requestable.request.number : requestable.number
    else
      requestable.number
    end
  end

  def requestable_reference_number
    return nil unless requestable.present?
    if requestable.is_a?(Lr)
      requestable.outsourced? && requestable.request.present? ? requestable.request.external_reference_number : requestable.invoice_number
    elsif requestable.is_a?(Quote)
      requestable.external_reference_number
    else
      requestable.reference_number
    end
  end

  def spot_authorization_required?
    if requestable_type == "Manifest"
      type = CategoryCode::TRIP_TYPE
      cc_name = requestable.procurement_type 
    elsif (self.is_a?(Quote) || requestable_type == "Request") && requestable_type != "TransportOrder"
      type = CategoryCode::REQUEST_TYPE
      cc_name = requestable.present? ? requestable.pickup_request_type : (self.present? ? self.pickup_request_type : nil)
    elsif requestable_type == "TransportOrder"
      type = CategoryCode::CONSIGNMENT_TYPE
    end

    return false if type.nil?

    cc = CategoryCode.where(category: type, name: cc_name).where(company_id: CategoryCode.category_code_companies(self.shipx_customer)).last 
    cc.present? && cc.require_spot? && cc.require_spot_auth?

  end

  def only_spot_required?
    if requestable_type == "Manifest"
      type = CategoryCode::TRIP_TYPE
      cc_name = requestable.procurement_type 
    elsif (self.is_a?(Quote) || requestable_type == "Request") && requestable_type != "TransportOrder"
      type = CategoryCode::REQUEST_TYPE
      cc_name = requestable.present? ? requestable.pickup_request_type : (self.present? ? self.pickup_request_type : nil)
    elsif requestable_type == "TransportOrder"
      type = CategoryCode::CONSIGNMENT_TYPE
      cc_name = requestable.consignment_type
    end

    return false if type.nil?

    cc = CategoryCode.where(category: type, name: cc_name).where(company_id: CategoryCode.category_code_companies(self.shipx_customer)).last 
    cc.present? && cc.require_spot? 
  end

  def original_shipper
    requestable_original_shipper.presence || requester
  end

  def get_facility_for_task(facility_type = nil, company = nil)
    return unless facility_type.present?
    _response = indent_for_shipx_customer? ? responses.last : booked_response
    case facility_type
    when 'Pickup Branch'            then _response&.serving_facility.presence
    when 'Delivery Branch'          then _response&.delivery_facility.presence
    when 'Pickup Area Office'       then _response&.serving_facility&.area_office
    when 'Delivery Area Office'     then _response&.delivery_facility&.area_office
    when 'Pickup Regional Office'   then _response&.serving_facility&.regional_office
    when 'Delivery Regional Office' then _response&.delivery_facility&.regional_office
    when 'Pickup Parent Branch'     then _response&.serving_facility&.parent_facility
    when 'Delivery Parent Branch'   then _response&.delivery_facility&.parent_facility
    else
      company&.primary_facility
    end
  end

  def indent_for_shipx_customer?
    !is_booked? && (responses.size == 1 || responses.map(&:service_provider_id).uniq.size == 1) && responses.first.service_provider&.shipx_customer?
  end


  protected

  def copy_consignment_contents(from_request, to_request)
    from_request.consignment_contents.each do |c|
      to_request.consignment_contents.build(:original_request_id => c.request_id,
                                            :description       => c.description,
                                            :units             => c.units,
                                            :unit_type         => c.unit_type,
                                            :length            => c.length,
                                            :width             => c.width,
                                            :height            => c.height,
                                            :dimensional_weight=> c.dimensional_weight,
                                            :dimensional_uom   => c.dimensional_uom,
                                            :product_id        => c.product_id)
    end
    to_request
  end

  def build_lr_contents(lr)
    lr.build_lr_contents(self)
  end

  def generate_consolidation_event(consolidated_request_id, self_id, second_request_id, lr)
    lr.events.build(:description => consolidation_message(consolidated_request_id, self_id, second_request_id),
                    :occurred_at => Time.current,
                    :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name('Lr', Event::GENERAL).try(:id),
                    :event_type  =>  Event::GENERAL)
  end

  def generate_message(consolidated_request, second_request)
    facility = consolidated_request.lrs.present? ?
               consolidated_request.lrs.first.serving_facility_at_origin :
               consolidated_request.try(:booked_with_service_provider).try(:primary_facility)
    #av = ActionView::Base.new(Rails::Configuration.new.view_path)
    message = 
        #consolidated_request.creator.employed_by.message_details.build(
        self.message_details.build(
          :subject => "Consolidation - #{consolidation_message(consolidated_request.id, self.id, second_request.id)}",
          # :body => av.render(:partial => 'messages/consolidation_message',
          #                   :locals => { :consolidated_request => consolidated_request, :first_request => self, :second_request => second_request }),
          :body => consolidation_message(consolidated_request.id, self.id, second_request.id),
          :sender => consolidated_request.creator,
          :recipient => facility)
    message.save!
  end

  def consolidation_message(consolidated_request_id, self_id, second_request_id)
    "R#{self_id} and R#{second_request_id} consolidated into R#{consolidated_request_id}"
  end

  def create_draft_consignment_if_booked
    logger.info "############################### in create_draft"
    logger.info "############################### quote #{quote?}"
    logger.info "############################### is_booked #{is_booked}"
    logger.info "############################### lrs.blank? #{lrs.blank?}"
    return if !created? || booked_response.blank?
    if quote? &&
      (is_booked  || is_pickup_request.present? || is_service_provider_created_request.present?)  &&
      lrs.blank? &&
      booked_response.service_provider.auto_generate_consignment?
      logger.info "############################### inside if"
      Quote.transaction do
        consignment = self.lrs.build(Lr.build_lr_from_quote(self).attributes)
        consignment.build_lr_contents
        consignment.should_generate_lr_number = true unless booked_response.service_provider.allow_draft_consignment?
        logger.info "############################### inside #{consignment.inspect}"
        if (is_ftl? && number_of_trucks_required == 1) || is_parcel?
           self.status = CONSIGNMENTS_CREATED
        end
        save!
      end
    end
  end

  def initialize_responses
    initialize_responses_required = can_request_create_responses != false &&
                                      booked_response.blank? &&
                                      (!quote? || !is_initiated_by_service_provider? || creator_company_is_a_mediator?)

    if initialize_responses_required
      quote? ? initialize_responses_offline : synchronous_initialize_responses
    else
      build_creation_event
    end
  end

  def check_consignee_input
    return if self.respond_to?(:pickup_request_only?) && self.pickup_request_only?

    if destination_input.blank? || delivery_area.blank? || destination_input.split(',').size <= 1
      errors.add(:base, "Please enter consignee state and Pincode") unless consignee_company_id.present?
    end
  end

  def ready_for_pickup_at_is_greater_than_time_now
    if self.ready_for_pickup_at <  Date.current # for now; make it Time.current when date pickup starts working
      errors.add(:base, "Pickup time should be greater than #{Date.current}")
    end
  end


  def create_consignor_consignee_users_if_required
    if is_service_provider_created_request.present?
      service_provider = Company.find_by_id(pickup_request_transporter_id)
      return if service_provider.blank?
      ### hack ###
      consumer = Company.consumer_company
      consumer_facility = consumer.try(:facilities).try(:first)

      if consignor_email.present? || consignor_phone.present?
        consignor_user_attrs = {:name          => consignor_name,
                                :email         => consignor_email,
                                :mobile_number => consignor_phone}

        if consignor_user_id.blank? || 
            (consignor_user.email.present? && consignor_user.email.try(:downcase) != consignor_user_attrs[:email].try(:downcase)) ||
	    consignor_email.present?
          u1   = consignor_company.users.find_by_email(consignor_email) if consignor_company.present? && consignor_email.present?
          u1 ||= service_provider.users.find_by_email(consignor_email) if consignor_email.present?

#          u1 ||= origin_facility.present? ? create_user(origin_facility, consignor_user_attrs) : # ideally should be create under consignor_company
#                                       create_user(consumer_facility, consignor_user_attrs)
          self.consignor_user_id = u1.try(:id)
        end
      end

      if consignee_email.present? || consignee_phone.present?
        consignee_user_attrs = {:name          => consignee_name,
                                :email         => consignee_email,
                                :mobile_number => consignee_phone}

        if consignee_user_id.blank? || 
            (consignee_user.email.present? && consignee_user.email.try(:downcase) != consignee_user_attrs[:email].try(:downcase)) ||
	    consignee_email.present?
          u2 = consignee_company.users.find_by_email(consignee_email) if consignee_company.present? && consignee_email.present?
          u2 ||= service_provider.users.find_by_email(consignee_email) if consignee_email.present?
#          u2 ||= destination_facility.present? ? create_user(destination_facility, consignee_user_attrs) : # ideally should be create under consignee_company
#                                            create_user(consumer_facility, consignee_user_attrs)
          self.consignee_user_id = u2.try(:id)
        end
      end
    end
  end

  def create_consignor_consignee_attributes
    if is_service_provider_created_request.present?
      Quote.transaction do
        create_consumer_facilities_if_required
        create_consignor_consignee_users_if_required
      end
    end
  end

  def create_consumer_facilities_if_required
    if is_service_provider_created_request.present? && destination_facility_id.blank?
      service_provider = Company.find_by_id(pickup_request_transporter_id)
      return if service_provider.blank?
      f = service_provider.facilities.find_by_address_line1_and_address_line2_and_address_line3_and_city_and_pin(attr_destination_address_line1,
                                                                                                              attr_destination_address_line2,
                                                                                                              attr_destination_address_line3,
                                                                                                              destination_city,
                                                                                                              attr_destination_pin)
      if f.present?
        self.destination_facility_id = f.id
=begin
# Avoiding unnecessary facility creation
#      else
#        ### hack ###
#        consumer = Company.find_by_name(CONSUMER_COMPANY)
#        if consumer.present? 
#          f = consumer.facilities.create!(:address_line1 => attr_destination_address_line1,
#                                         :address_line2 => attr_destination_address_line2,
#                                         :address_line3 => attr_destination_address_line3,
#                                         :city          => destination_city,
#                                         :state         => destination_state,
#                                         :pin           => delivery_pincode,
#                                         :is_booking_address => true,
#                                         :name          => consignee_company_name
#                                        )
#          self.destination_facility_id = f.id
#        end
=end
      end
    end
  end


  # Improve this method, add inclusion validations.
  def consignment_contents_attributes
    if is_ltl?
      self.consignment_contents.each do |consignment_content|
        if consignment_content.description.blank? or consignment_content.units.blank? or
          consignment_content.length.blank? or consignment_content.width.blank? or consignment_content.height.blank? or
          consignment_content.unit_type.blank? or consignment_content.dimensional_uom.blank?
          errors.add(:base, "Consignment description and dimensions must be specified")
          break
        end
      end
    elsif is_ftl?
      self.consignment_contents.each do |consignment_content|
        if consignment_content.description.blank? or consignment_content.units.blank?
          errors.add(:base, "Consignment description and units must be specified")
          break
        elsif consignment_content.units <= 0
          errors.add(:base, "Consignment units must be a positive number")
          break
        elsif (consignment_content.unit_type == ConsignmentContent::PALLETS or
        consignment_content.unit_type == ConsignmentContent::WOODEN_CRATES or
        consignment_content.unit_type == ConsignmentContent::WOODEN_BOX or
        consignment_content.unit_type == ConsignmentContent::CARTONS or
        consignment_content.unit_type == ConsignmentContent::MACHINERY) and 
        (consignment_content.length.present? or consignment_content.width.present? or consignment_content.height.present?)
          if consignment_content.length.blank? or consignment_content.width.blank? or consignment_content.height.blank?
            errors.add(:base, "Consignment length, width and height must be specified")
            break
          end  
        elsif consignment_content.unit_type == ConsignmentContent::SHEETS and
        (consignment_content.length.present? or consignment_content.width.present? or consignment_content.height.present?)
          if consignment_content.length.blank? or consignment_content.width.blank?
            errors.add(:base, "Length and width must be specified for sheets")
            break
          end
        end
      end
    end
  end

  def rate_response_for_pickup_request
    if self.quote?  && (self.is_pickup_request || self.is_service_provider_created_request) && 
          self.booked_response.present? && booked_response.service_provider.has_company_privilege?("procure_against_request")
      booked_response.compute_rate_offline(true)
    end
  end

  def invoke_quote_creation_extension_point
     self.reload
     ExtensionManager.call_extension(:after_quote_creation, participants, self)
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :shipper, :company_id => shipper_id}
      array << {:role => :consignor, :company_id => consignor_company_id}
      array << {:role => :consignee, :company_id => consignee_company_id}
      array << {:role => :service_provider, :company_id => service_provider_id.presence || get_current_user.try(:company).try(:shipx_customer).try(:id)}
      array << {:role => :creator, :company_id => get_current_user.try(:company).try(:id)}
    end
  end

  def check_uniqueness_for_requestable
    return true unless requestable.present? && requestable.respond_to?(:procurement_request)
    requestable.lock!
    type = requestable.class.base_class.name
    raise ShipxException.new("Already created lr/challan for #{requestable.number}", self) if Quote.where(requestable_type: type, requestable_id: requestable.id).count.nonzero?
  end

  private
  def validate_state_pin_combo
    errors.add(:base, "Consignor Pincode State combination is Invalid") unless pickup_pincode.blank? || TranstechHelper.valid_pin?(pickup_pincode, origin_state) 
    errors.add(:base, "Consignee Pincode State combination is Invalid") unless delivery_pincode.blank? || TranstechHelper.valid_pin?(delivery_pincode, destination_state)
    errors.add(:base, "Consignor City State combination is Invalid") unless origin_input.blank? || validate_city?(origin_input.split(',').first, origin_state)
    errors.add(:base, "Consignee City State combination is Invalid") unless destination_input.blank? || validate_city?(destination_input.split(',').first, destination_state)
  end

  def validate_city?(city, state)
    city.present? && (state.blank? || City.find_by_name_and_state(city, state).present?)
  end

end

# == Schema Information
#
# Table name: requests
#
#  id                                  :integer          not null, primary key
#  requester_id                        :integer
#  origin_facility_id                  :integer
#  destination_facility_id             :integer
#  is_pickup_from_door                 :boolean
#  is_drop_to_door                     :boolean
#  pickup_requested_at                 :datetime
#  delivery_requested_at               :datetime
#  status                              :string(255)
#  mode                                :string(255)
#  expires_at                          :datetime
#  creator_id                          :integer
#  updater_id                          :integer
#  created_at                          :datetime
#  updated_at                          :datetime
#  weight_measure                      :string(10)
#  volumetric_weight                   :decimal(12, 3)
#  weight                              :decimal(12, 3)
#  pickup_area                         :string(255)
#  delivery_area                       :string(255)
#  payment_mode                        :string(255)
#  additional_notes                    :string(255)
#  additional_email                    :string(255)
#  consignment_value                   :integer
#  additional_mobile                   :string(20)
#  is_booked                           :boolean          default(FALSE)
#  consignee_company_name              :string(255)
#  origin_input                        :string(255)
#  destination_input                   :string(255)
#  consignor_user_id                   :integer
#  consignee_user_id                   :integer
#  consignor_company_name              :string(255)
#  creator_shipper_facility_id         :integer
#  is_full_load                        :boolean          default(FALSE)
#  number_of_trucks_required           :integer
#  ready_for_pickup_at                 :datetime
#  reason_for_closing                  :integer
#  reason_for_closing_additional_text  :string(255)
#  new_response_entered_flag           :boolean          default(FALSE), not null
#  truck_type_id                       :integer
#  truck_size_id                       :integer
#  truck_category_id                   :integer
#  distance                            :integer
#  o_city_id                           :integer
#  d_city_id                           :integer
#  origin_coordinate_id                :integer
#  destination_coordinate_id           :integer
#  consignor_company_id                :integer
#  consignee_company_id                :integer
#  type                                :string(20)
#  requestable_id                      :integer
#  requestable_type                    :string(25)
#  invoice_number                      :string(256)
#  additional_contact_name             :string(30)
#  parent_request_id                   :integer
#  is_consolidated_request             :boolean          default(FALSE)
#  instructions                        :text
#  documentation_ids                   :text
#  origin_region_radius                :integer
#  destination_region_radius           :integer
#  rfp_start_date                      :date
#  rfp_end_date                        :date
#  rfp_due_date                        :date
#  mediator_id                         :integer
#  enroute_location_type               :string(30)       default("no_enroute_location")
#  number_of_pieces                    :string(20)
#  consignment_contents_count          :integer          default(0)
#  service_option_id                   :integer
#  vehicle_availability_id             :integer
#  weight_updated_manually             :boolean
#  destination_country_code            :string(2)
#  origin_country_code                 :string(2)
#  proposal_request_header_id          :integer
#  target_price                        :decimal(12, 3)   default(0.0)
#  is_roundtrip                        :boolean          default(FALSE)
#  response_uom                        :string(255)
#  consignor_name                      :string(100)
#  consignor_email                     :string(50)
#  consignor_phone                     :string(20)
#  consignee_name                      :string(100)
#  consignee_email                     :string(50)
#  consignee_phone                     :string(20)
#  volume                              :decimal(12, 3)
#  volume_measure                      :string(10)
#  is_service_provider_created_request :boolean          default(FALSE)
#  pickup_request_type                 :string(255)
#  system_request_type                 :string(255)
#  reason_for_closing_text             :string(255)
#  number                              :string(50)
#
# Indexes
#
#  index_requests_on_invoice_number                       (invoice_number)
#  index_requests_on_parent_request_id                    (parent_request_id)
#  index_requests_on_requestable_id_and_requestable_type  (requestable_id,requestable_type)
#  index_requests_on_status_and_consignee_company_id      (status,consignee_company_id)
#  index_requests_on_status_and_consignor_company_id      (status,consignor_company_id)
#  index_requests_on_status_and_requester_id              (status,requester_id)
#
