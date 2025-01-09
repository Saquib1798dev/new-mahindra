puts "Loading request.rb outside"
class Request < ActiveRecord::Base
puts "Loading request.rb inside"
  stampable
  audited
  include PermissionedEntity
  include Notifiable
  include ExtendedProperties
  include Xmlable


  #here this is not loaded before so we added it in extended_properties

  # TRUCKS                          = "Trucks"
  # PARCEL_WEIGHT_LIMIT             = 5 # in tonnes
  # ROAD                            = "ROAD"
  # MODE                            = [ROAD]
  # KGS                             = "Kgs"
  # TONNES                          = "Tonnes"
  # LBS                             = "Lbs"
  # CFT                             = "CFT"
  # CBM                             = "CBM"
  # CUDM                            = "CUDM"
  # CANCELED                        = "CANCELED"
  # CONSOLIDATED                    = "CONSOLIDATED"
  # CONSIGNMENTS_CREATED            = "CONSIGNMENTS_CREATED"
  # PROCESSING                      = 'PROCESSING'
  # PROCESSED                       = 'PROCESSED'
  # CLOSED                          = 'CLOSED'
  # PROMPT_TEXT                     = "City, State"
  # PICKUP_PROMPT_TEXT              = "Enter pincode or area"
  # PREPAID                         = "prepaid"
  # TO_PAY                          = "to_pay"
  # CREDIT_CONSIGNOR                = "to_bill-_consignor"
  # CREDIT_CONSIGNEE                = "to_bill-_consignee"
  # TO_BILL                         = "to_bill"
  # PAYMENT_MODE                    = [PREPAID, "collect", TO_PAY, TO_BILL]
  # ROAD_WEIGHT_MEASURES            = [TONNES, KGS, LBS]
  # ROAD_VOLUME_MEASURES            = [CFT, CBM, CUDM]
  # CUBIC_DIM_MAP                   = {CBM => 'meters', CFT => 'feet', CUDM => 'dms'}
  # ROAD_PRODUCT_CATEGORIES         = ["Commercial Goods", "Hazardous Goods", "Household Goods"]
  # PICKUP_AND_DELIVERY_PREFERENCES = ["Door to Door", "Hub to Door", "Door to Hub", "Hub to Hub"]

  # Don't change the code and reason - if want to add new reason append in the hash.
  OTHER = 5
  REASONS_FOR_CLOSING_HASH        = { 1      => "Duplicate entry",
                                      2      => "Customer canceled the request",
                                      3      => "Could not verify the request",
                                      4      => "Incorrect entry",
                                      OTHER  => "Other"}
  REASONS_FOR_CLOSING             = REASONS_FOR_CLOSING_HASH.values
  REASONS_FOR_CLOSING_CODES       = REASONS_FOR_CLOSING_HASH.keys
  DASHBOARD_STATUSES              = ["'#{PROCESSING}'", "'#{PROCESSED}'", "'#{CONSIGNMENTS_CREATED}'"].join(',')
  DASHBOARD_STATUS_ARRAY          = [PROCESSING, PROCESSED, CONSIGNMENTS_CREATED]
  BOOKING_DASHBOARD_STATUSES      = ["'#{PROCESSING}'", "'#{PROCESSED}'"].join(',')

  belongs_to  :requester,                 :class_name => 'Company'
  belongs_to  :mediator,                  :class_name => 'Company'
  belongs_to  :origin_facility,           :class_name => 'Facility'
  belongs_to  :destination_facility,      :class_name => 'Facility'
  belongs_to  :creator_shipper_facility,  :class_name => 'Facility'
  belongs_to  :o_city,                    :class_name => 'City'
  belongs_to  :d_city,                    :class_name => 'City'
  belongs_to  :origin_coordinate,         :class_name => 'Coordinate'
  belongs_to  :destination_coordinate,    :class_name => 'Coordinate'
  belongs_to  :creator_shipper_facility,  :class_name => 'Facility'
  belongs_to  :consignor_user,            :class_name => 'User'
  belongs_to  :consignee_user,            :class_name => 'User'
  belongs_to  :consignor_company,         :class_name => 'Company'
  belongs_to  :consignee_company,         :class_name => 'Company'
  belongs_to  :truck_category
  belongs_to  :service_option
  belongs_to  :vehicle_availability
  has_many    :consignment_contents,      :foreign_key=> 'request_id',  :dependent => :destroy
  has_many    :events,                    :as         => :eventable,    :dependent => :destroy
  # has_many    :message_details,           :as         => :messageable,  :dependent => :destroy, :include => [{:received_messages => :recipient}, {:sent_message => :sender}]
  has_many :message_details, as: :messageable, dependent: :destroy
  MessageDetail.includes(received_messages: :recipient, sent_message: :sender)
  has_many    :attachments,               :as         => :attachable,   :dependent => :destroy, :class_name => '::Attachment'
  has_many    :contracts ,                :foreign_key => 'request_id', :dependent => :destroy
  has_many    :booked_responses, -> { where({ is_booked: true })}, class_name: 'QuoteServiceProviderResponse', foreign_key: 'request_id'
  has_many    :market_vehicle_auths, :dependent => :destroy
  has_many  :ct_tasks, class_name: "Ct::Task", as: :trackable, dependent: :destroy
  has_many  :holds, as: :entityable, dependent: :destroy

  accepts_nested_attributes_for :origin_facility
  accepts_nested_attributes_for :destination_facility
  accepts_nested_attributes_for :consignor_user
  accepts_nested_attributes_for :consignee_user
  accepts_nested_attributes_for :consignment_contents, :allow_destroy => true,
                                :reject_if => proc { |attrs| dup = attrs.clone; dup.delete('skip_unit_validation');
                                                     dup.delete('unit_type'); dup.delete('dimensional_uom'); dup.all? { |k, v| v.blank?}}

  before_validation             :set_before_validation_on_create_attributes, :on => :create
  before_validation             :sanitize_phone_numbers
  before_save                   :set_number_of_pieces
  before_update                 :recompute_weight_if_required
  before_create                 :initialize_permissions
  after_create                  :set_original_request_id_in_consignment_contents
  after_create                  :initialize_responses


  validate                      :valid_consignor_and_consignee_companies_should_be_present, :if =>  Proc.new { |q| q.new_record? || q.consignor_company_id_changed? || q.consignee_company_id_changed? }
  validates_presence_of         :current_user, :if =>  Proc.new { |q| q.new_record? }
  #validates_presence_of        :origin_facility_id, :consignor_company_id, :if => Proc.new { |q| !q.procurement_request? && q.is_initiated_by_service_provider? }
  validates_presence_of         :truck_category_id, :on => :create, :if => Proc.new { |q| q.is_ftl?},
                                :message => '^This truck combination is not serviced'
  validates_inclusion_of        :truck_size_id, :in => TruckSize.all_ids, :if => Proc.new { |q| q.is_ftl?}, :on => :create
  validates_inclusion_of        :truck_type_id, :in => TruckType.all_ids, :if => Proc.new { |q| q.is_ftl?}, :on => :create
  validates_numericality_of     :number_of_trucks_required, :greater_than => 0, 
                                :if => Proc.new { |q| q.is_ftl?}, :message => "^Number of trucks must be specified"
  validates_presence_of         :origin_input,      :on => :create, :message => '^Consignor city, state must be provided'
  validates_presence_of         :destination_input, :on => :create, :message => '^Consignee city, state must be provided', :unless => Proc.new { |q| q.quote? && q.is_service_provider_created_request.present? }
  #validates_presence_of         :consignment_contents, :if => Proc.new { |q| !q.procurement_request? && !q.is_ftl?}
  #validates_presence_of         :consignment_contents, :on => :create, :if => Proc.new { |q| !q.procurement_request? && q.is_ftl?} # don't validate for old records
  validates_presence_of         :consignment_contents, :on => :create, :if => Proc.new { |q| !q.procurement_request? && !(q.respond_to?(:pickup_request_only?) && q.pickup_request_only?)}, :message => "^Contents can't be blank"
  validates_inclusion_of        :mode, :in => MODE
  validates_inclusion_of        :weight_measure, :in => ROAD_WEIGHT_MEASURES
  #validates_inclusion_of        :reason_for_closing, :in => REASONS_FOR_CLOSING, :if => Proc.new { |q| q.is_canceled?} # reason_for_closing returns string
  validate                      :validate_close_reason, :if => Proc.new { |q| q.is_canceled? && q.status_changed? }
  validates_numericality_of     :weight, :if => Proc.new {|q| q.weight_measure == KGS },
                                :message => '^Weight must be entered'
  validates_numericality_of     :weight, :greater_than => 0, :if => Proc.new { |q| (q.respond_to?(:pickup_request_only?) && q.pickup_request_only?)}, :on => :create
  validates_inclusion_of        :status, :in => [PROCESSING, PROCESSED, CANCELED, CONSIGNMENTS_CREATED, CLOSED, CONSOLIDATED]

  extend_properties_with        :rating_extended_properties, default: {detention_days: 0}, participants: Proc.new{|_to| _to.try(:participants) }
  extend_properties_with        :request_extended_properties, default: {response_can_be_booked: true}, participants: Proc.new{|_to| _to.try(:participants) }



  attr_accessor                 :current_user

  attr_accessor :attr_origin_address_line1,
                :attr_origin_address_line2,
                :attr_destination_address_line1,
                :attr_destination_address_line2,
                :attr_origin_address_line3,
                :attr_destination_address_line3,
                :attr_origin_state,
                :attr_origin_pin,
                :attr_destination_state,
                :attr_destination_pin,
                :consignor_country_code,
                :consignee_country_code,
                :addnl_country_code,
                :can_request_create_responses

  # attr_protected :created_at #Hack so that rest of the parameters will be mass assigned. TODO: unsafe
  # #=============================================#
  # acts_as_xapian :texts =>   [:origin_input, :destination_input, :id_to_s, :requester_name ,
  #                            :consignor_company_name, :consignee_company_name,
  #                            :invoice_number, :readable_status, :reference_number,
  #                            :consignment_contents_text],
  #                :terms =>   [
  #                            [:consignor_company_id_to_s, "S", "sender"],
  #                             [:consignee_company_id_to_s, "R", "recipient"],
  #                             [:service_provider_id_to_s, "T", "service_provider"],
  #                             [:is_booked_status, "B", "booked_status"],
  #                             [:pickup_branch_id_to_s, "E", "pickup_branch"],
  #                             [:delivery_branch_id_to_s, "D", "delivery_branch"],
  #                             [:mediator_id_to_s, "J", "mediator"]
  #                             ]
  #=============================================#
  def shipper_id;     @shipper_id ||= self.requester_id;end
  def shipper_id=(v); self.requester_id = v ;           end
  def shipper;        @shipper ||= self.requester;      end

  [:shipper_id, :consignor_company_id, :consignee_company_id, :mediator_id].each do |s|
    define_method("#{s}_to_s") { send(s).to_s }
  end

  def pickup_branch_id_to_s
    booked_response.try(:serving_facility_id).to_s
  end

  def delivery_branch_id_to_s
    booked_response.try(:delivery_facility_id).to_s
  end

  def external_reference_number
    invoice_number
  end

  def external_reference_number=(value)
    self.invoice_number=value
  end

  def procurement_request?
    @is_procurement_request ||= self.is_a?(Quote) && requestable_id.present?
  end

  def quote?
    @is_quote ||= self.is_a?(Quote) && requestable_id.blank?
  end

  def proposal_request?
    @is_proposal_request ||= self.is_a?(ProposalRequest)
  end

  def valid_responses
    responses.reject { |r| r.status == Response::CANCELED || r.status == Response::REFINED }
  end

  def is_like_ftl?
    @is_like_ftl ||= (is_ftl? || chargable_weight_in_kgs >= PART_LOAD_CONSIGNMENT_WEIGHT_IN_KGS)
  end

  def initiated_by?(company_id)
    customer_ids.include?(company_id) || mediator_id == company_id || permissioned_mediator_id == company_id
  end

  def received_by?(company_id)
    all_service_provider_ids.include?(company_id)
  end

  def requester_name
    [requester.try(:name), request_creator.try(:name)].join(',')
  end

  def requester_code
    requester.try(:code)
  end

  def request_creator
    creator || current_user
  end

  def consignment_contents_text
    consignment_contents.map { |c| c.description }.join(",")
  end

  def service_provider_id_to_s
    booked_with_service_provider_id.try(:to_s).presence || (is_service_provider_created_request && responses.try(:first).try(:service_provider_id).try(:to_s).presence || request_creator.try(:company_id).try(:to_s).presence)
  end

  def id_to_s
    self.id.to_s
  end

  def truck_details
    @truck_details ||= is_ftl? ? "#{number_of_trucks_required} x #{truck_category.try(:name)}" : ''
  end

  def is_initiated_by_service_provider?
    request_creator.employed_by.is_a?(ServiceProvider)
  end

  def service_type
    if is_road?
      "Road " + (is_ftl? ? "(Truck Load)" : "(Partial Load)")
    end
  end

  def is_road?
    mode == ROAD
  end

  def is_closed?
    status == CLOSED
  end

  def is_canceled?
    status == CANCELED
  end

  def created?
    status == PROCESSING || status == PROCESSED
  end

  def consolidated?
    status == CONSOLIDATED
  end

  def is_closed_or_canceled?
    is_closed? || is_canceled?
  end

  def is_booked_status
    is_booked? ? "booked" : "not_booked"
  end

  def weight
    if (self.respond_to?(:pickup_request_only?) && self.pickup_request_only?) && super.nil?
       errors.add(:base, "Weight must be entered.") unless errors.full_messages.include? "Weight must be entered."
    end

    wt = super
    wt.nil? ? 0 : wt
  end

  ROAD_WEIGHT_MEASURES.each do |to_measure|
    define_method("weight_in_#{to_measure.downcase}") {
      TranstechHelper.convert_weight(weight_measure, weight, to_measure)
    }

    define_method("contents_weight_in_#{to_measure.downcase}") {
      consignment_contents.map do |c|
        TranstechHelper.convert_weight(c.unit_weight_measure, c.units.to_f * c.unit_weight.to_f, to_measure) if c.units.present? && c.unit_weight.present?
      end.compact.sum.to_f
    }

    define_method("chargable_weight_in_#{to_measure.downcase}") { |in_weight_per_cft = nil|
      TranstechHelper.convert_weight(chargable_measure, chargable_weight, to_measure)
    }
  end

  def line_item_unit_type
    types  = consignment_contents.map { |c| c.unit_type }.uniq
    type   = types.size == 1 ? types.first : Lr::ITEMS
  end

  def product_category_ids
    if @product_category_ids.nil?
      product_ids = consignment_contents.map { |cc| cc.product_id }.select { |product_id| product_id.present? }
      @product_category_ids = Product.where(:id => product_ids).select { |p| p && p.product_category_id }.map{ |p| p.product_category_id }.uniq.sort.reverse
      @product_category_ids << nil # enter nil that is default as last element
    end
    @product_category_ids
  end

  def number_of_packages_for(product_category_id)
    if product_category_id.blank?
      number_of_packages
    else
      consignment_contents.select { |cc| cc.product_category_id == product_category_id }.inject(0) { |sum, cc| sum + cc.units }
    end
  end

  def contents_for(product_category_id)
    consigment_contents.select { |cc| cc.product_category_id == product_category_id }
  end

  def contents
    consignment_contents
  end

  def lowest_base_unit_charge(service_provider_id=nil)
    if service_provider_id.present?
      selected_responses = responses.select { |response| response.service_provider_id == service_provider_id }
    else
      selected_responses = responses
    end
    lowest_base_unit_charge_in(selected_responses)
  end

  def lowest_base_unit_charge_in(selected_responses)
    selected_responses = responses if selected_responses.blank?
    unit_charges = selected_responses.map { |response| response.base_unit_charge }.select { |c| c.present? }
    unit_charges.inject { |lowest, c| lowest > c ? c : lowest }
  end

  #only for migration
  def migrate_permissions
    add_participant(requester_id, ANY_FACILITY, MANAGE, COMPANY_REQUESTER)
    self.permissions.map { |p| p.save! }
  end

  # def initialize_permissions
  #   of = Facility.find_by_id(origin_facility_id)
  #   if of.present? && (!procurement_request? || of.company.try(:can_manage_procurements))
  #     add_participant(of.company_id, origin_facility_id, MANAGE, COMPANY_CONSIGNOR, FACILITY_ORIGIN)
  #   end
  #   df = Facility.find_by_id(destination_facility_id)
  #   if df.present? && (!procurement_request? || df.company.try(:can_manage_procurements))
  #     add_participant(df.company_id, destination_facility_id, MANAGE, COMPANY_CONSIGNEE, FACILITY_DESTINATION)
  #   end
  #   # If origin and destination facilites are not present, then it is created by a shipper. 
  #   #So request_creator permission would take care of it
  #   add_participant(request_creator.employed_by_id, request_creator.facility.id, MANAGE, COMPANY_CREATOR, FACILITY_CREATED) if request_creator.present?
  #   add_participant(requester_id, ANY_FACILITY, MANAGE, COMPANY_REQUESTER)
    
  #   if !procurement_request? && ShipxCustomer.shipx_customer?(requester_id)
  #     r_of_id, r_df_id = serving_facilities_for(requester, nil)
  #     add_participant(requester_id, r_of_id, MANAGE, COMPANY_REQUESTER, FACILITY_ORIGIN) if r_of_id.present?
  #     add_participant(requester_id, r_df_id, MANAGE, COMPANY_REQUESTER, FACILITY_DESTINATION) if r_df_id.present?
  #   end
  # end

  def initialize_permissions
    # Log when we start the initialization process
    Rails.logger.debug "Initializing permissions for origin_facility_id: #{origin_facility_id}, destination_facility_id: #{destination_facility_id}, requester_id: #{requester_id}"
  
    # Find the origin facility and log the outcome
    of = Facility.find_by_id(origin_facility_id)
    Rails.logger.debug "Found origin facility: #{of.present? ? of.name : 'Not Found'} (ID: #{origin_facility_id})"
  
    if of.present? && (!procurement_request? || of.company.try(:can_manage_procurements))
      Rails.logger.debug "Adding origin facility participant for company_id: #{of.company_id}, facility_id: #{origin_facility_id}"
      add_participant(of.company_id, origin_facility_id, MANAGE, COMPANY_CONSIGNOR, FACILITY_ORIGIN)
    else
      Rails.logger.debug "Origin facility not added to participants. Procurement request? #{procurement_request?}, Can manage procurements? #{of.company.try(:can_manage_procurements)}"
    end
  
    # Find the destination facility and log the outcome
    df = Facility.find_by_id(destination_facility_id)
    Rails.logger.debug "Found destination facility: #{df.present? ? df.name : 'Not Found'} (ID: #{destination_facility_id})"
  
    if df.present? && (!procurement_request? || df.company.try(:can_manage_procurements))
      Rails.logger.debug "Adding destination facility participant for company_id: #{df.company_id}, facility_id: #{destination_facility_id}"
      add_participant(df.company_id, destination_facility_id, MANAGE, COMPANY_CONSIGNEE, FACILITY_DESTINATION)
    else
      Rails.logger.debug "Destination facility not added to participants. Procurement request? #{procurement_request?}, Can manage procurements? #{df.company.try(:can_manage_procurements)}"
    end
  
    # Log if the origin and destination facilities are missing, and add participant for request creator
    if !of.present? || !df.present?
      Rails.logger.debug "Adding participant for request creator: #{request_creator.present? ? request_creator.name : 'Not Found'}"
      add_participant(request_creator.employed_by_id, request_creator.facility.id, MANAGE, COMPANY_CREATOR, FACILITY_CREATED) if request_creator.present?
    else
      Rails.logger.debug "Origin and destination facilities are present, no need to add request creator participant"
    end
  
    # Log the addition of the requester participant
    Rails.logger.debug "Adding participant for requester_id: #{requester_id}, facility_id: ANY_FACILITY"
    add_participant(requester_id, ANY_FACILITY, MANAGE, COMPANY_REQUESTER)
  
    # Log ShipxCustomer handling
    if !procurement_request? && ShipxCustomer.shipx_customer?(requester_id)
      Rails.logger.debug "Requester is a Shipx customer, handling serving facilities"
      r_of_id, r_df_id = serving_facilities_for(requester, nil)
  
      # Log and add participants for Shipx customer
      if r_of_id.present?
        Rails.logger.debug "Adding Shipx customer origin facility participant for requester_id: #{requester_id}, origin_facility_id: #{r_of_id}"
        add_participant(requester_id, r_of_id, MANAGE, COMPANY_REQUESTER, FACILITY_ORIGIN)
      else
        Rails.logger.debug "No Shipx customer origin facility found for requester_id: #{requester_id}"
      end
  
      if r_df_id.present?
        Rails.logger.debug "Adding Shipx customer destination facility participant for requester_id: #{requester_id}, destination_facility_id: #{r_df_id}"
        add_participant(requester_id, r_df_id, MANAGE, COMPANY_REQUESTER, FACILITY_DESTINATION)
      else
        Rails.logger.debug "No Shipx customer destination facility found for requester_id: #{requester_id}"
      end
    else
      Rails.logger.debug "Requester is not a Shipx customer or procurement request, skipping Shipx handling"
    end
  
    # Log end of method
    Rails.logger.debug "Finished initializing permissions"
  end
  

  def initialize_mediator_permissions_if_required
    if mediator.present?
      mediator_serving_facility_id, mediator_delivery_facility_id = serving_facilities_for(mediator, nil)

     if mediator_serving_facility_id.present?
       add_participant(mediator_id, mediator_serving_facility_id, MANAGE, COMPANY_MEDIATOR, FACILITY_ORIGIN)
     end
     if mediator_delivery_facility_id.present?
       add_participant(mediator_id, mediator_delivery_facility_id, MANAGE, COMPANY_MEDIATOR, FACILITY_DESTINATION)
     end
     if mediator_serving_facility_id.blank? && mediator_delivery_facility_id.blank?
       add_participant(mediator_id, ANY_FACILITY, MANAGE, COMPANY_MEDIATOR)
     end
    end
  end

  def initialize_responses
    unless is_a?(ProposalRequest) and !self.proposal_request_header.autogenerate_transporters
      synchronous_initialize_responses
    end
  end

  # relation with responses is child class responsibility..
  def responses 
    raise Exception.new("Method not implemented")
  end

  def readable_status 
    raise Exception.new("Method not implemented")
  end

  def destination_facility_category_id
    destination_facility.present? ? destination_facility.facility_category_id : nil
  end

  def origin_facility_category_id
    origin_facility.present? ? origin_facility.facility_category_id : nil
  end

  def manage_by_facility_id
    booked_response.try(:serving_facility_id).presence || booked_response.service_provider.primary_facility_id
  end

  def summary
    prefix = "#{origin_input} "
    suffix = " #{destination_input}"
    if is_ftl?
      suffix += " / #{truck_details}"
    end
    if self.is_a?(ProposalRequest)
      suffix += " (Round-trip)" if self.is_roundtrip
    end
    [prefix, suffix].safe_join_for_html("&raquo;")
  end

  def self.formatted_date2(date, with_time=false)
    if date.present?
      if date.is_a?(String)
        date
      else
        date = date.in_time_zone if date.is_a?(DateTime) || date.is_a?(Time)
        with_time ? date.strftime('%B %d, %Y %I:%M %p') : date.strftime('%B %d, %Y')
      end
    else
      ''
    end
  end

  def reference_number
    if @reference_number.nil?
      if new_record?
        @reference_number = ''
      else
        @reference_number = self.is_a?(ProposalRequest) ? "RFP#{id}" : procurement_request? ? "PR#{id}" : pickup_request_number
      end
    end
    @reference_number
  end

  alias :number :reference_number

  def is_customer?(company_id)
    customer_ids.include?(company_id)
  end

  def chargable_units
    chargable_weight
  end

  def chargable_weight
    weight > volumetric_weight ? weight : volumetric_weight
  end

  def volumetric_weight
    0.0
  end

  
  def chargable_measure
    weight_measure
  end

  def per_page
    10
  end

  def is_full_load?
    is_full_load
  end
  alias :is_ftl? :is_full_load?

  def is_ltl?
    !is_ftl?
  end

  def is_partial_load?
    !is_full_load
  end
  alias is_partial_load is_partial_load?

  def new_response_entered?
    new_response_entered_flag
  end

  def active?
    status == PROCESSING || status == PROCESSED
  end

  def transaction_date
    if proposal_request?
      rfp_start_date || created_at || Time.current
    else
      ready_for_pickup_at || created_at || Time.current
    end
  end

  def serving_service_providers
    self.responses.map { |r| r.service_provider_id } 
  end

  def all_facilities(current_company_id=nil)
    if @all_facilities.blank?
      f_ids = [origin_facility_id, destination_facility_id]
      response_from_company = booked_response(current_company_id)
      if is_booked? && response_from_company.present?
          f_ids.push(response_from_company.serving_facility_id)
          f_ids.push(response_from_company.delivery_facility_id)
      end
      f_ids = f_ids.reject(&:nil?).uniq
      @all_facilities = Facility.where(:id => f_ids).all
    end
    @all_facilities
  end

  def all_message_details_for(current_company)
    if current_company.present?
      message_details.select { |m| m.visible_to?(current_company.id) }
    else
      []
    end
  end

  def self.reason_for_closing_list(company_id)
      CategoryCode.list_for(REASON_FOR_CANCEL_REQUEST , true, company_id)
  end

  def self.close_reason_other(company_id)
    code = CategoryCode.where(name: "Other", category:"ReasonForCancelRequest", company_id: company_id).last.try(:id)
    code = CategoryCode.where(name: "Other", category:"ReasonForCancelRequest", company_id: nil).last.try(:id) if code.blank?
    code
  end

  def reason_for_closing
      code = read_attribute(:reason_for_closing)
      self.reason_for_closing_text.presence || REASONS_FOR_CLOSING_HASH[code]
  end

  def validate_close_reason
    errors.add(:base, "Invalid Reason for Cancelling") if Request.reason_for_closing_list(shipx_customer.id).detect{|_rec| _rec.last == read_attribute(:reason_for_closing)}.blank?
  end

  # TODO extract using regex
  def pickup_area_name
   if pickup_area.present?
    arr = pickup_area.split(" ")
    arr.delete(arr.last) if  /\[\d{6}\]/.match(arr.last).present?
    arr.join(" ")
   end
  end

  # TODO better way of extracting pincodes
  def pickup_pincode
    if pickup_area.present?
      ret = nil
      arr = pickup_area.split(" ")

      if /\[.+\]/.match(arr.last).present?
        pin = arr.last.gsub(/[\[\]]/, '').strip
        ret = PinCode.where(code: pin).first.try(:code)
      end

      if ret.blank?
       pin = pickup_area.gsub(' ', '')
       ret = PinCode.where(code: pin).first.try(:code)
      end
    end
      ret.presence || ""
  end

  # TODO extract using regex
  def delivery_area_name
    if delivery_area.present?
      arr = delivery_area.split(" ")
      arr.delete(arr.last) if /\[\d{6}\]/.match(arr.last).present?
      arr.join(" ")
    end
  end

  # TODO better way of extracting pincodes
  def delivery_pincode
    if delivery_area.present?
      ret = nil
      arr = delivery_area.split(" ")

      if /\[.+\]/.match(arr.last).present?
        pin = arr.last.gsub(/[\[\]]/, '').strip
        ret = PinCode.where(code: pin).first.try(:code)
      end

      if ret.blank?
       pin = delivery_area.gsub(' ', '')
       ret = PinCode.where(code: pin).first.try(:code)
      end
    end
      ret.presence || ""
  end

=begin
  def instructions= (value)
    value.gsub("\n", "<br />") if value.present?
  end

  def additional_notes= (value)
    value.gsub!("\n", "<br />") if value.present?
    super
  end
=end

  # TODO Not a good way, might generate race conditions.
  def find_current_option_number
    self.responses.count(:conditions => "status = 'responded'")
  end

  def origin_full_name
    origin_facility.present? ? origin_facility.company_and_city_name : origin
  end

  def destination_full_name
    destination_facility.present? ? destination_facility.company_and_city_name : destination
  end

  def origin
    set_origin_accessors if @origin.blank?
    @origin
  end

  def destination
    set_destination_accessors if @destination.blank?
    @destination
  end

  def origin_city
    set_origin_accessors if @origin_city.blank?
    @origin_city
  end

  def destination_city
    set_destination_accessors if @destination_city.blank?
    @destination_city
  end

  def origin_state
    set_origin_accessors if @origin_state.blank?
    @origin_state
  end

  def destination_state
    set_destination_accessors if @destination_state.blank?
    @destination_state
  end

  def origin_latlng
    origin_coordinate.try(:latlng)
  end

  def destination_latlng
    destination_coordinate.try(:latlng)
  end

  def arc
    if @arc.blank?
      set_origin_and_destination_coordinate_and_save if origin_coordinate.blank? || destination_coordinate.blank?
      @arc =  (origin_coordinate.present? && destination_coordinate.present?) ?
              ShipX::GeoArc.new(origin_coordinate.geo_vector, destination_coordinate.geo_vector) : nil
    end
    @arc
  end

  def distance
    if @actual_or_arc_distance.blank?
      d = read_attribute(:distance).to_f
      @actual_or_arc_distance = d > 0 ? d : (arc.present? ? arc.length : 0)
    end
    @actual_or_arc_distance
  end

  def geoarc_distance
    distance
  end

  def facility_pair_distance
    nil
  end

  def google_api_distance
    nil
  end

  def distance_ran
    nil
  end

  def actual_distance
    read_attribute(:distance)
  end

  def distance_with_no_precision
    if @distance_with_no_precision.blank?
      d = distance
      @distance_with_no_precision = d.present? ? d.round : 0
    end
    @distance_with_no_precision
  end

  def can_cancel?
    !is_closed_or_canceled?
  end

  def cancel(params)
    cancelled = false
    if can_cancel?
      Request.transaction do
        params[:status] = Request::CANCELED
        ref_num = invoice_number
        if ref_num.present?
          text = params.delete(:reason_for_closing_additional_text)
          hash = {:invoice_number => nil, :reason_for_closing_additional_text => "#{text}|invoice_number: #{ref_num}"}
          params.merge!(hash)
        end
        Response.where(:request_id => self.id).update_all(:status => Response::CANCELED)
        self.update_attributes!(params)
        build_cancelation_event
        cancelled = true
      end
    end
    cancelled
  end

  def book(response)
    return false if response.blank?
    booked_id = booked_responses.detect { |r| r.id  == response.id }.try(:id)
    if booked_id == response.id
      true
    elsif is_booked
      raise ShipxException.new("Bookings are closed for this Request", "QuoteDoubleBookingException")
    else
      Request.transaction do
        response.update_attributes!(:is_booked => true)
        ExtensionManager.call_extension(:after_request_booking, participants, self) if self.is_a?(Quote) 
        response.send_later(:get_and_assign_service_lane) if quote?
        return true if can_book_with_multiple_service_providers?
        close_booking
        build_booking_event
        save! # to save booking event
        booked_responses.reload
      end
    end
  end

  def request_booked_date
    events.where(event_type: Event::BOOKED).last.try(:occurred_at)
  end

  def reject_booked_response(reason_for_reject, reason_for_reject_additional_text=nil)
    raise ShipxException.new("Invoice is submitted for LR/Challan, cannot undo booking", self) if respond_to?(:transport_orders) && transport_orders.map(&:invoice).compact.detect(&:uneditable?).present?

    if is_booked && (lrs.blank? || procurement_request?)
      Quote.transaction do
        flag = true
        current_booked_response = booked_service_provider_response
        if current_booked_response.present?
          flag = current_booked_response.update_attributes!(:status => Response::REJECTED, :is_booked => false, 
                                                            :reason_for_reject => reason_for_reject,
                                                            :reason_for_reject_additional_text => reason_for_reject_additional_text
                                                           )
          if procurement_request?
            transport_orders.select { |to| to.response_id == current_booked_response.id }.map(&:destroy)
            remove_vehicle
            market_vehicle_auths.select { |mva| mva.request_id == self.id }.map(&:destroy)
          end
        end
        self.is_booked = false
        flag = flag && self.save!

        return flag
      end
    end
    false
  end

  def remove_vehicle
    requestable.update_attributes(vehicle_number: nil) if requestable.is_a?(Manifest)
    requestable.update_attributes!(vehicle_id: nil) if requestable.is_a?(Lr)
  end

  def can_book_with_multiple_service_providers?
    false
  end

  def close_booking
    !is_booked? && Request.transaction { self.update_attributes!(:is_booked => true) }
  end

  def booked_response(service_provider_id = nil)
    booked_responses.detect { |r| (service_provider_id.nil? || r.service_provider_id == service_provider_id) }
  end

  def booked_with_service_provider_ids
    booked_responses.map { |response| response.service_provider_id  }.uniq
  end

  def booked_with_service_provider_id
    booked_response.try(:service_provider_id)
  end

  def booked_with_service_provider
    br = booked_response
    br ? br.service_provider : nil
  end

  def is_booked?
    is_booked == true
  end

  def service
    if @service.nil?
      if service_option.present?
        @service = service_option.service
      else
        @service = is_ftl? ? Service.ftl_service : Service.partial_load_service
      end
    end
    @service
  end

  def event_location_facility_list(user, event_type=nil)
    f_array = [origin_facility, destination_facility].compact.map { |f| [f.full_name, f.id] }
    (user.try(:facility_list).to_a + f_array).uniq
  end

  def is_not_created_by_shipper?
    if @is_not_created_by_shipper.blank?
      c = creator
      @is_not_created_by_shipper = c ? c.employed_by != requester : false
    end
    @is_not_created_by_shipper
  end

  def initialize_responses_offline
    self.send_later :synchronous_initialize_responses
  end

  #def mediate_services(customer, from_service_provider_id_list, service_provider_facility_hash={}, mediator_chain=[])
  def mediate_services(customer, mediator_chain=[])
    allowed_mediators = customer.mediators #.select { |m| service_provider_facility_hash[m.id].present? }
    allowed_mediator_ids = allowed_mediators.map { |m| m.id }
    customer.valid_vendors_for_procure_wth_vendor_subscription(self).each do |service_provider|
      #next unless service_provider.eligible?(self, customer)
      next if service_provider.shipx_customer? && exclude_shipx_customer_responses?
      if allowed_mediator_ids.include?(service_provider.id)
        mediator_chain.push(service_provider)
        mediate_services(service_provider, mediator_chain)
        mediator_chain.pop
      else
        serving_facility_id, delivery_facility_id = serving_facilities_for(service_provider, nil)
        mediator = mediator_chain.first
        response = responses.build(:service_provider => service_provider,
                        :serving_facility_id => serving_facility_id,
                        :delivery_facility_id => delivery_facility_id,
                        :is_full_load_response => is_full_load,
                        :number_of_trucks_suggested => number_of_trucks_required,
                        :type_of_truck => is_full_load ? self.truck_category.name.to_s : nil,
                        :mediator => mediator
                                   )
        response.status = "under_review" if (response.is_a?(ProposalResponse) && response.request.proposal_request_header.review_before_sending) || (requestable.is_a?(Quote) && requestable.load_tendering_request?)

        #permission_bits = (self.is_a?(Quote) && requestable.is_a?(Quote) && requestable.load_tendering_request?) ? MANAGE : READ
        add_participant(service_provider.id, ANY_FACILITY, MANAGE, COMPANY_SERVICE_PROVIDER)

        if mediator.present?
          #possible_mediator_serving_facilities = service_provider_facility_hash[mediator.id]

          add_participant(mediator.id, ANY_FACILITY, READ, COMPANY_MEDIATOR)
          response.mediator_id = mediator.id  #this will auto-set permssions through a response callback
        end
      end
    end
  end


  def synchronous_initialize_responses
    begin
      start_time = Time.current

      if creator_company_is_a_mediator?
        initiating_mediator = request_creator.employed_by
      else
        initiating_mediator = nil
      end


      set_origin_and_destination_coordinate_and_save if origin_coordinate.blank? || destination_coordinate.blank?

      if origin_coordinate.present? && origin_coordinate.lat.present? &&
         destination_coordinate.present? && destination_coordinate.lat.present?

        #max_distance = ShipX::Constants::MAX_ALLOWED_DISTANCE_TO_LOAD_STOP_FROM_NEAREST_FACILITY
        #max_distance = 500 # Abhinav
        #facilities = Facility.neighbourhood_facilities({:coordinate => origin_coordinate, :max_distance => max_distance, :company_type => ServiceProvider.to_s})

        #company_id_list = facilities.map { |f| f.company_id }.uniq
        #facility_hash = {}
        #company_id_list.each { |company_id| facility_hash[company_id] = [] }
        #facilities.each  { |f| facility_hash[f.company_id].push(f) }

        logger.info "####### Request #{id} start"
        Request.transaction do
          mediator_list = []
          if initiating_mediator.present?
            mediator_list.push(initiating_mediator)
            customer = initiating_mediator
          else
            customer = requester
          end

          mediate_services(customer, mediator_list)

          mediator_ids = responses.map { |r| r.mediator_id }.uniq
          if mediator_ids.present? && mediator_ids.size == 1 && !mediator_ids.include?(nil)
            # Now I am mixing responses with permissions, will have to take care of this special case
            # This may be called by reprocure method also, therefore remove permissions and add again if required
            self.mediator_id = mediator_ids.first
            if mediator_id_changed?
              if mediator_id_was.present?
                remove_participant(mediator_id_was, ANY_FACILITY, MANAGE, COMPANY_MEDIATOR)
              end
              initialize_mediator_permissions_if_required
            end
          end

          change_status

          # confirm it (book it) if only 1 service provider was selected
         if self.is_a?(Quote) && requestable_original_shipper.try(:auto_book_against_dedicated_ba?) && self.book_against_dedicated_ba_if_required.present?

         elsif self.is_a?(Quote) && requester.should_auto_book_requests && responses.size == 1 && !self.load_tendering_procurement_request? && (!self.requestable.is_a?(Quote) || self.requestable.is_booked?)
            r = responses.first
            r.is_booked                   = true
            r.is_full_load_response       = self.is_full_load
            r.number_of_trucks_suggested  = self.number_of_trucks_required
            r.option_number               = 1
            r.type_of_truck               = self.truck_category.name if is_ftl?
            self.is_booked                = true
            if events.find_by_event_type(Event::BOOKED).blank?
              e = build_booking_event
              e.creator_id = creator_id if e.present?
            end
            save!
            ExtensionManager.call_extension(:after_request_booking, participants, self) if self.is_a?(Quote)
          else
            build_creation_event
            save!
            responses.map { |r| r.try(:compute_rate_offline) } if rate_responses?
          end
        end

      else
        logger.info "######### Origin Destination coordinate not set properly for Request #{self.id}, skipping.."
      end
    ensure
      end_time = Time.current
      logger.debug "initialize_responses -" + (end_time - start_time).to_s
      logger.info "####### Request #{id} end"
    end
  end

  def change_status
    if status.blank? || status == PROCESSING
      self.status = PROCESSED
    end
    self.expires_at = created_at + 1.day if self.expires_at.blank?
  end


  # To be called when approving shipper as well, from Shipper model 
  # This is the reason it's not protected
  def initialize_and_process_responses
    #TODO: Audit is not working
    Thread.current[:audited_user] = request_creator
    #Audit.as_user(request_creator) do
      out = synchronous_initialize_responses
    #end
    Thread.current[:audited_user] = nil
    out
  end

  alias :initialize_and_process_quote_responses :initialize_and_process_responses
  def events_count
    events.size 
  end

  def can_be_reprocured?
    status != PROCESSING && !is_booked &&
      responses.all? { |r| (r.rating_rule_id.blank? && (r.initialized? || r.disabled? || (r.request.is_a?(Quote) && r.request.load_tendering_procurement_request? && r.under_review?))) || r.rating_rule_id.present? }
  end
  alias destroyable? can_be_reprocured?

  def already_consolidated_with_other_requests?
    status == CONSOLIDATED
  end

  def is_consolidated_request?
    is_consolidated_request
  end

  def prepare_for_booking
    if origin_facility.blank?
      self.build_origin_facility(:city  => origin_city,
                                 :state => origin_state,
                                 :pin   => pickup_pincode)
    else
      self.consignor_company_name = origin_facility.try(:company).try(:name)
      self.consignor_company_id   = origin_facility.company_id if consignor_company_id.blank?
    end
    if destination_facility.blank?
      self.build_destination_facility(:city  => destination_city,
                                      :state => destination_state,
                                      :pin   => delivery_pincode)
    else
      self.consignee_company_name = destination_facility.try(:company).try(:name)
      self.consignee_company_id   = origin_facility.company_id if consignee_company_id.blank?
    end
    self.build_consignor_user if consignor_user_id.blank?
    self.build_consignee_user if consignee_user_id.blank?
  end

  def process_booking_form_and_update(attrs={}, response)
    Request.transaction do
      origin_facility_attrs      = attrs.delete('origin_facility_attributes')
      destination_facility_attrs = attrs.delete('destination_facility_attributes')
      consignor_user_attrs       = attrs.delete('consignor_user_attributes')
      consignee_user_attrs       = attrs.delete('consignee_user_attributes')

      if origin_facility.blank?
        f = find_shipper_facility(origin_facility_attrs)
        attrs.merge!('origin_facility_id' => f.id) if f
      else
        f = origin_facility
      end

      if f.present?
        attrs.merge!('consignor_company_id' => f.company_id) if consignor_company_id.blank?
        c1 = f.company
        attrs.merge!('consignor_company_name' => f.company.try(:name)) if consignor_company_name.blank?
      end

      f = nil
      if destination_facility.blank?
        f = find_shipper_facility(destination_facility_attrs)
        attrs.merge!('destination_facility_id' => f.id) if f
      else
        f = destination_facility
      end

      if f.present?
        attrs.merge!('consignee_company_id' => f.company_id) if consignee_company_id.blank?
        c2 = f.company
        attrs.merge!('consignee_company_name' => f.company.try(:name)) if consignee_company_name.blank?
      end

      if consignor_user.blank?
        u1 = find_or_create_shipper_user(consignor_user_attrs, consignor_company || c1 )
        attrs.merge!('consignor_user_id' => u1.id) if u1 && !u1.new_record?
      end

      if consignee_user.blank?
        u2 = find_or_create_shipper_user(consignee_user_attrs, consignee_company || c2)
        attrs.merge!('consignee_user_id' => u2.id) if u2 && !u2.new_record?
      end

      if attrs['consignor_company_id'].blank? && consignor_company_id.blank?
        #attrs.merge!('consignor_company_id' => shipper_id)
        attrs.merge!('consignor_company_name' => shipper.try(:name))
      end


      if self.is_a?(Quote) && attrs['vehicle_availability_id'].present?
        v = VehicleAvailability.find_by_id(attrs['vehicle_availability_id'])
        v.book! if v.present?
      end

      q = Request.find_by_id(id)
      if q.present?
        q.update_attributes!(attrs)
        q.book(response)
      else
        self.update_attributes(attrs)
        book(response)
      end
    end
  end

  def find_shipper_facility(attrs)
    f = requester.facilities.find_by_name_and_address_line1_and_city(attrs['name'],
                                                        attrs['address_line1'],
                                                        attrs['city'])
    attrs.merge!('is_booking_address' => true) if f.nil?
    f
  end

  def find_or_create_shipper_user(attrs, comp)
    u = User.find_by_email(attrs['email']) if attrs['email'].present?
    u = User.find_by_mobile_number(attrs['mobile_number']) if u.nil? && attrs['mobile_number'].present?
    u = comp.primary_facility.owned_users.create(attrs) if u.blank? && comp.present?
    u
  end

  def create_user(facility, user_attrs)
    facility.users.create(:name => user_attrs[:name],
                          :email => user_attrs[:email],
                          :mobile_number => user_attrs[:mobile_number]
                         )
  end

  def reinitialize_responses_offline
    Request.shipx_transaction do
      self.update_attributes!(:status => PROCESSING)
      self.send_later :reinitialize_responses
    end
  end

  def reinitialize_responses
    response_ids = responses.map { |r| r.id }
    Request.transaction do
      Response.destroy(response_ids)
      self.reload
      initialize_and_process_responses
    end
  end

  def creator_company_is_a_mediator?
    if is_initiated_by_service_provider? && requester_id.present?
      service_provider = request_creator.employed_by
      return service_provider.is_mediator_for?(requester_id)
    end
    return false
  end

  def should_set_ftl_response_template?
    weight_in_tonnes >= 5.0 ? true : false
  end

  def ready_for_pickup_at_or_created_at
    @ready_for_pickup_at_or_created_at ||=  ready_for_pickup_at || created_at
  end

  def to_sms(show_shipper_name=false, for_service_provider=true, with_content_id=false)
    if show_shipper_name
      sms = "Request# " + id.to_s + ": " +
            requester.try(:name) + ": " + (ready_for_pickup_at.present? ? ready_for_pickup_at.try(:strftime, '%b %d') : "" ) + ": " +
            origin_city + (pickup_area.present? ? " (#{pickup_area}) " : " " ) + "to " +
            destination_city + (delivery_area.present? ? " (#{delivery_area})" : "")
      sms = sms + (is_ftl? ? "- " + truck_details + " truck(s)" : "")
      sms + "- " + payment_mode.try(:humanize).to_s
    else
      sms = "Request# " + id.to_s + " " +
            origin_city + (pickup_area.present? ? " (#{pickup_area}) " : " " ) + "to " +
            destination_city + (delivery_area.present? ? " (#{delivery_area})" : "") +
            "- " + weight.to_s + weight_measure
      sms = sms + (is_ftl? ? "- " + truck_details + " truck(s)" : "")
      sms + "- " + payment_mode.try(:humanize).to_s
    end
    sms = sms + ". Please quote" if for_service_provider
    return sms unless with_content_id
    template_id = sms_template_id(show_shipper_name, for_service_provider)
    [sms, template_id]
  end

  def sms_template_id(show_shipper_name=false, for_service_provider=true)
    template = show_shipper_name ? "shipper_quote_default_sms" : "service_provider_quote_default_sms"
    content_id = nil
    if Rails.application.config.sms_content_template_ids.methods.include?(shipx_customer.try(:id).to_s.to_sym)
      content_id = Rails.application.config.sms_content_template_ids.send(shipx_customer.try(:id).to_s).try(:[], template)
    end
    notifier = SMSNotifier.notifier(Company.find_by_id(shipx_customer.try(:id))) if content_id.blank?
    if content_id.blank? && Rails.application.config.sms_content_template_ids.methods.include?(notifier.to_s.to_sym)
      content_id = Rails.application.config.sms_content_template_ids.send(notifier.to_s).try(:[], template)
    end
    if content_id.blank? && Rails.application.config.sms_content_template_ids.methods.include?(:default)
      content_id = Rails.application.config.sms_content_template_ids.send(:default).try(:[], template)
    end
    content_id
  end

  # lets you compare with booked_response
  def responses_for_comparison_by_service_provider(service_provider)
    if is_booked
      r1 = booked_response(service_provider)
      r2 = responses.find_by_service_provider_id(service_provider.id)
      [r1, r2] if r1 && r2
    end
  end

  def destination_facility_category_ids
    [destination_facility_category_id]
  end

  def origin_facility_category_ids
    [origin_facility_category_id]
  end

  def customer_ids
    if @customer_ids.nil?
      if procurement_request?
        @customer_ids = [requester_id]
      else
        @customer_ids = [requester_id, consignor_company_id, consignee_company_id].uniq
      end
    end
    @customer_ids
  end

  def customers
    @customers ||= Company.where(:id => customer_ids).all
  end

  def service_providers
    r = []
    if is_booked
      booked_responses = self.responses.select { |r| r.is_booked == true }
      r = booked_responses
    else
      r = responses
    end
    r.map(&:service_provider).uniq
  end

  def all_service_provider_ids
    @all_service_provider_ids ||= responses.map(&:service_provider_id)
  end

  def all_service_providers
    @all_service_providers ||= Company.where(:id => all_service_provider_ids)
  end

  def customer_facilities(event=nil)
    [origin_facilities, destination_facilities, customers.map(&:primary_facility),
     [event.try(:event_location_facility_for, customers.map(&:id))]]
  end

  def origin_facilities
    if @origin_facilities.nil?
      if procurement_request?
        of = []
      else
        f_id = facility_with_role(requester_id, FACILITY_ORIGIN)
        if f_id.present?
          f = Facility.find_by_id(f_id)
          of = [f, origin_facility]
        else
          of = [origin_facility]
        end
      end
      @original_facilities = of.select { |f| f.present? }.uniq
    end
    @original_facilities
  end

  # may be I should extract this accessor checking, setting and returning business into a method.
  def destination_facilities
    if @destination_facilities.nil?
      if procurement_request?
        df = []
      else
        f_id = facility_with_role(requester_id, FACILITY_DESTINATION)
        if f_id.present?
          f = Facility.find_by_id(f_id)
          df = [f, destination_facility]
        else
          df = [destination_facility]
        end
      end
      @destination_facilities = df.select { |f| f.present? }.uniq
    end
    @destination_facilities
  end


  def service_provider_facilities_for(service_provider, event=nil)
    r = responses.find_by_service_provider_id(service_provider.id) if service_provider.present?
    if r.present?
      [[r.serving_facility], [r.delivery_facility], [service_provider.primary_facility], [event.try(:event_location_facility_for, [service_provider&.id])]]
    else
      [[], [], [], []]
    end
  end

  def service_provider_facilities(event=nil)
    pickup_facilities, delivery_facilities, corporate_facilities, event_facilities = [],[],[],[]
    service_providers.each do |service_provider|
      p, d, c, d = service_provider_facilities_for(service_provider, event)
      pickup_facilities.push    *p
      delivery_facilities.push  *d
      corporate_facilities.push *c
      event_facilities.push *d
    end
    [pickup_facilities, delivery_facilities, corporate_facilities, event_facilities]
  end

  def build_creation_event
    if events.find_by_event_type(Event::CREATED).blank?
      _event = self.events.build(:description => "Request #{reference_number} created",
                                 :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::CREATED).try(:id),
                                 :creator_id => creator_id,
                                 :occurred_at => Time.current - 2.seconds)
      _event.save if _event.val?
    end
  end

  def build_booking_event
    vehicle_number = VehicleAvailability.find_by_id(self.vehicle_availability_id).try(:vehicle_number)
    vehicle_info =  " : vehicle# #{vehicle_number}" if vehicle_number.present?
    self.events.build(:description => "Request #{reference_number} booked #{vehicle_info}",
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::BOOKED).try(:id),
                      :occurred_at => Time.current)
  end

 def build_cancelation_event
    self.events.create!(:description => "Request #{reference_number} canceled (#{self.reason_for_closing}) #{self.reason_for_closing_additional_text}",
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::CANCELED).try(:id),
                      :occurred_at => Time.current)
  end

  def origin_data_for_lane_matching
    return @orig_data_for_lane if @orig_data_for_lane.present?
    if origin_facility.present? 
      @orig_data_for_lane = origin_facility.data_for_lane_matching
    elsif o_city.present?
      @orig_data_for_lane = {:city => o_city.name, :state => o_city.state, :pin => pickup_pincode}
    else
      @orig_data_for_lane = {:city => origin_city, :state => origin_state, :pin=> pickup_pincode}
    end
    @orig_data_for_lane[:lane_id_for_rating] = lane_id_for_rating 
    @orig_data_for_lane
  end

  def destination_data_for_lane_matching
    return @dest_data_for_lane if @dest_data_for_lane.present?
    if destination_facility.present? 
      @dest_data_for_lane = destination_facility.data_for_lane_matching
    elsif d_city.present?
      @dest_data_for_lane = {:city => d_city.name, :state => d_city.state, :pin => delivery_pincode}
    else
      @dest_data_for_lane = {:city => destination_city, :state => destination_state, :pin=> delivery_pincode}
    end
    @dest_data_for_lane[:lane_id_for_rating] = lane_id_for_rating 
    @dest_data_for_lane
  end

  def origin_data_for_lane_matching_for_delivery
    origin_data_for_lane_matching
  end

  def destination_data_for_lane_matching_for_pickup
    destination_data_for_lane_matching
  end

  def shipx_customer
    return request_creator.employed_by if (new_record? || !is_booked? || booked_response.blank?) &&
                                         request_creator.present? &&
                                         request_creator.employed_by.try(:shipx_customer?)
    return @shipx_customer if @shipx_customer.present?
    @shipx_customer = (mediator.try(:shipx_customer?) && mediator) ||
                        (booked_response.try(:service_provider).try(:shipx_customer?) && booked_response.service_provider) ||
                        (shipper.try(:shipx_customer?) && shipper) ||
                        shipper.try(:shipx_customer)
  end

  def lane_id_for_rating
    return requestable.lane_id if procurement_request? && requestable.is_a?(Manifest)
  end

  def recompute_weight_if_required
    unless weight_updated_manually?
      self.weight, self.weight_measure = content_weight_in_default_measure
      self.weight = TranstechHelper.convert_weight(Request::TONNES, truck_weight_limit_in_tonnes, weight_measure) if !self.is_a?(ProposalRequest) && is_ftl? && weight <= 0.0
    end
  end

  def show_requester?
    requester_id.present? && requester_id != consignor_company_id && requester_id != consignee_company_id
  end

  def sms_xml(event=nil)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('is-ftl', rec.is_ftl?) }
      a.push Proc.new { |op, rec| op[:builder].tag!('booked-with-service-provder-name', rec.booked_with_service_provider.try(:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('ready-for-pickup-at', TranstechHelper.notify_date(rec.ready_for_pickup_at)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('payment-mode', payment_mode.try(:humanize)) }
    end
    methods = [:chargable_weight, :destination_full_name, :origin_full_name, :truck_details, :weight_measure, :reference_number, :requester_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_message_xml(event=nil)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('is-ftl', rec.is_ftl?) }
      a.push Proc.new { |op, rec| op[:builder].tag!('booked-with-service-provder-name', rec.booked_with_service_provider.try(:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('ready-for-pickup-at', TranstechHelper.notify_date(rec.ready_for_pickup_at)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('consignment-conetnts-size', consignment_contents.count) }
    end
    methods = [:chargable_weight, :destination_city, :destination_full_name, :origin_city, :origin_full_name, 
                 :number_of_packages, :truck_details, :weight_measure, :reference_number, :requester_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def email_xml(event=nil)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('is-ftl', rec.is_ftl?) }
      a.push Proc.new { |op, rec| op[:builder].tag!('is-proposal-request', rec.is_a?(ProposalRequest)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('booked-with-service-provder-name', rec.booked_with_service_provider.try(:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('ready-for-pickup-at', TranstechHelper.notify_date(rec.ready_for_pickup_at)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('consignment-conetnts-size', consignment_contents.count) }
      a.push Proc.new { |op, rec| op[:builder].tag!('pickup-area', pickup_area) }
      a.push Proc.new { |op, rec| op[:builder].tag!('delivery-area', delivery_area) }
      a.push Proc.new { |op, rec| op[:builder].tag!('created-at', TranstechHelper.notify_date(created_at)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('max-pay-load', truck_category.try(:max_weight).to_f) }
      a.push Proc.new { |op, rec| op[:builder].tag!('booking-date', TranstechHelper.notify_date_without_time(rec.ready_for_pickup_at)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('pickup-pincode', pickup_pincode)}
      a.push Proc.new { |op, rec| op[:builder].tag!('delivery-pincode', delivery_pincode)}
      a.push Proc.new { |op, rec| op[:builder].tag!('created-by', event.try(:creator).try(:name))}
      a.push Proc.new { |op, rec| op[:builder].tag!('shipper-name', shipper.try(:name))}
      a.push Proc.new { |op, rec| op[:builder].tag!('shipper-sell-rate', booked_response.try(:total_charge).to_f)}
    end
    methods = [:chargable_weight, :destination_city, :destination_full_name, :origin_city, :origin_full_name, 
                 :number_of_packages, :truck_details, :weight_measure, :reference_number, :requester_name]
    #causing issue             
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def serving_facilities_for(company, possible_facilities=nil)
    return [nil, nil] unless company.present?
    pickup, delivery = company.serving_facilities(origin_facility, destination_facility, origin_coordinate, destination_coordinate,
                possible_facilities, only_ship_from=false, only_ship_to=true,
                deliver_from_pickup_for_same_state=false, request_creator, requester_id, pickup_pincode, delivery_pincode)
    if delivery.present? && destination_facility.present?
      _facility = Facility.find_by_id(delivery)
      alternate = company.delivery_branch_for_facility(destination_facility, false) if _facility&.is_primary? && !_facility&.is_ship_to_address?
      delivery = alternate.presence || delivery
    end

    if pickup.present? && delivery.present? && pickup != delivery
      _facility = Facility.find_by_id(pickup)
      pickup = delivery if _facility&.is_primary? && !_facility&.is_ship_from_address?
    end

    [pickup, delivery]
  end

  def display_consignor_name
    self.try(:consignor_name) || self.try(:consignor_user).try(:name)
  end
  def display_consignor_phone
    self.try(:consignor_phone) || self.try(:consignor_user).try(:mobile_number)
  end
  def display_consignor_email
    self.try(:consignor_email) || self.try(:consignor_user).try(:email)
  end

  def display_consignee_name
    self.try(:consignee_name) || self.try(:consignee_user).try(:name)
  end
  def display_consignee_phone
    self.try(:consignee_phone) || self.try(:consignee_user).try(:mobile_number)
  end
  def display_consignee_email
    self.try(:consignee_email) || self.try(:consignee_user).try(:email)
  end

  def auto_generate_lr_number?(company)
    return false if company.blank?
    if requestable.is_a?(Lr) && company.lr_range_inherit_from_company_id.present?
      company, lr = company.lr_range_inherit_from_company, requestable
      _facilities, _requester = [lr.consignor_address, lr.serving_facility_at_origin], lr.shipper
    else
      _facilities, _requester = [origin_facility, Facility.find_by_id(company.pickup_branch(origin_facility, origin_coordinate, nil))], requester
    end

    if requestable.is_a?(Lr)
      ps = requestable.provided_service_option.try(:provided_service)
      _ps_id = ((ps.blank? || company.id == ps.service_provider_id) ? ps.try(:id) : company.provided_services.find_by_service_id(ps.try(:service_id)))
    else
      _ps_id = nil
    end

    company.auto_generate_lr_number?(_facilities.compact.uniq, _ps_id, [_requester])
  end

  def consignor_address_text
    @consignor_address_text ||= origin_facility.try(:address) || origin
  end

  def consignee_address_text
    @consignee_address_text ||= destination_facility.try(:address) || destination
  end

  def create_general_event(attrs, event_type = Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => attrs[:creator_id],
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :description => attrs[:description])
  end

  def is_ftl_outsourced?
    is_ftl? && service.present? && service.provided_services.where(service_provider_id: shipper_id, outsourced: true).exists?
  end

  def exclude_shipx_customer_responses?
    false
  end

  def additional_stops
    0
  end

  Request::ROAD_VOLUME_MEASURES.each do |to_measure|
    uom = to_measure.downcase 
    define_method("volume_in_#{uom}") {
      to_m = TranstechHelper.dimension_uom_for(to_measure)
      if volume_measure.present? && volume.present?
        v_measure = TranstechHelper.dimension_uom_for(volume_measure)
        _volume = volume
      else
        v_measure = 'feet'
        _volume = consignment_contents.map(&:volume_in_cft).map(&:to_f).sum
      end
     TranstechHelper.convert_volume(v_measure, _volume, to_m, shipx_customer&.use_acft)
    }
  end

  def add_manage_permission_to_ba(rsp)
    return true if self.permissions.where(company_id: rsp.try(:service_provider_id), permission_bits: MANAGE).exists?
    Request.transaction do
      _permission = rsp.build_new_permission(rsp.try(:service_provider_id), nil, MANAGE, 0, 0)
      _permission.save!
    end
  end

  def record_pickup(attrs, lr_attrs)
    return false unless requestable.is_a?(Lr) && requestable.outsourced?

    company = booked_response.shipper

    document = company.build_document_from_procurement_response(booked_response)

    document.assign_attributes(attrs)

    Request.transaction do
     requestable.set_volume_updated_manually_flag(true) unless lr_attrs["volume"].to_f == requestable.volume.to_f
     requestable.update_attributes!(lr_attrs)
     update_procurement_request_and_response

     document.consignee_address_id = destination_facility_id
     document.consignee_company_id = consignee_company_id,
     document.consignee_company_name = consignee_company_name.presence || destination_facility.try(:company).try(:name)
     document.weight         = weight
     document.volume         = volume
     document.volume_measure = volume_measure.presence || requestable.volume_measure

     if destination_facility_id.present?
       document.consignee_address_line1 = destination_facility.address_line1
       document.consignee_address_line2 = destination_facility.address_line2
       document.consignee_address_line3 = destination_facility.address_line3
       document.consignee_city          = destination_facility.city
       document.consignee_state         = destination_facility.state
       document.consignee_pin           = destination_facility.pin
     elsif destination_facility_id.blank? && respond_to?(:outsourced?) && outsourced?
       document.consignee_address_line1 = requestable.consignee_address_line1
       document.consignee_address_line2 = requestable.consignee_address_line2
       document.consignee_address_line3 = requestable.consignee_address_line3
       document.consignee_city          = requestable.consignee_city
       document.consignee_state         = requestable.consignee_state
       document.consignee_pin           = requestable.consignee_pin
     end
     document.create_and_propagate!

     document
    end
  end

  def update_procurement_request_and_response
      _destination_facility_id =  requestable.consignee_address.try(:facility_for, requestable.service_provider_id, check_city=true).try(:id)

      unless _destination_facility_id
        _delivery_area     = "#{requestable.consignee_address_line3} [#{requestable.consignee_pin}]"
        _destination_input = "#{requestable.consignee_city}, #{requestable.consignee_state}"
      end

      _consignee_company_name = requestable.outsourced? && destination_facility_id.blank? ? requestable.consignee_company_name : requestable.consignee_company_name
      _destination_facility = Facility.find_by_id(destination_facility_id)
      attr_hash =  {:weight                    => requestable.weight,
                    :volume                    => requestable.volume,
                    :consignee_company_id      => requestable.consignee_company_id,
                    :destination_facility_id   => _destination_facility_id,
                    :consignee_company_name    => _consignee_company_name,
                    :delivery_area             => _delivery_area.presence || "#{_destination_facility.try(:address_line3)} [#{_destination_facility.try(:pin)}]",
                    :destination_input         => _destination_input.presence ||  "#{_destination_facility.try(:city)}, #{_destination_facility.try(:state)}"
                   }

      self.update_attributes!(attr_hash)

      serving_facility_id, delivery_facility_id = serving_facilities_for(booked_response.service_provider, nil)

      booked_response.update_attributes!(:delivery_facility_id => delivery_facility_id )
  end

  def company_group_id
    shipper.try(:company_group_id)
  end

  def booked_response_lane
    booked_response.try(:lane)
  end

  def procurement_lane
    nil
  end


  protected

  def set_before_validation_on_create_attributes
    set_requester_id unless procurement_request? || requester_id.present?
    set_status
    set_mode
    set_truck_attributes
    set_origin_and_destination_coordinates
    set_consignment_content_attributes
    set_weight_if_empty
    set_payment_mode
    set_instructions
    set_pickup_delivery_attributes
    set_pickup_and_drop_flags if self.is_a?(Quote)
    set_consignor_and_consignee_company_name
    set_consignor_and_consignee_user_ids unless procurement_request? # may be I want to do it for procurement request as well.
  end

  def sanitize_phone_numbers
    if consignor_phone_changed?
      self.consignor_phone = TranstechHelper.normalize_phone(read_attribute(:consignor_phone), false, consignor_country_code).presence || read_attribute(:consignor_phone).presence
    end

    if consignee_phone_changed?
      self.consignee_phone = TranstechHelper.normalize_phone(read_attribute(:consignee_phone), false, consignee_country_code).presence || read_attribute(:consignee_phone).presence
    end

    if additional_mobile_changed?
      self.additional_mobile = TranstechHelper.normalize_phone(read_attribute(:additional_mobile), false, addnl_country_code).presence || read_attribute(:additional_mobile).presence
    end
  end

  def set_payment_mode
      self.payment_mode = self.payment_mode.presence || TO_BILL
  end

  def set_instructions
    if self.instructions.blank?
      ins = ''
      self.consignment_contents.each do |c|
        if c.product.present? && c.product.notes.present?
          ins = ins + "#{c.description} : #{c.product.notes}\n"
        end
      end
      self.instructions = ins
    end
  end

  def rate_responses?
    !self.is_a?(ProposalRequest) && !Rails.application.config.disable_response_rating
  end

  def set_requester_id
    unless procurement_request?
      creator_company = request_creator.employed_by
      if creator_company.is_a?(ServiceProvider)
        [consignor_company_id , consignee_company_id ].each do | cust_id |
          if cust_id && creator_company.customer_relationships.where(:customer_id => cust_id, :is_primary_customer => true).first
             self.requester_id = cust_id
             break
          end
        end
      elsif consignor_company_id.present? || consignee_company_id.present? || creator_company.present?
        if consignee_company.present? && consignee_company.is_a?(Shipper) && Transtech.shipx_customer?(consignee_company_id) &&
           consignor_company.present? && consignor_company.is_a?(Shipper) && Transtech.shipx_customer?(consignor_company_id)
          self.requester_id = consignor_company_id
        elsif consignee_company.present? && consignee_company.is_a?(Shipper) && Transtech.shipx_customer?(consignee_company_id)
          self.requester_id = consignee_company_id
        elsif consignor_company.present? && consignor_company.is_a?(Shipper) && Transtech.shipx_customer?(consignor_company_id)
          self.requester_id = consignor_company_id
        elsif creator_company.is_a?(Shipper) && Transtech.shipx_customer?(creator_company.id) # new addition
          self.requester_id = creator_company.id
        end
      end
      if self.requester_id.blank?
        self.requester_id = consignor_company_id || consignee_company_id || creator_company.id
      end
    end
  end

  def valid_consignor_and_consignee_companies_should_be_present
    return if procurement_request? || (consignor_company_id.blank? && consignee_company_id.blank?)

      creator_company_id = request_creator.employed_by_id
     _pickup_request_transporter_id = pickup_request_transporter_id if respond_to?(:pickup_request_transporter_id)

     _c_ids = [creator_company_id, shipper_id, consignor_company_id, _pickup_request_transporter_id, consignee_company_id, shipper.try(:vendor_ids)].flatten.compact.uniq
     errors.add(:base, "Either Creator, Shipper, Consignor or Consignee should be ShipX primary customer") unless ShipxCustomer.where(company_id: _c_ids).exists?
      #shipper is a primary customer of service provider
     #consignor and shipper is related
     #consignee and shipper is related
  end

  def set_truck_attributes
    if is_ftl? 
      if truck_category_id.blank?
        tc = TruckCategory.where(:truck_size_id => truck_size_id, :truck_type_id => truck_type_id).first
        self.truck_category_id = tc.id if tc
      else
        tc = TruckCategory.find(truck_category_id)
        self.truck_type_id = tc.truck_type_id
        self.truck_size_id = tc.truck_size_id
      end
    end
  end

  def set_weight_if_empty
    #if self.consignment_contents.all? { |c| c.units.present? && c.unit_weight.present? }
    if weight.blank? || weight <= 0.0
      self.weight, self.weight_measure = content_weight_in_default_measure
      self.weight = TranstechHelper.convert_weight(Request::TONNES, truck_weight_limit_in_tonnes, weight_measure) if !self.is_a?(ProposalRequest) && is_ftl? && weight <= 0.0
      self.weight_updated_manually = false
    else
      self.weight_updated_manually = true
    end
  end

  def content_weight_in_default_measure
    default = requester.try(:default_weight_measure).presence || KGS
    return [send("contents_weight_in_#{default.downcase}".to_sym), default]
  end

  def truck_weight_limit_in_tonnes
    return 0 unless is_ftl? && truck_category_id.present?
    truck_category.try(:max_weight).to_f
  end


  def set_origin_and_destination_coordinates
    set_origin_coordinate
    set_destination_coordinate
  end

  def set_origin_coordinate
    o = origin_facility || o_city || City.find_by_name_and_state(origin_city, origin_state)
    if o.present?
      o.set_coordinate if o.coordinate.nil?
      self.origin_coordinate_id = o.coordinate.id
    end
  end

  def set_destination_coordinate
    d = destination_facility || d_city || City.find_by_name_and_state(destination_city, destination_state)
    if d.present?
      d.set_coordinate if d.coordinate.blank?
      self.destination_coordinate_id = d.coordinate.id
    end
  end

  def set_status
    self.status = PROCESSING if status.blank?
  end

  def set_mode 
    self.mode = ROAD
    self.is_full_load = false if is_full_load.blank?
  end

  def set_original_request_id_in_consignment_contents
    unless is_consolidated_request
      consignment_contents.update_all(:original_request_id => self.id)
    end
  end

  def set_number_of_pieces
    return if self.respond_to?(:pickup_request_only?) && self.pickup_request_only?
    types  = consignment_contents.map { |c| c.unit_type }.uniq
    pieces = consignment_contents.map { |c| c.units }.compact.inject(0) { |sum, units| sum = sum + units.to_f }
    type   = types.size == 1 ? types.first      : 'Items'
    type   = pieces     == 1 ? type.singularize : type
    self.number_of_pieces = pieces.to_s + " " + type
  end

  def set_origin_coordinate_and_save
    if origin_coordinate_id.blank? || origin_coordinate.blank?
      set_origin_coordinate
      save!
    end
  end

  def set_destination_coordinate_and_save
    if destination_coordinate_id.blank? || destination_coordinate.blank?
      set_origin_coordinate
      save!
    end
  end

  def set_origin_and_destination_coordinate_and_save
    flag = false
    if origin_coordinate_id.blank? || origin_coordinate.blank?
      set_origin_coordinate
      flag = true if origin_coordinate_id.present?
    end
    if destination_coordinate_id.blank? || destination_coordinate.blank?
      set_destination_coordinate
      flag = true if destination_coordinate_id.present?
    end
    save! if flag
  end

  def set_origin_accessors
    # trying to save 1+N queries
    if origin_input.present?
      @origin       = origin_input
      origin_array  = origin_input.split(',') # TODO do it using regex.
      @origin_city  = origin_array.first.strip
      @origin_state = origin_array.last.strip if origin_array.size > 1
    elsif o_city_id && o_city
      @origin       = o_city.city_name
      @origin_city  = o_city.name
      @origin_state = o_city.state
    elsif origin_facility_id && origin_facility
      @origin       = origin_facility.city_name
      @origin_city  = origin_facility.city
      @origin_state = origin_facility.state
    end
  end

  def set_destination_accessors
    # trying to save 1+N queries
    if destination_input.present?
      @destination        = destination_input
      destination_array   = destination_input.split(',') # TODO do it using regex.
      @destination_city   = destination_array.first.strip
      @destination_state  = destination_array.last.strip if destination_array.size > 1
    elsif d_city_id && d_city
      @destination        = d_city.city_name
      @destination_city   = d_city.name
      @destination_state  = d_city.state
    elsif destination_facility_id && destination_facility
      @destination        = destination_facility.city_name
      @destination_city   = destination_facility.city
      @destination_state  = destination_facility.state
    end
  end

  def set_consignor_and_consignee_company_name
    _name = procurement_request? ? 'MULTIPLE' : nil
    if consignor_company_name.blank?
      self.consignor_company_name = consignor_company.present? ? consignor_company.try(:name) : _name
    end
    if consignee_company_name.blank?
      self.consignee_company_name = consignee_company.present? ? consignee_company.try(:name) : _name
    end
  end

  def set_consignor_and_consignee_user_ids
    if consignor_user_id.blank?
      self.consignor_user_id = consignor_company.primary_user.id if consignor_company.present? && consignor_company.primary_user.present?
    end
    if consignee_user_id.blank?
      self.consignee_user_id = consignee_company.primary_user.id if consignee_company.present? && consignee_company.primary_user.present?
    end
  end

  def set_pickup_and_drop_flags
    if should_set_pickup_and_drop_flags?
      self.is_pickup_from_door = true
      self.is_drop_to_door = true
    end
  end

  def should_set_pickup_and_drop_flags?
    self.is_a?(Quote) && weight_in_tonnes >= PARCEL_WEIGHT_LIMIT ? true : false
  end

  def set_pickup_delivery_attributes
   if pickup_area.blank? || origin_input.blank?
     if origin_facility_id.present?
       f = Facility.find_by_id(origin_facility_id)
       if f.present?
         self.pickup_area = "#{f.address_line3} [#{f.pin}]" if pickup_area.blank?
         self.origin_input = "#{f.city}, #{f.state}"        if origin_input.blank?
       end
     end
   end
   if delivery_area.blank? || destination_input.blank?
     if destination_facility_id.present?
       f = Facility.find_by_id(destination_facility_id)
       if f.present?
         self.delivery_area = "#{f.address_line3} [#{f.pin}]" if delivery_area.blank?
         self.destination_input = "#{f.city}, #{f.state}"     if destination_input.blank?
       end
     end
   end
  end

  def set_consignment_content_attributes
    return if consignment_contents.blank? 
    consignment_contents.each do |cc|
      companies = [consignor_company_id, consignee_company_id, requester_id].compact.uniq
      product = Product.find_by_id(cc.product_id) if cc.product_id.present?
      next if product.blank? || companies.exclude?(product.shipper_id) 

      # change attributes if required
      cc.description         ||= product.display_name
      cc.length              ||= product.length
      cc.height              ||= product.height
      cc.width               ||= product.width
      cc.dimensional_uom     ||= product.uom
      cc.unit_type           ||= product.unit_type
      cc.unit_weight         ||= product.unit_weight
      cc.unit_weight_measure ||= product.unit_weight_measure
    end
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
