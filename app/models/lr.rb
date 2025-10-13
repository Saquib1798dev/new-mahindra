load 'request.rb'
require 'open-uri'
require 'memoist'
class Lr < TransportOrder
extend Memoist
  include ExtendedProperties
  include AdditionalRefConcern
  include WithScopeConcern
  # include RateFinder
  # include ContractObject
  # include RuleObject
  include Xmlable
  
  TONNES                      = Request::TONNES
  KGS                         = Request::KGS
  LBS                         = Request::LBS
  CONSIGNOR                   = :consignor
  CONSIGNEE                   = :consignee
  PARTIAL_SERVICE             = 'Partial'
  PARCEL_SERVICE              = 'Parcel'
  FTL_SERVICE                 = 'FTL'
  BOTH                        = 'both'
  ITEMS                       = 'Items'
  PREPAID                     = Request::PREPAID
  TO_PAY                      = Request::TO_PAY
  CREDIT_CONSIGNOR            = Request::CREDIT_CONSIGNOR
  CREDIT_CONSIGNEE            = Request::CREDIT_CONSIGNEE
  TO_BILL                     = Request::TO_BILL
  DAMAGED                     = :damaged
  DELIVERED_SAFELY            = :delivered
  SHORT                       = :short
  PAYMENT_MODE                = [PREPAID, TO_PAY, TO_BILL, FOC]
  OTHER                       = 999
  DRAFT                       = 'draft'
  UNASSIGNED                  = 'Unassigned'
  #VEHICLE_NUMBER_FORMAT  = /^(?:[A-Z]{2}\d{1,2}\w*|[A-Z]{3})\d{4}$/
  # Don't change the code and reason - if want to add new reason append in the hash.
  REASONS_FOR_CANCELING_HASH  = { 1 => 'Duplicate entry',
                                  2 => 'Customer canceled request',
                                  3 => 'Incorrect entry',
                                  4 => 'Lost Intransit',
                                  5 => 'Can not reach Customer',
                                  6 => 'Lost in Warehouse',
                                  OTHER => 'Other'}
  REASONS_FOR_CANCELING       = REASONS_FOR_CANCELING_HASH.values
  REASONS_FOR_CANCELING_CODES = REASONS_FOR_CANCELING_HASH.keys

  DASHBOARD_STATUSES_WITHOUT_DISPATCHED  = ["'#{CREATED}'", "'#{PICKUP_RECORDED}'"].join(',')
  DASHBOARD_STATUS_WO_DISPATCHED_ARRAY   = [CREATED, PICKUP_RECORDED]
  DASHBOARD_STATUS_ARRAY                 = [CREATED, PICKUP_RECORDED, DISPATCHED, DELIVERED]
  DASHBOARD_STATUSES                     = ["'#{CREATED}'", "'#{PICKUP_RECORDED}'", "'#{DISPATCHED}'", "'#{DELIVERED}'"].join(',')
  SHIPMENT_SUMMARY_REPORT_STATUSES       = [CREATED, PICKUP_RECORDED, DISPATCHED]
  DELIVERY_ORDER_DUMMY_NUMBER_TEXT = 'delivery_order_dummy_number_text'
  DELIVERY_ORDER_NEW_NUMBER_TEXT   = 'delivery_order_new_number_text'
  DELIVERY_ATTEMPT_FAILED  = "FAILED"
  DELIVERY_ATTEMPT_SUCCESS = "SUCCESS"
  DELIVERY_ATTEMPT_SUCCESS_WITH_EXCEPTION = "EXCEPTION"

  RATE_ATTRIBUTES = [:service_id, :provided_service_option_id, :truck_category_id,
                      :weight, :weight_measure, :weight_per_cft, :volume, :volume_measure,
                      :volumetric_weight_input, :volumetric_weight_input_measure,
                      :consignment_value, :shipper_id, :payment_mode, :number_of_pieces]
  INHERITTED_ATTR_FOR_OUTSOURCED = [:invoice_number, :ref1, :ref2, :consignment_value, :number_of_pieces, :consignor_name, :consignor_phone, :consignor_email]
  SYNCH_STATUS = [CREATED, PICKUP_RECORDED, DISPATCHED]
  SYNCH_ATTR_FROM_OUTSOURCED = [:current_eta, :loading_finished_at]
  SYNCH_ATTR_LAST_MILE  = [:consignee_company_name, :consignee_company_id, :consignee_name, :consignee_phone, :consignee_email,
                           :consignee_address_line1, :consignee_address_line2, :consignee_address_line3, :consignee_city, :consignee_state, :consignee_pin,
                           :weight, :weight_measure, :volume, :volume_measure]
  SYNCH_ATTR_FROM_PRIMARY = [:consignor_company_name, :consignor_company_id, :consignor_name, :consignor_phone, :consignor_email,
                             :consignor_address_line1, :consignor_address_line2, :consignor_address_line3, :consignor_city, :consignor_state, :consignor_pin,
                             :consignee_company_name, :consignee_company_id, :consignee_name, :consignee_phone, :consignee_email,
                             :consignee_address_line1, :consignee_address_line2, :consignee_address_line3, :consignee_city, :consignee_state, :consignee_pin,
                             :volumetric_weight_input, :volumetric_weight_input_measure, :weight, :weight_measure, :volume, :volume_measure]

  EXTERNAL_TRACKING_EVENT_TYPES = [Event::SCHEDULE_PICKUP, Event::VEHICLE_REACHED, Event::VEHICLE_LEFT, Event::IN_TRANSIT, Event::PICKED, Event::OUT_FOR_PICKUP, Event::PICKUP_ATTEMPT,
                                   Event::DELIVERY_ATTEMPT_FAILED, Event::DELIVERED_WITH_EXCEPTION, Event::OUT_FOR_DELIVERY, Event::REACHED_DESTINATION]
  INTERNAL_TRACKING_EVENT_TYPES = EXTERNAL_TRACKING_EVENT_TYPES + [Event::NO_TRACE, Event::NO_NEW_UPDATE, Event::CONSIGNEE_PINCODE_MODIFIED]
  HOLD_EVENT_TYPES = [Event::HOLD, Event::RELEASED_FROM_HOLD, Event::DELIVERY_APPOINTMENT]

  DEPS_EVENT_TYPE = [Event::SPLIT, Event::REQUEST_RTO]

  EXTERNAL_DISPLAY_EVENT_TYPES = EXTERNAL_TRACKING_EVENT_TYPES + HOLD_EVENT_TYPES
  INTERNAL_DISPLAY_EVENT_TYPES = INTERNAL_TRACKING_EVENT_TYPES + HOLD_EVENT_TYPES + DEPS_EVENT_TYPE
  DESC_FOR_MANUALLY_UNLOADED_EVENT = 'Manually unloaded'

  EVENTS_FOR_INTRANSIT_UPDATE = [Event::VEHICLE_REACHED, Event::VEHICLE_LEFT, Event::IN_TRANSIT, Event::NO_TRACE, Event::NO_NEW_UPDATE]
  HOLD_DEF = {'permit' => ConsignmentHold::HOLD_ON_PERMITS, 
                  'material' => ConsignmentHold::HOLD_ON_MATERIAL,
                  'consignee' => ConsignmentHold::CONSIGNEE_HOLD,
                  'discrepancy' => ConsignmentHold::HOLD_ON_DISCREPANCY }
  LR_NUMBER_GENERATION_TYPE_MANUAL = "Manual"
  LR_NUMBER_GENERATION_TYPE_SYSTEM = "System"
  LR_NUMBER_GENERATION_TYPE_BOTH   = "Both"
  CONSIGNMENT_TYPE_RETURN          = "RETURN"
  SHIPPER_RISK                     = "shipper risk"
  CARRIER_RISK                     = "carrier risk"
  #=============================================#

  # belongs_to :quote_service_provider_response, :foreign_key => 'response_id', :class_name => 'QuoteServiceProviderResponse'
  belongs_to   :quote_service_provider_response, :foreign_key => 'response_id', :class_name => 'Response'

  belongs_to :parent_lr, :class_name => 'Lr', :foreign_key => 'parent_lr_id'
  has_many   :child_lrs, :class_name => 'Lr', :foreign_key => 'parent_lr_id'
  has_many   :consignment_scanning_audits, dependent: :destroy
  belongs_to :reason_for_delay_code, class_name: 'CategoryCode'
  belongs_to :from_challan, class_name: 'Challan'
  has_one    :pod,          :dependent  => :destroy
  has_many   :eway_apis, dependent: :destroy
  has_many   :deps_incidents, dependent: :destroy
  has_many   :eta_computation_jobs, as: :eta_computable_obj, dependent: :destroy
  has_many :consignment_invoices, inverse_of: :lr



  def quote_service_provider_response_id;     @quote_service_provider_response_id ||= response_id;  end
  def quote_service_provider_response_id=(v); self.response_id = v;                                 end
  def response; @response ||= quote_service_provider_response;                                      end

  # belongs_to :quote, :foreign_key => 'request_id', :class_name => 'Quote'
  # belongs_to   :quote, :foreign_key => 'request_id', :class_name => 'Request'
  def quote_id=(v); self.request_id= v;           end
  def request;      @request  ||= quote;            end
  def quote_id;     @quote_id ||= request_id;     end
  # def quote_id=(v); self.request_id = v;          end

  belongs_to :delivered_by_vehicle, :class_name => 'Vehicle'
  belongs_to :delivered_by_driver,  :class_name => 'Driver'
  belongs_to :loading_supervisor,   :class_name => 'User'
  #here as well
  has_many   :lr_contents,          :dependent  => :destroy, :inverse_of => :lr
  has_many   :barcoded_items,       :dependent  => :destroy, :foreign_key => 'transport_order_id'
  has_many   :package_items,        :dependent  => :destroy
  has_many   :manifest_lrs,         :dependent  => :destroy
  has_many   :manifests,            :through => :manifest_lrs
  has_many   :manifest_deps_packages
  #consignment invoice
  has_many   :consignment_invoice,  :dependent  => :destroy, :inverse_of => :lr
  has_many   :internal_consignment_pods, :dependent  => :destroy

#moving to transport order
  #has_one    :procurement_request,  :as => :requestable, :dependent => :destroy, :class_name => 'Quote'
  #has_one    :booked_procurement_response, through: :procurement_request, source: :booked_responses, class_name: 'QuoteServiceProviderResponse'
  #has_many   :secondary_transport_orders,   through: :procurement_request, source: :transport_orders, class_name: 'TransportOrder'


  has_many :holds, class_name: 'ConsignmentHold', dependent: :destroy
  has_many :vehicle_reached_events, -> { where(event_type: Event::VEHICLE_REACHED)},class_name: 'Event', as: :eventable
  has_many :analytics_jobs,            as: :entity, :dependent => :destroy
  has_many :pod_events, -> { where(event_type: Event::POD_COPY_RECEIVED)}, class_name: 'Event', as: :eventable
  has_many :epod_events,-> { where(event_type: Event::EPOD_COPY_RECEIVED)}, class_name: 'Event', as: :eventable

  #=============================================#

  attr_accessor :vehicle_number,
                :record_pickup_flag,
                :delivery_vehicle_number,
                :should_generate_lr_number,
                :is_pod_copy_received,
                :current_user_id,
                :driver_assignment_form,
                :primary_service_provider_id,
                :draft_lr,
                :is_booking,
                :secondary_lr_number,
                :secondary_service_provider_id,
                :manifest_no,
                :cluster_id,
                :create_lr_from_dispatched_challan,
                :created_through_message,
                :delivery_attempt_status,
                :delivered_with_exception,
                :force_recompute_eta,
                :ba_lr_number,
                :dispatch_date_and_time,
                :skip_duplicate_invoice_check,
                :oc,
                :close_type,
                :delivery_ref1,
                :delivery_ref1_type,
                :delivery_ref2,
                :delivery_ref2_type,
                :attr_delivery_ref1,
                :attr_delivery_ref1_type,
                :attr_delivery_ref2,
                :attr_delivery_ref2_type,
                :country_code,
                :belongs_to_generic_trip,
                :consignment_edit_reason_type,
                :reason_notes,
                :remove_cod,
                :attr_seal_number,
                :attr_seal_number2,
                :seal_number2,
                :serving_facility_changed_manually,
                :vendor_pan_number,
                :attr_consignment_type,
                :number_generated_from_lr_range_id,
                :print_format_name,
                :drop_point,
                :drop_point_name,
                :skip_invoice_validation
  #=============================================#

  accepts_nested_attributes_for :lr_contents, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs['units'].to_f <= 0 }
  accepts_nested_attributes_for :barcoded_items, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs['barcode'].blank? }
  accepts_nested_attributes_for :holds, :allow_destroy => true
  accepts_nested_attributes_for :consignment_invoice, allow_destroy: true, :reject_if => proc { |attrs| attrs['invoice_number'].blank? && attrs['invoice_value'].blank? && attrs['eway_bill_number'].blank? }
  accepts_nested_attributes_for :deps_incidents, allow_destroy: true

  #=============================================#


  before_validation           :add_consignor_consignee_details, on: :create
  before_validation           :remove_facility_ids_if_adddress_changed, :if => Proc.new { |r| r.request_id.blank? && (r.draft_lr.blank? || !r.draft_lr) }
  before_validation           :set_pickup_vehicle, :set_delivery_vehicle
  before_validation           :set_is_full_load_flag_and_service_name
  before_validation           :set_consignor_consignee_to_consumer_if_empty, :on => :create
  before_validation           :set_serving_facilities_if_empty, :on => :create
  before_validation           :set_shipper_id, :on => :create
  before_validation           :set_weight_if_empty, :on => :create
  before_validation           :set_volume_if_empty, :on => :create
  before_validation           :generate_and_set_lr_number, :if => Proc.new { |l| l.generate_lr_number? }
  before_validation           :assign_invoice_number_for_lr, on: :create, :if => Proc.new { |lr| lr.consignment_invoice.present? }
  before_validation           :normalize_invoice_number
  before_validation           :recompute_weight_if_required, on: :update
  before_validation           :recompute_volume_if_required, on: :update
  before_validation           :sanitize_vehicle_number
  before_validation           :sanitize_phone_numbers
  before_validation           :sanitize_state_name, :if => Proc.new { |s| s.new_record? || (s.consignor_state_changed? || s.consignee_state_changed?) }
  before_validation           :set_serving_facilities_if_quote_is_pickup_request, on: :update, :if => Proc.new { |l|  l.quote.present? && l.quote.is_a?(Quote) && l.quote.respond_to?(:pickup_request_only?) && l.quote.pickup_request_only? && l.is_draft? && l.serving_facility_at_destination_id.blank? }
  
  before_save                 :set_expected_pickup_and_eta
  before_save                 :set_number_of_pieces
  before_save                 :set_last_known_transit_point_id, :if => Proc.new { |l| l.changed? && l.changes['current_location_facility_id'].present? }
  before_save                 :record_service_change_event, :if => Proc.new { |l| l.changed? && l.changes['provided_service_option_id'].present? }
  before_save                 :sanitize_number, :if => Proc.new { |s| s.number_changed? }
  validate                    :validate_vehicle_type
  validate                    :validate_state_pin_combo, if: Proc.new {|s| (s.changes.keys & ['consignor_state', 'consignor_pin', 'consignee_state', 'consignee_pin']).present? }
  before_create               :set_ready_for_pickup_at_if_required
  before_create               :set_current_location_facility_id
  before_create               :build_creation_event
  before_create               :set_last_event_at_create
  after_commit                :compute_rate_and_save_for_prepaid_lr, if: Proc.new { |l| l.is_prepaid_lr? }, on: :create
  after_create                :call_extension_after_create
  after_create                :set_charge_line_items_for_multileg
    after_create                :process_lat_lng_consumer_address
  after_create                :set_recompute_rate_required_flag, if: Proc.new { |l| l.is_prepaid_lr? }
  before_update               :recompute_rate, :unless => Proc.new { |l| l.is_draft? }
  before_update               :reset_current_location_facility_id
  before_update               :can_be_create_attributes_modified_event?
  before_update               :empty_distance_on_address_change, :if => Proc.new {|l| l.consignor_address_changed? || l.consignee_address_changed? }
  before_update               :update_challan_origin_and_destination_offline
  before_update               :reset_serving_facilities_on_update
  before_update               :update_consignor_consumer_address_on_challan, :if => Proc.new {|l| (l.consignor_company_id.blank? || l.consignor_company&.is_consumer?) && l.send(:consignor_address_changed?) }
  before_update               :update_consignee_consumer_address_on_challan, :if => Proc.new {|l| (l.consignee_company_id.blank? || l.consignee_company&.is_consumer?) && l.send(:consignee_address_changed?) }
  after_update                :create_consignee_pincode_modified_event, :if => Proc.new {|l| l.send(:consignee_pin_changed?)}
  after_update                :create_serving_facility_changed_event, :if => Proc.new {|l| l.serving_facility_at_origin_id_previously_changed? || l.serving_facility_at_destination_id_previously_changed? }
  after_update                :process_lat_lng_consumer_address, :if => Proc.new {|l| l.send(:consignor_address_changed?) || l.send(:consignee_address_changed?) }
  after_update                :recompute_weight_and_volume_on_all_trips, if: Proc.new{|_lr| !_lr.new_record? && (_lr.weight_changed? || _lr.volume_changed?) }
  after_update                :update_weight_and_volume_on_secondary_transport_order, if: Proc.new{|_lr| !_lr.new_record? && (_lr.weight_changed? || _lr.volume_changed?) }
  after_update                :update_weight_on_trip_challan
  after_update                :update_consignment_type, if: Proc.new{|_lr| _lr.consignment_type.blank?}
  before_update :update_invoice_customer, :if => Proc.new { |t|  t.consignor_company_id_changed? || t.consignee_company_id_changed? || t.consignor_address_id_changed? || t.consignee_address_id_changed? }
  #=============================================#
  validates :vehicle_number,
  format: { with: Vehicle::VEHICLE_NUMBER_FORMAT, allow_blank: true, multiline: true },
  if: Proc.new { |v| v.vehicle_number.present? }
  #validates                 :vehicle_number, format: {with: Vehicle::VEHICLE_NUMBER_FORMAT, allow_blank: true }, :if => Proc.new { |v| v.vehicle_number.present?} 
  validate                  :check_for_lr_number, :unless => Proc.new { |l| l.canceled? || (!l.read_attribute(:number).present? && l.is_draft?) || l.service_provider.allow_draft_consignment?} #can't use presence_of since number is overridden
  validate                  :validate_address_details
  validate                  :validate_challan_on_lr_import
  validate                  :validate_consignor_phone, :validate_consignee_phone
  validate                  :extended_validation_on_create, on: :create
  validate                  :extended_validation_on_update, on: :update
  validate                  :validate_cod_amount, :if => Proc.new{|l| l.consignment_invoice.present? }
  validate                  :validate_dispatch_from_challan, :if => Proc.new{|lr| lr.create_lr_from_dispatched_challan.present? }
  validates_presence_of     :shipper_id, message: '^Could not determine shipper'
  validates_presence_of     :serving_facility_at_origin_id, :message => '^Could not determine pickup branch'
  validates_presence_of     :serving_facility_at_destination_id, :message => '^Could not determine destination branch'
  validates_presence_of     :loading_supervisor, :if => Proc.new { |r| r.state == 'pickup_recorded' }, :message => '^Picked up from/Loading supervisor must be selected'

  # validates_presence_of     :consignee_city, :message => '^Consignee city must be selected', :if => Proc.new{ |l| (!l.is_draft? || !l.service_provider.allow_draft_consignment? || l.read_attribute(:number).present?) && (l.consignee_address_id.blank? || l.consignee_city.blank?) }
  # validates_presence_of     :consignor_city, :message => '^Consingor city must be selected', :if => Proc.new{ |l| (!l.is_draft? || !l.service_provider.allow_draft_consignment? || l.read_attribute(:number).present?) && (l.consignor_address_id.blank? || l.consignor_city.blank?) }
  validates_presence_of     :lr_contents, message: '^At least one item must be present', unless: Proc.new { |l| l.canceled? || l.is_secondary || l.parent_lr_id.present? || pickup_request_only?}

  #validate                  :validate_consignee_consignor_city, :if => Proc.new { |r| r.request_id.blank? } # only checking when consignment is created directly
  #validates_presence_of     :driver1_id, :if => Proc.new { |r| r.state == 'pickup_recorded' || r.driver_assignment_form.present? }, :message => '^Driver details must be provided'
  #validates_presence_of     :vehicle_id, :if => Proc.new { |r| r.state == 'pickup_recorded' }, :message => '^Vehicle details must be provided'

  #validates_presence_of     :driver2_id, :if => Proc.new { |r| r.driver2_name.present? || r.driver2_mobile_number.present? || r.driver2_license_number.present? }, :message => '^Driver2/Escort details must be provided'
  validates_presence_of     :delivered_to_contact_name, :if => Proc.new { |r| (r.state_changed? || r.delivered_to_contact_name_was.present?) && r.state == 'delivered'}, :message => '^Delivered to contact must be provided'
  validates_presence_of     :delivered_at, :if => Proc.new { |r| r.state == 'delivered'}, :message => '^Delivery time must be provided'
  validates_presence_of     :truck_category_id, :if => Proc.new { |r| r.is_full_load == 'true' || r.is_full_load == true}, :message => '^Invalid/blank Truck Category'
  validate                  :invoice_number_should_be_unique_check # due to the vihan they need the invoice number validation
  # validate :invoice_number_should_be_unique_check, unless: :skip_invoice_validation_active?
  validate                  :invoice_number_size_validation
  validates_numericality_of :volumetric_weight_input, allow_nil: true
  validate                  :validate_billable_weight
  validates_presence_of     :provided_service_option_id, :if => Proc.new { |r| !r.draft_lr}, message: '^Service must be selected'

  #validates_uniqueness_of   :number, :scope => [:service_provider_id], :allow_blank => true, :message => '^Consignment number must be unique'
  # validate                  :c_city, :if => Proc.new { |r| r.changed?}
  validate                  :validate_cancel_reason, :if => Proc.new { |lr| lr.canceled? && lr.state_changed? }
  validates_numericality_of :consignment_value,    :greater_than_or_equal_to => 0, :allow_blank => true,
                            :message => '^Invoice value must be a valid positive number'
  validates_numericality_of :volume,    :greater_than_or_equal_to => 0, :allow_blank => true,
                            :message => '^Volume must be a valid positive number'
  #validates_numericality_of :weight, :greater_than => 0, :message => '^Weight must be entered for this Lr if this is a regular lr while creation and not for secondary lr'
  validate                  :validate_weight_numericality
  validates_presence_of     :weight_measure, :message => '^Weight measure must be entered'
  validate                  :delivered_at_should_be_valid, :if => Proc.new { |r| r.state == 'delivered'}
  validate                  :uniqueness_of_barcoded_items
  validate                  :validate_number_against_range, :if => Proc.new { |r| r.changed? && r.changes['number'].present? && r.read_attribute(:number).present? && r.parent_lr_id.blank?}
  validate                  :check_for_vehicle_inspection, on: :create
  # validate                  :validate_consignee_state_change, :if => Proc.new { |r| r.changed? && r.changes['consignee_state'].present? }
  validate                  :product_ids_selected_if_inventory_tracking, :if => Proc.new { |r| r.lr_contents.present? }
  after_save                :synchronize_primary_lr_offline
  after_save                :synchronize_outsourced_lr_offline
  after_save                :close_parent_lr_if_required, :if => Proc.new { |l| l.parent_lr_id.present? && l.closed? }
  after_save                :close_consignment_invoices, :if => Proc.new {|l| l.canceled? || l.delivered? }
  after_create              :trigger_analytics_job_for_analytics_lr
  after_destroy             :create_delete_analytics_job
  after_save                :send_later_analytics_jobs_for_related_models_for_lr,  if: Proc.new { |lr| lr.number_changed? || lr.state_changed? }
  extend_properties_with    :lr_extended_properties, default: { otp_mandatory: false, signature_mandatory: false, pickup_mandatory_documents: [Attachment::LR_COPY_DOCUMENT_TYPE], delivery_mandatory_documents: ["POD"], pickup_optional_documents: [], delivery_optional_documents: [], custom_package_labels: [], rto_lr_no_generation: true,  extn_can_print: true }, participants: :participants
  extend_properties_with    :lr_analytics_refs, default: Hash[ [ [:analytics_custom_data,{}], [:analytics_ref1, :ref1], [:analytics_ref2, :ref2] ] + (3..20).map{|i| ["analytics_ref#{i}".to_sym, nil]} ], participants: :participants
  extend_properties_with    :eta_recomputation, default: { automatic_eta_computation_required: false }, participants: :participants
  extend_properties_with    :eta_base_date_extended_properties, default: {custom_eta_base_date: nil}, participants: :participants
  configure_additional_ref [:service_provider_id, :shipper_id], 'Lr', {manage_privileges: :manage_consignment_additional_ref}
  #=============================================#
  acts_as_xapian :texts =>  [:number, :invoice_number, :consignor_company_name, :consignee_company_name,
                             :shipper_name, :service_provider_name,:delivery_order_numbers,
                             :consignor_city_and_state, :consignee_city_and_state, :readable_state,
                             :invoice_status, :provided_service_name, :procurement_service_provider_name,
                             :vehicle_number, :ref1, :ref2, :hold_status, :print_status, :package_print_status,
                             :pod_status, :delivery_branch_status, :service_lane_status, :inventory_reference,
                             :confirmation_status, :closed, :delivery_ref1, :delivery_ref2],
                 :terms =>  [[:service_provider_id_to_s, "T", "service_provider"],
                             [:consignor_company_id_to_s, "S", "sender"],
                             [:consignee_company_id_to_s, "R", "recipient"],
                             [:current_location, "L", "location"],
                             [:serving_facility_at_origin_id_to_s, "E", "pickup_branch"],
                             [:serving_facility_at_destination_id_to_s, "D", "delivery_branch"],
                             [:source_inventory_facility_id_to_s, "G", "source_inventory_facility_id"],
                             [:target_inventory_facility_id_to_s, "H", "target_inventory_facility_id"],
                             [:mediator_id_to_s, "J", "mediator"],
                             [:is_secondary_to_s, "W", "reference1"],
                             [:shipper_id_to_s, "C", "customer"]
                            ]
  #=============================================#
  # def skip_invoice_validation=(value)
  #   write_attribute(:skip_invoice_validation, value)
  # end

  # def skip_invoice_validation
  #   read_attribute(:skip_invoice_validation)
  # end

  def skip_invoice_validation_active?
    skip_invoice_validation.to_s == 'true'
  end

  def self.allowed_delay_reason_list(company_id=nil)
    CategoryCode.list_for(REASON_FOR_DELAY, true, company_id)
  end

  def self.put_on_hold_reason_list(company_id)
       CategoryCode.list_for(PUT_ON_HOLD, true, company_id)
  end
  def self.remove_from_hold_reason_list(company_id)
       CategoryCode.list_for(REMOVE_FROM_HOLD, true, company_id)
  end
  def self.reason_for_canceling_list(company_id)
       CategoryCode.list_for(REASON_FOR_CANCELING , true, company_id)
  end

  def self.cancel_reason_other(company_id)
    code = CategoryCode.where(name: "Other", category:"ReasonForCanceling", company_id: company_id).last.try(:id) 
    code = CategoryCode.where(name: "Other", category:"ReasonForCanceling", company_id: nil).last.try(:id) if code.blank?
    code
  end

  def set_charge_line_items_for_multileg
    return_or_build_charge_line_items if request.present? && request.pickup_request_type == "CONSIGNMENT"
  end

  def reference_type1_list(select_option=true)
    return @reference_type1_list if @reference_type1_list.present?
    @reference_type1_list = requestable.reference_type1_list(select_option) if requestable.respond_to?(:reference_type1_list)
    @reference_type1_list ||= CategoryCode.list_with_name(DELIVERYREFERENCE_TYPE1, select_option, shipx_customer.try(:id))
    @reference_type1_list
  end

  # def to_xml(options)
  #   options[:indent] ||= 2
  #   xml = options[:builder] ||= Builder::XmlMarkup.new(:indent => options[:indent])
  #   xml.instruct! unless options[:skip_instruct]
  #   attrs = options[:methods].present? ? options[:methods] : EVENT_ATTRS
  #   xml.event do
  #     attrs.each do |attr|
  #       next unless respond_to?(attr)
  #       value = send(attr)
  #       value = value.send(:xmlschema) if value.respond_to?(:xmlschema)
  #       xml.tag!(attr.to_s.gsub("_", "-"), value) if respond_to?(attr)
  #     end
  #   end
  # end

  def reference_type2_list(select_option=true)
    return @reference_type2_list if @reference_type2_list.present?
    @reference_type2_list = requestable.reference_type2_list(select_option) if requestable.respond_to?(:reference_type2_list)
    @reference_type2_list ||= CategoryCode.list_with_name(DELIVERYREFERENCE_TYPE2, select_option, shipx_customer.try(:id))
    @reference_type2_list
  end

  def number
    outsourced_lr_number.presence || read_attribute(:number).presence || DRAFT
  end

  def ils_lr_create_date
    self.try(:created_at).strftime("%Y-%m-%d") if self.try(:created_at).present?
  end

  def high_date
    Date.today.strftime("%Y-%m-%d")
  end

  def low_date
    (Date.today - 170.days).strftime("%Y-%m-%d")
  end

  def consignee_facility_code
    self.consignee_address.try(:code) if self.consignee_address.present?
  end

  def volumetric_weight_input_attr
    self.read_attribute(:volumetric_weight_input)
  end

  def volumetric_weight_input
    if self.read_attribute(:volumetric_weight_input).present?
      return self.read_attribute(:volumetric_weight_input)
    elsif master_lr.consignment_invoice.present? && master_lr.send(:invoice_volumetric_weight_in_kgs).to_f > 0
      self.master_lr.send("invoice_volumetric_weight_in_#{volumetric_weight_input_measure.downcase}".to_sym)
    elsif self.requestable.is_a?(Manifest) && self.requestable.total_chargable_weight_in_kgs > 0
      self.requestable.send("total_chargable_weight_in_#{volumetric_weight_input_measure.downcase}".to_sym)
    elsif content_volumetric_weight_in_kgs.present? && content_volumetric_weight_in_kgs.to_f > 0
      self.send("content_volumetric_weight_in_#{volumetric_weight_input_measure.downcase}".to_sym)
    elsif product_volumetric_weight_in_kgs.present? && product_volumetric_weight_in_kgs.to_f > 0
      return nil if product_volumetric_weight_in_kgs.to_f < weight_in_kgs.to_f
      self.send("product_volumetric_weight_in_#{volumetric_weight_input_measure.downcase}".to_sym)
    end
  end

  def volumetric_weight_input_measure
    if self.read_attribute(:volumetric_weight_input_measure).present? && self.read_attribute(:volumetric_weight_input).present?
      self.read_attribute(:volumetric_weight_input_measure)
    elsif weight_measure.present?
      self.weight_measure
    elsif master_lr.consignment_invoice.present? && master_lr.send(:invoice_volumetric_weight_in_kgs).to_f > 0
      self.master_lr.consignment_invoice.map(&:weight_measure).uniq.first
    elsif content_volumetric_weight_in_kgs.present? && content_volumetric_weight_in_kgs.to_f > 0
      lr_contents.map(&:weight_measure).uniq.first
    elsif product_volumetric_weight_in_kgs.present? && product_volumetric_weight_in_kgs.to_f > 0
      lr_contents.map(&:weight_measure).uniq.first
    end
  end

  def self.find(*args)
    if args[0] == :all
      where(args[1] || {}).to_a  # Handle the find(:all) case
    else
      super  # Call the original method for other cases
    end
  end

  def analytics_custom_data_json
     return {}.to_json unless analytics_custom_data.present? && analytics_custom_data.respond_to?(:to_json)
     analytics_custom_data.to_json
  end

  def closed?
    delivered? || canceled? || is_closed.present?
  end

  def invoice_status
    invoice_id.present? ? 'invoiced' : 'uninvoiced'
  end

  def pod_status
    pod_received? ? "pod_received" : "pod_not_received"
  end

  def confirmation_status
    confirmed? ? "confirmed" : "unconfirmed"
  end

  def closed
    is_closed.present? ? "closed" : "not_closed"
  end

  def consolidatable?
    transport_order_extension.present? && transport_order_extension.try(:consolidate) == true
  end

  def unconfirmed?
    transport_order_extension.try(:draft).present?
  end

  def confirmed?
    !unconfirmed?
  end

  def service_lane_status
    extn_attr "service_lane_status" do 
      v = service_lane_name.presence 
      [v || "service_lane_unassigned", v.present?]
    end
  end

  def inventory_reference
    extn_attr "inventory_reference" do 
      [contents.map(&:inventory_reference).select(&:present?).join(", "), dispatched?]
    end
  end

  def print_status
    print_count.to_i > 0 ? "lr_printed" : "pending_lr_print"
  end

  def package_print_status
    package_print_count.to_i > 0 ? "label_printed" : "pending_label_print"
  end

  def is_secondary_to_s
    is_secondary? ? "Y" : "N"
  end

  def task_location
    _id, _desc = nil, nil
    if consignor_address_id.present? && consignor_company_id.present? && consignor_company_id == shipper_id
      _id, _desc = consignor_address_id, consignor_address.try(:full_name)
    elsif consignee_address_id.present? && consignee_company_id.present? && consignee_company_id == shipper_id
      _id, _desc = consignee_address_id, consignee_address.try(:full_name)
    elsif consignor_address_id.present?
      _id, _desc = consignor_address_id, consignor_address.try(:full_name)
    else
      _id, _desc = nil, "#{consignor_city}, #{consignor_state}"
    end
    [_id, _desc]
  end

  def delivery_branch_status
    extn_attr "delivery_branch_status" do 
      status = serving_facility_at_destination_id.present? && serving_facility_at_destination_id == last_known_transit_point_id ? "unloaded_at_delivery_hub" : "awaited_at_delivery_hub"
      [status , status == "unloaded_at_delivery_hub" ]
    end
  end

  def validate_dispatch_from_challan
    errors.add(:dispatch_date_and_time, '^Dispatch date cannot be blank') if dispatch_date_and_time.blank?
    errors.add(:base, "Invoice details cannot be blank")  if consignment_invoice.blank?
    errors.add(:base, 'Dispatch date cannot be future') if Time.parse(dispatch_date_and_time) > Time.current + 2.minutes
    errors.add(:base, 'Dispatch date cannot be less than Ready for Pickup date') if Time.parse(dispatch_date_and_time) < ready_for_pickup_at
    errors.add(:base, 'Dispatch date cannot be less than Challan dispatch date') if Time.parse(dispatch_date_and_time) < Time.parse(create_lr_from_dispatched_challan)
  end

  def cancel!(attrs={})
    if cancelable?
      Lr.shipx_transaction do
        force_cancel!(attrs)
      end
    else
      false
    end
  end

  def force_cancel!(attrs={})
    Lr.transaction do
        attrs = (attrs || {})
        # deconsolidate! if child_lrs.present?
        _invoice = invoice
        update_attributes!(attrs.merge(state: CANCELED, current_location_facility_id: nil, is_closed: true, invoice_id: nil))
        record_cancel_event!(_invoice)
        manifest_lrs.delete_all
        display_package_items.map(&:destroy)
        if _invoice.present? && _invoice.transport_orders.count == 0
         attrs[:reason_code_id] = attrs[:reason_for_canceling]
         attrs[:notes]          = attrs[:reason_for_canceling_additional_text]
         _invoice.cancel!(attrs)
        end
        payments.select(&:active?).map(&:cancel!)
        quote.update_attributes!(:status => Request::PROCESSED) if quote.present? && quote.consignments_created?
        if procurement_request.present?
           transport_order = procurement_request.transport_order
           transport_order.present? ?
             transport_order.cancel_secondary_transport_order! :
             procurement_request.cancel_procurement_request # proc request in created/booked status
        end
        from_challan.try(:cancel_secondary_transport_order!)
        revision_request_headers.map(&:destroy)
        internal_consignment_pods.map(&:destroy)
        close_consignment_invoices
        mark_eway_apis_as_do_not_process
    end
  end

  def can_close_last_mile_lr?
    return false
    # self.try(:last_mile_parent_lr).present? && !self.delivered? && (!self.requestable.send(:active_manifest_lrs).present? || self.requestable.send(:active_manifest_lrs).detect{|mlr| !mlr.manifest.dispatched?}.present?)
  end

  def remove_last_mile_child_lr!(type=nil)
    Lr.transaction do
      lmlr = last_mile_child_lr
      return unless lmlr.present?
      pr = lmlr.request
      lmlr.destroy
      pr.destroy if pr.present?
      create_general_event({description: "Last mile LR closed Manually"}) if type == "manual"
    end
  end

  def disassociate_last_mile_child_lr
    Lr.transaction do
      lmcl = last_mile_child_lr
      if lmcl.can_close_last_mile_lr?
       lmcl.update_attributes!(state: Lr::CANCELED, invoice_id: nil, current_location_facility_id: nil)
       lmcl.send(:record_cancel_event!)
       lmcl.cancel_proc_req_and_responses(lmcl.requestable,true)
       sp_name = lmcl.service_provider.try(:name)
       number  = lmcl.number
       create_general_event({description: "Last mile LR closed against #{sp_name}(#{number})."})
      end
    end
  end

  def call_caller
    puts "LR CREATED ################################################################################"
    caller
    puts "LR ENDED#########################################################################################################################"
  end

  def call_extension_after_create
    ExtensionManager.call_extension(:lr_after_create, participants,  lr: self, user: get_current_user)
  end

  def close!(attrs={})
    raise ShipxException.new("Please enter closing type", self) if attrs['close_type'].blank?
    raise ShipxException.new("Invoice is already Submitted", self) if invoice&.status == "submitted"
    current_user = get_current_user
    if (closeable? || (closed? && split?) || (closed? && request_rto? && child_lrs.present?) ) && can_close_consignment?
      Lr.shipx_transaction do
        update_attributes!(:state => attrs['close_type'], :current_location_facility_id => nil, :is_closed => true, :reason_for_canceling => attrs['reason_for_canceling'],
                           :reason_for_canceling_additional_text => attrs['reason_for_canceling_additional_text'])
        self.create_or_update_transport_order_extension!(:reason_for_canceling_text => attrs[ "transport_order_extension_attributes"].try(:[], "reason_for_canceling_text"))
        quote.update_attributes!(:status => Request::PROCESSED) if quote.present? && quote.consignments_created?
        # deconsolidate! if child_lrs.present?
        manifest_lrs.where("unloaded_at_location is null").map{ |mlr| mlr.unload!(Time.current, last_known_transit_point_id.presence || consignor_address_id) }
        record_appropriate_close_event!(attrs['close_type'], attrs['occurred_at'], attrs['reason_for_canceling_additional_text'])
        mark_as_not_rated! if automatic_charge_computation_required? && (attrs['close_type'] == CANCELED || !keep_lgd_ugd_as_rated)
        record_close_for_associates(attrs)
      end
    else
      false
    end
  end

  def close_with_error_handling(attrs={})
    begin
       close!(attrs)
    rescue => e
       errors.clear
       errors.add(:base, e.message)
       false
     end
  end

  def cancelable?
    (created? || pickup_recorded?) && requestable.blank? && !has_active_manifest? && (invoice.blank? || invoice.transport_orders.count > 1 || invoice.can_cancel_invoice?) && has_cancelable_payments?
  end

  def has_cancelable_payments?
    payments.blank? || payments.select(&:cancel_payment_entry_allowed?) == payments.select(&:active?)
  end

  def closeable?
    !closed?
  end

  def canceled?
    state == CANCELED
  end

  def unclaimed?
    state == UNCLAIMED_GOODS
  end

  def lost?
    state == LOST_GOODS
  end

  def rto?
    state == RTO
  end

  def request_rto?
    state == REQUEST_RTO
  end

  def split?
    state == SPLIT
  end

  def reason_for_canceling
    code = read_attribute(:reason_for_canceling)
    transport_order_extension.try(:reason_for_canceling_text).presence || REASONS_FOR_CANCELING_HASH[code] 
  end

 def validate_cancel_reason
    errors.add(:base, "Invalid Reason for Cancelling") if read_attribute(:reason_for_canceling).present? && Lr.reason_for_canceling_list(shipx_customer_id).detect{|_rec| _rec.last.present? && _rec.last == read_attribute(:reason_for_canceling)}.blank?
  end 

  def reason_for_delay
    reason_for_delay_code.try(:name)
  end

  def manage_by_facility_id
    serving_facility_at_origin_id.presence || service_provider.primary_facility_id
  end

  def service_string
    extn_attr "service_string" do 
      v = nil
      if service.present?
        v =service.name
      elsif provided_service_option.present?
        v = provided_service_option.name
      else
        v = service_name
      end
      [ v , v.present? ]
    end
  end
# we already have has_many relationship 
  # def pod_events
  #   events.where(event_type: Event::POD_COPY_RECEIVED).all
  # end

  # def epod_events
  #   events.where(event_type: Event::EPOD_COPY_RECEIVED).all
  # end

  ['pod', 'epod'].each do |rel|
    define_method("#{rel}_attached_by") { self.send("#{rel}_events".to_sym).first&.recorded_by }
    [:name, :id, :code].each do |attr|
      define_method("#{rel}_attached_by_company_#{attr}") { self.send("#{rel}_events".to_sym).first&.creator&.company&.send(attr) }
    end
  end

  def all_events(user, external_tracking=false, from_time=nil, to_time=nil,event_count=nil)
    evnts = []
    evnts.push(*vehicle_order_events) if challan.is_a?(VehicleOrder)
    evnts.push(*manifest_events(external_tracking))
    evnts.push(*outsourced_from_lr.chained_transport_order_events(external_tracking)) if outsourced_from_lr.present?
    if outsourced_lr.present?
      evnts.push(*outsourced_lr.chained_transport_order_events(external_tracking))
    elsif is_full_load? && challan.present?
      evnts.push(*challan.chained_transport_order_events(external_tracking))
    end
    evnts.push(*self_events(evnts, external_tracking))
    evnts = evnts.select{ |e| user.subscribed_event_type?(e.entity_type, e.event_type) } if user.present?
    evnts = evnts.select { |e| (from_time.blank? || e.created_at > from_time) && (to_time.blank? || e.created_at <= to_time) } if from_time.present? || to_time.present?
    evnts = evnts.sort_by(&:occurred_at)
    evnts = modify_events_for_tracking(evnts, external_tracking)
    evnts = evnts.last(event_count) if event_count.present? && evnts.count >= event_count
    evnts
  end

  def vehicle_order_events
    challan.copiable_events(event_types = EXTERNAL_TRACKING_EVENT_TYPES)
  end

  def self_events(evnts=[], external_tracking=false)
    dispatch_exists = evnts.any? { |e| e.event_type == Event::DISPATCHED }
    self_events = events
    self_events = self_events.where(event_type: [Event::CREATED, Event::DELIVERED, Event::DISPATCHED, Event::POD_COPY_RECEIVED] + EXTERNAL_DISPLAY_EVENT_TYPES) if external_tracking
    self_events = self_events.reject { |x| x.event_type == Event::DISPATCHED } if dispatch_exists
    self_events
  end

  def manifest_events(external_tracking=false)
    _includes = [:manifest, :creator, :updater, :loaded_at_facility, :unloaded_at_facility]
    Array.new.tap do |evnts|
      manifest_lrs.includes(_includes).each do |manifest_lr|
        evnts.push(manifest_lr.load_event) if manifest_lr.loaded_lr? && !external_tracking && manifest_lr.loaded_at.present?
        evnts.push(manifest_lr.unload_event) if manifest_lr.unloaded_lr? && manifest_lr.unloaded_at.present? && manifest_lr.unloaded_at < Rails.application.config.generate_fake_events_date
      end
      evnts.push(*Manifest.tracking_events_for(self.id, external_tracking)) # this line is returning event of trip dispatch
    end
  end

  def modify_events_for_tracking(evnts, external_tracking=false)
    delivery_event = evnts.detect { |e| e.event_type == Event::DELIVERED }
    if external_tracking
      evnts = evnts.reject { |e| e.event_type != Event::POD_COPY_RECEIVED && e.occurred_at > delivery_event.occurred_at } if delivery_event.present?
      evnts = evnts.map { |e| e.description = Event.tracking_event_description(e); e }
    else
      evnts = evnts.reject { |e| INTERNAL_DISPLAY_EVENT_TYPES.include?(e.event_type) && e.occurred_at > delivery_event.occurred_at } if delivery_event.present?
    end
    evnts
  end

  def record_pickup
    self.state = PICKUP_RECORDED if !dispatched?
    self.is_pickup_recorded = true
  end

  def record_pod
    self.state = 'delivered'
  end

  def pickup_complete?
    is_pickup_recorded == true ? true : false
  end

  def record_pickup?
    !(pickup_complete? || dispatched?)
  end

  def distance_present?
    r = extn_attr "distance_present?" do
      v = false
      if serving_facility_at_origin_id == serving_facility_at_destination_id
        v = true
      else
        v = facility_pair.present? && facility_pair.distance > 0.0 ? true : false
      end
      [ v , v ]
    end
    r.is_a?(String) ? "true" == r : r 
  end

  def facility_pair
    return @facility_pair if @facility_pair.present?
    from_facilities = [consignor_address, consignor_address.try(:facility_for, service_provider_id, true)].uniq.compact
    to_facilities = [consignee_address, consignee_address.try(:facility_for, service_provider_id, true)].uniq.compact
    from_coordinates = from_facilities.map { |f| f.set_coordinate unless f.coordinate.present?; f.coordinate }.compact
    to_coordinates = to_facilities.map { |f| f.set_coordinate unless f.coordinate.present?; f.coordinate }.compact
    if from_coordinates.present? && to_coordinates.present?
      @facility_pair = FacilityPair.where(origin_coordinate_id: from_coordinates.map(&:id)).
                          where(destination_coordinate_id: to_coordinates.map(&:id)).
                          where(service_provider_id: service_provider_id).first
    end
    @facility_pair ||= FacilityPair.new
  end

  def pickup_facility_pair
    return @pickup_facility_pair if @pickup_facility_pair.present?
    from_facilities = [consignor_address, consignor_address.try(:facility_for, service_provider_id, true)].uniq.compact
    to_facilities = [serving_facility_at_origin].compact
    from_coordinates = from_facilities.map { |f| f.set_coordinate unless f.coordinate.present?; f.coordinate }.compact
    to_coordinates = to_facilities.map { |f| f.set_coordinate unless f.coordinate.present?; f.coordinate }.compact
    if from_coordinates.present? && to_coordinates.present?
      @pickup_facility_pair = FacilityPair.where(origin_coordinate_id: from_coordinates.map(&:id)).
                          where(destination_coordinate_id: to_coordinates.map(&:id)).
                          where(service_provider_id: service_provider_id).first
    end
    @pickup_facility_pair ||= FacilityPair.new
  end

  def drop_facility_pair
    return @drop_facility_pair if @drop_facility_pair.present?
    from_facilities = [serving_facility_at_destination].compact
    to_facilities = [consignee_address, consignee_address.try(:facility_for, service_provider_id, true)].uniq.compact
    from_coordinates = from_facilities.map { |f| f.set_coordinate unless f.coordinate.present?; f.coordinate }.compact
    to_coordinates = to_facilities.map { |f| f.set_coordinate unless f.coordinate.present?; f.coordinate }.compact
    if from_coordinates.present? && to_coordinates.present?
      @drop_facility_pair = FacilityPair.where(origin_coordinate_id: from_coordinates.map(&:id)).
                          where(destination_coordinate_id: to_coordinates.map(&:id)).
                          where(service_provider_id: service_provider_id).first
    end
    @drop_facility_pair ||= FacilityPair.new
  end

  # This method is for quote => booking => lr process.
  def self.build_lr_from_quote(q)

    lr = self.new
    if q && q.is_booked?
      lr.request_id             = q.id
      lr.shipper_id             = q.shipper_id
      lr.payment_mode           = q.payment_mode
      if lr.consignment_type.blank?
        cc = CategoryCode.where(:name => q.pickup_request_type, :reference_1 =>  q.system_request_type).last
        if cc.present? && cc[:reference_6].present?
          name = cc.reference_6.split[0]
          ct = CategoryCode.where(:name => name, :category => "ConsignmentType").last
          lr.create_or_update_transport_order_extension!({consignment_type: ct.name}) if ct.present?
        end
      end
      if q.weight_updated_manually?
        lr.weight                  = q.chargable_weight
        lr.weight_measure          = q.chargable_measure
        lr.weight_updated_manually = true
      else
        lr.weight_updated_manually = false
      end
      lr.is_full_load           = q.is_full_load
      lr.service_provider_id    = q.booked_with_service_provider.try(:id)
      lr.distance               = q.try(:distance)
      lr.is_pickup_from_door    = true # from pickup request door delivery & door pickup is always true
      lr.is_drop_to_door        = true
      lr.ready_for_pickup_at    = q.ready_for_pickup_at
      lr.ref1                   = q.invoice_number.presence
      lr.invoice_number         = q.invoice_number.presence

      lr.provided_service_option_id = q.booked_service_provider_response.provided_service_option_id
      if lr.provided_service_option_id.blank?
        lr.service_id               = q.is_full_load? ? Service.ftl_service.try(:id) : Service.partial_load_service.try(:id)
      else
        lr.service_id               = ProvidedServiceOption.find(lr.provided_service_option_id).service_option.service_id
      end
      lr.truck_category_id          = q.truck_category_id

      lr.serving_facility_at_origin_id      = q.booked_service_provider_response.try(:serving_facility_id)
      if lr.outsourced?
        lr.serving_facility_at_destination_id = lr.serving_facility_at_origin_id
      else
        lr.serving_facility_at_destination_id = q.booked_service_provider_response.try(:delivery_facility_id)
      end
      lr.creator_shipper_facility_id        = q.creator_shipper_facility_id
      lr.response_id                        = q.booked_service_provider_response.try(:id)
      lr.mediator_id                        = q.booked_service_provider_response.try(:mediator_id)

      lr.consignor_company_name = q.consignor_company_name
      lr.consignor_company_id   = q.consignor_company_id
      lr.consignee_company_name = q.consignee_company_name
      lr.consignee_company_id   = q.consignee_company_id

      lr.consignor_name    = q.display_consignor_name
      lr.consignor_phone   = q.display_consignor_phone
      lr.consignor_email   = q.display_consignor_email

      lr.consignee_name    = q.display_consignee_name
      lr.consignee_phone   = q.display_consignee_phone
      lr.consignee_email   = q.display_consignee_email

      if q.origin_facility_id.present? && q.origin_facility.present?
        q_origin_facility          = q.origin_facility
        lr.consignor_address_id    = q.origin_facility_id
        lr.consignor_address_line1 = q_origin_facility.address_line1
        lr.consignor_address_line2 = q_origin_facility.address_line2
        lr.consignor_address_line3 = q_origin_facility.address_line3
        lr.consignor_city          = q_origin_facility.city
        lr.consignor_state         = q_origin_facility.state
        lr.consignor_pin           = q_origin_facility.pin
      else
        lr.consignor_city          = q.origin_city
        lr.consignor_state         = q.origin_state
        lr.consignor_address_line3 = q.pickup_area_name
        lr.consignor_pin           = q.pickup_pincode
      end

      if q.destination_facility_id.present? && q.destination_facility.present?
        q_destination_facility     = q.destination_facility
        lr.consignee_address_id    = q.destination_facility_id
        lr.consignee_address_line1 = q_destination_facility.address_line1
        lr.consignee_address_line2 = q_destination_facility.address_line2
        lr.consignee_address_line3 = q_destination_facility.address_line3
        lr.consignee_city          = q_destination_facility.city
        lr.consignee_state         = q_destination_facility.state
        lr.consignee_pin           = q_destination_facility.pin
      else
        lr.consignee_city          = q.destination_city
        lr.consignee_state         = q.destination_state
        lr.consignee_address_line3 = q.delivery_area_name
        lr.consignee_pin           = q.delivery_pincode
      end

# handled in the copy_rates_from_response
#      if q.respond_to?(:booked_response) && q.booked_response.try(:contract_id).blank? && q.booked_response.try(:total_charge).to_f > 0.0
#        lr.build_or_fetch_transport_order_extension({is_market_vehicle: true})
#      end
    end
    lr
  end

  def set_and_save(consignor_req=false, consignee_req=false)
    self.payment_mode = Lr::TO_BILL # because consignor is shipper location mostly, consignee is service_provider
    self.is_pickup_from_door = true
    self.is_drop_to_door = true
    self.is_full_load = false

    if self.consignor_address.present?
      f = self.consignor_address
      self.consignor_address_line1 = f.address_line1
      self.consignor_address_line2 = f.address_line2
      self.consignor_address_line3 = f.address_line3
      self.consignor_city          = f.city
      self.consignor_state         = f.state
      self.consignor_pin           = f.pin

      self.consignor_company_id    = f.company_id
      self.consignor_company_name  = f.company.name
    else
      errors.add(:base, 'Origin should be selected') if consignor_req
    end
    if self.consignee_address.present?
      f = self.consignee_address
      self.consignee_address_line1 = f.address_line1
      self.consignee_address_line2 = f.address_line2
      self.consignee_address_line3 = f.address_line3
      self.consignee_city          = f.city
      self.consignee_state         = f.state
      self.consignee_pin           = f.pin

      self.consignee_company_id    = f.company_id
      self.consignee_company_name  = f.company.name
    else
      errors.add(:base, 'Destination should be selected') if consignee_req
    end
    return false if errors.present?
    self.should_generate_lr_number = true
    generate_and_set_lr_number
    save
  end

  def self.build_partial_load_lr_for_service_provider(user)
    # Assuming LR number will be entered by the user.
    self.new(:service_provider_id => user.employed_by.try(:id),
             :is_full_load => false,
             :total_charge => 0.0,
             :service_id => Service.partial_load_service.try(:id))
  end

  def full_load?
    # ideally pickup request should also have provided_service_options
    v = extn_attr "full_load?" do 
      v = false
      if service.present?
        v = service.is_full_load
      else
        v = is_full_load
      end
      [ v , true ]
    end
    v.is_a?(String) ? v == "true" : v 
  end

  def supervisor_name_and_id_list
    list = [["Select", nil]]
    if quote_id
      list = list + quote.origin_facility.users.map { |u| [u.name, u.id] } if quote.origin_facility
    end
    if quote_service_provider_response_id && quote_service_provider_response.serving_facility_id
      list = list + quote_service_provider_response.serving_facility.users.map { |u| [u.name, u.id] } if quote_service_provider_response.serving_facility
    end
    list = list + service_provider.users.map { |u| [u.name, u.id]} if list.size == 1
    list
  end

  def build_lr_contents(i_quote=nil)
    input_quote = i_quote || quote
    if input_quote
      input_quote.consignment_contents.each do |c|
        if lrs_check_for_autofill_units?
          un_units = c.units.to_i - allocated_lr_content_units(c)
        end
        unallocated_units =  lrs_check_for_autofill_units? ? ( un_units < 0 ? 0 : un_units ) : c.units
        self.lr_contents.build(:product_name    => c.try(:description),
                          :units           => unallocated_units,
                          :unit_type       => c.unit_type,
                          :length          => c.length,
                          :width           => c.width,
                          :height          => c.height,
                          :uom             => c.dimensional_uom,
                          :product_id      => c.product_id,
                          :is_delivered    => false,
                          :units_delivered => nil,
                          :units_damaged   => nil,
                          :units_short     => nil,
                          :is_full_load    => is_full_load,
                          :request_id      => c.original_request_id,
                          :inventory_reference => c.inventory_reference.to_s,
                          :weight_input     => c.try(:weight),
                          :weight_measure => c.try(:unit_weight_measure)
                         )
      end
    end
  end

  def find_consolidatable_consignment
  	c_ref1 = ref1.present? ? ref1 : [nil,""]
  	c_ref2 = ref2.present? ? ref2 : [nil,""]
    consignment = Lr.joins(:transport_order_extension).where(state: 'created').
                 where(transport_order_extensions: {consolidate: true, draft: true}).
                 where(consignor_company_id: consignor_company_id).
                 where(consignor_address_id: consignor_address_id).
                 where(consignee_company_id: consignee_company_id).
                 where(consignee_address_id: consignee_address_id).
                 where(provided_service_option_id: provided_service_option_id).
                 where(ref1: c_ref1).
                 where(ref2: c_ref2).
                 where(payment_mode: payment_mode).
                 where(weight_measure: weight_measure).
                 readonly(false).try(:first)
  end

  def create_and_record_pickup_if_required(user, attrs={})
    Lr.shipx_transaction do
      flag = false
      from_challan = from_challan_id.present? ? find_secondary_transport_order_for(self.from_challan_id) : nil
      existing_lr_count = from_challan.try(:existing_lr_count).to_i
      existing_lr_count = 0 if existing_lr_count == 1 && from_challan.requestable_for_billing.is_a?(Lr) && from_challan.requestable_for_billing == self

      if from_challan.present?
        self.vehicle_id = from_challan.vehicle.try(:id)
        self.driver1_id = from_challan.driver1_id
        self.driver2_id = from_challan.driver2_id
        #self.build_or_fetch_transport_order_extension({is_market_vehicle: true}) if (response.blank? || response.total.to_f <= 0) && from_challan.try(:market_vehicle?).presence
      end
      self.build_or_fetch_transport_order_extension({draft: true}) if draft_lr

      if self.record_pickup_flag == 'true'
        flag = record_pickup_and_save(user, attrs)
      else
        # remove the values which UI is setting by default
        self.loading_finished_at = nil
        self.vehicle_arrived_at = nil
        self.pickup_reported_by = nil
        save_with_update_invoice!
        flag = true
      end
      flag = quote.mark_as_consignments_created! if flag && self.change_request_to_consignments_created?

      manifest = nil
      if from_challan.present?
        manifest = from_challan.find_trip_by_challan
        begin
          manifest = from_challan.find_or_create_trip_by_challan(lane_id) if manifest.blank? && (existing_lr_count > 0 || can_create_trip_for_vehicle_indent)
        rescue Exception => e
          self.errors.add(:base, e.message)
          raise ActiveRecord::Rollback &&  false
        end
      end
      if manifest.present?
        # Add current LR to manifest
        from_challan.add_lrs_to_trip_by_challan([self], consignee_address_id || creator.try(:facility_id))

        if from_challan.dispatched?
          lrs = Lr.where(from_challan_id: from_challan.id).uncanceled.all
          lrs.each do |lr|
            next if manifest.lrs.include?(lr) || lr == self
            lr.update_attributes!(from_challan_id: nil)
            manifest.add_lrs_with_exception([lr.id], lr.try(:consignee_address_id).presence || lr.try(:serving_facility_at_destination_id).presence || manifest.creator.try(:facility_id))
          end
          if !manifest.dispatched?
            event = from_challan.events.where(event_type: Event::DISPATCHED).first
            attrs = event.try(:attributes).presence || {"event_master_record_id"=>EventMasterRecord.find_by_entity_type_and_name(self.class.name, Lr::DISPATCHED).try(:id), "location_type"=>"event_facility", "event_location_facility_id"=>manifest.origin_facility_id, "occurred_at"=>DateTime.now.strftime('%d-%b-%Y %I:%M %p'), "reported_by"=> user.name, "description"=>""} # TODO: fill default values
            attrs[:event_location_facility_id] = manifest.origin_facility_id if manifest.origin_facility_id.present?
            attrs[:seal_number] = "auto"  if manifest.send(:seal_number_required?)
            begin
              manifest.dispatch(attrs)
            rescue Exception => e
              self.errors.add(:base, e.message)
              flag = false
              raise ActiveRecord::Rollback
            end
          else
            _dispatch_time = dispatch_date_and_time.present? && Time.zone.parse(dispatch_date_and_time) || Time.current
            force_dispatch_lr(manifest, _dispatch_time) # Dispatch current
          end
        end
      end
      flag
    end
  end

  def can_create_trip_for_vehicle_indent
    shipper.create_trip_always_for_vehicle_indent || service_provider.create_trip_always_for_vehicle_indent
  end

  def force_dispatch_lr(manifest,dispatch_date = Time.now)
    dispatch_attributes = self.send(:get_dispatch_attributes, dispatch_date)
    dispatch_attributes[:event_location_facility_id] = current_location_facility_id
    dispatch_attributes[:description] = "Force Added and dispatched (#{manifest.number})"
    dispatch!(dispatch_attributes, create_event=true, manifest_id=manifest.id, force_dispatch=true)
    manifest.update_manifest_lr_status(dispatch_attributes[:occurred_at], self.id)
  end

  def create_as_vehicle
    flag = false
    Lr.shipx_transaction do
      self.draft_lr = true
      flag = save!
      flag = quote.mark_as_consignments_created! if flag && self.change_request_to_consignments_created?
    end
    flag
  end

  def record_pickup_and_save(user, attrs={})
    #self.attributes = attrs it may be break something by senthil
    #return false unless validate_pick_details
    Lr.transaction do
      record_pickup
      self.pickup_reported_by = attrs[:pickup_reported_by].presence || user.try(:name)
      self.loading_finished_at = attrs[:loading_finished_at].presence || Time.now
      self.loading_supervisor_id = attrs[:loading_supervisor_id].presence || user.try(:id)
      self.pickup_notes = attrs[:pickup_notes].presence || attrs[:description]
      self.loading_finished_at += 30.seconds if self.loading_finished_at < 30.seconds.since
      _attrs = {}
      if master_lr != self
        _attrs = { pickup_reported_by: self.pickup_reported_by, loading_finished_at: self.loading_finished_at, loading_supervisor_id: self.loading_supervisor_id, pickup_notes: self.pickup_notes }
        _attrs[:state] = PICKUP_RECORDED if !master_lr.dispatched?
        _attrs[:is_pickup_recorded] = true
        master_lr.create_or_update_transport_order_extension!(pickedup_through: attrs[:pickedup_through].presence || DEFAULT_PICKEDUP_THROUGH)
      end
      _attrs[:lr_contents_attributes] = attrs[:lr_contents_attributes].presence if attrs[:lr_contents_attributes].present?
      master_lr.update_attributes!(_attrs) unless _attrs.blank?
      if attrs[:should_generate_lr_number] && !attrs[:draft_lr]
        should_gen_lr_number = true 
      else
        should_gen_lr_number = (attrs[:number].blank? && self.active_manifest&.pickup? && (self.active_manifest&.lr_number_generation_type&.downcase == Lr::LR_NUMBER_GENERATION_TYPE_SYSTEM.downcase || self.active_manifest&.lr_number_generation_type&.downcase == Lr::LR_NUMBER_GENERATION_TYPE_BOTH.downcase)) ? true : false
      end
      confirmable = is_draft? && should_gen_lr_number
      
      if is_draft?
        self.assign_attributes(attrs.select{|k,v| [:number, :weight, :weight_measure, :volume, :volume_measure, :payment_mode,
                                                  :consignment_invoice_attributes,
                                                  :consignee_pin, :consignee_company_name, :consignee_name,
                                                  :consignee_address_id, :consignee_state, :consignee_city, :consignee_company_id,
                                                  :consignee_address_line1, :consignee_address_line2, :ref1].include?(k)})
        self.special_service_lines_attributes = attrs[:special_service_lines_attributes] unless attrs[:special_service_lines_attributes].nil?
        self.draft_lr = false
        self.should_generate_lr_number = should_gen_lr_number
        self.number_generated_from_lr_range_id = attrs[:number_generated_from_lr_range_id] if attrs[:number_generated_from_lr_range_id].present?
        self.serving_facility_at_destination_id = nil if can_make_delivery_branch_id_as_nil?
      end
      _risk_at_event_to_be_created = attrs[:risk].present? && attrs[:risk].to_s.downcase != self.risk_at&.to_s&.downcase
      _risk_event_description = "Consignment Risk changed from #{self&.risk_at&.camelize.presence || "As Per Contract"} to  #{attrs[:risk]&.camelize.presence || "As Per Contract"}" if _risk_at_event_to_be_created
      _toe_updated = self.create_or_update_transport_order_extension!({pickedup_through: attrs[:pickedup_through].presence || DEFAULT_PICKEDUP_THROUGH, risk_at: attrs[:risk].presence || self.risk_at })
      flag = save!
      
      update_invoice_number! if consignment_invoice.present?
      if flag
        confirm_lr_common_transaction if attrs[:number].present? || (confirmable && read_attribute(:number).present?)
        compute_rate_and_save_for_prepaid_lr if is_prepaid_lr? && charge_line_items.blank?
        event_location_id = self.consignor_address_id.presence || user.try(:facility_id)
        description = self.pickup_notes
        _event = self.events.new(:creator_id => user.try(:id),
                                 :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::PICKED).try(:id),
                                 :occurred_at => self.loading_finished_at.presence || attrs[:occurred_at].presence || Time.now,
                                 :reported_by => self.loading_supervisor.try(:name),
                                 :event_location_facility_id => event_location_id,
                                 :location_type => 'event_facility',
                                 :description => description, :lat => attrs[:lat], :lng => attrs[:lng])
        raise Exception.new("#{_event.val?.join(', ')}") unless _event.save
        
        self.create_general_event({:reported_by => user.try(:name),
                                          :event_location => user.try(:facility).try(:full_name),
                                          :event_location_facility_id => user.try(:facility).try(:id),
                                          description: _risk_event_description}) if _toe_updated && _risk_at_event_to_be_created
        flag = errors.blank?
      end
      flag
    end
  end
  
  def record_pickup_attempt(user, attrs={})
    Lr.transaction do
      reason_id = attrs[:reason]
      [self, self.master_lr].compact.uniq.map{|_lr| _lr.create_or_update_transport_order_extension!(pickup_attempt_reason_code_id: reason_id) } if reason_id.present?
      event_location_id = self.consignor_address_id || user.try(:facility_id)
      description =  pickup_attempt_reason_code.presence || ""
      description += " - #{attrs[:description]}" if attrs[:description].present?
      reason_id = CategoryCode.find_by_name_and_category(attrs[:description], "ReasonForPickupAttempt")&.id if reason_id.blank? && attrs[:description].present?
      _event = self.events.new(:creator_id => user.try(:id),
                               :event_type => Event::PICKUP_ATTEMPT,
                               :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::PICKUP_ATTEMPT).try(:id),
                               :occurred_at => attrs[:loading_finished_at].presence || attrs[:attempt_at].presence || attrs[:occurred_at].presence || Time.now,
                               :reported_by => (User.find_by_id(attrs[:loading_supervisor_id]).presence || user ).try(:name),
                               :event_location_facility_id => event_location_id,
                               :location_type => 'event_facility', :description => description,
                               :lat => attrs[:lat], :lng => attrs[:lng],
                               :operational_reason_code_id => reason_id)
      raise Exception.new("#{_event.val?.join(', ')}") unless _event.save
      attempt_count = self.events.where(event_type: Event::PICKUP_ATTEMPT).count
      [self, self.master_lr].compact.uniq.map{|_lr| _lr.create_or_update_transport_order_extension!(pickup_attempt_count: attempt_count) && attempt_wise_recompute} if errors.blank?
      errors.blank?
    end
  end

  def can_request_rto?
    return false if return_reason_code.present? || (parent_lr.present? && parent_lr.request_rto?)
    _can_request_rto = !request_rto? && (outsourced_lr.blank? || !outsourced_lr&.service_provider.try(:shipx_customer?)) && !(has_active_manifest? && !(active_manifest&.line_haul? || active_manifest&.delivery? || active_manifest.try(:lane).try(:is_service_lane?)))
    _can_request_rto && ((parent_lr.present? && parent_lr.split?) || (!created? || (current_location_facility_id == consignor_address_id ? manifests.present? : true)))
  end

  def return_reason_code
    CategoryCode.find_by_id(transport_order_extension.try(:return_reason_code_id))
  end

  [:id, :name, :reference_1, :reference_2].each{|s| define_method("return_reason_code_#{s.to_s}") { return_reason_code&.send(s) }}

  def record_request_rto_with_error_handling(attrs={}, current_user=nil)
    begin
      record_request_rto(attrs, current_user)
    rescue Exception => e
      errors.add(:base, e.message)
      false
    end
  end

  def record_request_rto(attrs={}, current_user=nil)
    return false unless can_request_rto?
    current_user = current_user.presence || User.find_by_id(current_user_id)
    return_to_facility = Facility.find_by_id(attrs[:return_to_facility_id]).presence || consignor_address
    _return_reason_code = CategoryCode.find_by_id(attrs[:return_reason_code_id])
    requires_child_for_return = _return_reason_code.try(:reference_2) == "Yes"
    requires_charge_for_return = _return_reason_code.try(:reference_1) == "No"
    Lr.transaction do
      [self, outsourced_from_lr, outsourced_lr].flatten.compact.each do |l|
        l.update_attributes(:state => Lr::REQUEST_RTO, :is_closed => true)
        l.create_or_update_transport_order_extension!(return_reason_code_id: attrs[:return_reason_code_id], return_facility_id: return_to_facility.try(:id))
      end
      if challan.present? && challan.dispatched? && !challan.delivered?
        challan.update_attributes(:state => TransportOrder::DELIVERED, current_location_facility_id: nil, :is_closed => true,
          delivered_at: Time.now, delivered_to_contact_name: current_user.try(:name))
        challan.events.create!(:creator_id => current_user.try(:id),
                          :event_type => Event::DELIVERED,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(challan.class.name, Event::DELIVERED).try(:id),
                          :occurred_at => Time.now,
                          :reported_by => current_user.try(:name),
                          :event_location => consignee_address.try(:full_name), :description => "Requested RTO",
                          :lat => consignee_address.try(:lat), :lng => consignee_address.try(:lng)
                          )
      end
      # if parent_lr.present? && parent_lr.split?
      #   update_return_for_child_lr(return_to_facility, requires_charge_for_return, current_user)
      if !has_active_manifest? || active_manifest.try(:lane).try(:is_service_lane?) || (active_manifest.delivery? && !active_manifest&.lane.try(:is_round_trip?) && !active_manifest.outsourced_delivery?)
        create_child_return_lr(return_to_facility, requires_charge_for_return, current_user) if requires_child_for_return
      end
      self.events.create!(:creator_id => current_user.try(:id),
                          :event_type => Event::REQUEST_RTO,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::REQUEST_RTO).try(:id),
                          :occurred_at => Time.now,
                          :reported_by => current_user.try(:name),
                          :event_location_facility_id => current_user.try(:facility).try(:id),
                          :description => attrs[:description].presence || "Request Return to #{return_to_facility.try(:full_name)} - Reason: #{_return_reason_code.try(:name)}"
                          )
      true
    end
  end

  def record_return_and_update_with_error_handling(attrs={})
    begin
      record_return_and_update(attrs)
    rescue Exception => e
      errors.add(:base, e.message)
      false
    end
  end

  def record_return_and_update(attrs={})
    intransit_update_reqd = self.dispatched? && !is_self_pickup_or_delivery?
    is_dispatched = self.dispatched?
    merge_attributes_delivery(attrs)

    self.state = TransportOrder::RTO
    #self.current_location_facility_id = consignee_address_id
    self.current_location_facility_id = nil

    return false if delivered?

    Lr.transaction do
      save!
      self.events.create!(:creator_id => current_user_id,
                          :event_type => Event::RTO,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::RTO).try(:id),
                          :occurred_at => self.delivered_at,
                          :reported_by => delivery_reported_by,
                          :event_location => delivered_at_location, :description => "Returned to #{delivered_to_contact_name}",
                          :lat => delivery_lat, :lng => delivery_lng
                          )

      if is_pod_copy_received.to_s == 'true' || attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE).present?
        user_facility = User.find_by_id(current_user_id).try(:facility)
        event_type = attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE).present? ? Event::EPOD_COPY_RECEIVED : Event::POD_COPY_RECEIVED
        event_description = attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE).present? ? 'EPOD Copy Received' : 'POD Copy Received'
        record_pod_event!(user_facility, current_user_id, self.delivered_at + 10.seconds, event_description,event_type )
      end

      if quote.present? && quote.is_a?(Quote) && quote.consignments_created? && quote.all_lrs_delivered_or_canceled?
        quote.update_attributes!(:status => Request::CLOSED)
        quote_service_provider_response.close! if quote_service_provider_response.present?
      end

      dispatch_inventory_update!(intransit_update_reqd) if !is_dispatched && is_self_pickup_or_delivery? && inventory_update_reqd_at_dispatch
      delivery_inventory_update!(intransit_update_reqd) if inventory_update_reqd_at_delivery
      # deconsolidate! if child_lrs.present?
      active_manifest_lrs.map { |mlr| mlr.unload!(self.delivered_at - 10.seconds, consignee_address_id) }
      manifests.map { |m| m.auto_close_on_unload?(consignee_address_id) && m.close_if_all_lrs_are_delivered!(consignee_address_id) }
      self.create_or_update_transport_order_extension!(delivered_through: delivered_through.presence || DEFAULT_DELIVERED_THROUGH)

      if SidekiqWorker.is_worker_active?(CreateCostRevenueRequestWorker)
        Rails.logger.info("lr---CreateCostRevenueRequestWorker---")
        CreateCostRevenueRequestWorker.perform_async(self.class.name,self.id) if requestable.present?
      else
        Rails.logger.info("lr---create_cost_revenue_for_requestable---")
        send_later :create_cost_revenue_for_requestable if requestable.present?
        #send_later :create_cost_revenue_for_requestable if requestable.present?
      end
      # record delivery for associated transport orders
      [outsourced_from_lr, secondary_transport_order, last_mile_parent_lr, from_challan].compact.uniq.each do |_to|
        if !_to.rto?
          flag = _to.record_return_and_update(extract_delivery_attrs(attrs))
          raise ShipxException.new("#{_to.id}: #{_to.number}: " + _to.errors.full_messages.join(","), self) unless flag
        end
      end
      record_cost_plus_charges_offline
      ExtensionManager.call_extension(:after_lr_delivery, participants, self)
      true
    end
  end

  def update_vehicle_arrived_at_destination_at(occurred_time = nil)
    return if occurred_time.blank?
    if vehicle_arrived_at_destination_at.present?
      self.vehicle_arrived_at_destination_at = occurred_time if vehicle_arrived_at_destination_at < occurred_time
    else
      self.vehicle_arrived_at_destination_at = occurred_time
    end
    self.save! if create_vehicle_arrived_event?(nil).present?
  end

  def record_pod_and_update_with_error_handling(attrs={})
    begin
      record_pod_and_update(attrs)
    rescue Exception => e
      errors.clear
      errors.add(:base, e.message)
      false
    end
  end

  def last_active_manifest_lr_purpose
    last_active_manifest.present? ? last_active_manifest_lr&.purpose.presence || ManifestLr::PURPOSE_FLAG_DELIVERY : nil 
  end
  def last_active_manifest_lr_status
    last_active_manifest_lr&.status 
  end

  def record_pod_and_update(attrs={})
    intransit_update_reqd = self.dispatched? && !is_self_pickup_or_delivery?
    is_dispatched = self.dispatched?
    is_seal_intact = 'true' == attrs[:is_seal_intact]
    is_seal_mismatch = 'true' == attrs[:is_seal_mismatch]
    actual_seal_number = attrs[:actual_seal_number]
    attrs = attrs.except(:is_seal_mismatch, :is_seal_intact, :actual_seal_number)
    create_vehicle_arrived_event = create_vehicle_arrived_event?(attrs["vehicle_arrived_at_destination_at"])
    merge_attributes_delivery(attrs)


    raise ShipxException.new("Reached Destination Time Cannot be greater than Delivered Time", self) if vehicle_arrived_at_destination_at.present? && vehicle_arrived_at_destination_at > delivered_at

    raise ShipxException.new("Consignment already delivered/canceld", self) if delivered? || canceled?

    self.state = TransportOrder::DELIVERED
    #self.current_location_facility_id = consignee_address_id
    self.current_location_facility_id = nil

    raise ShipxException.new("#{errors.full_messages.join(",")}", self) unless validate_for_delivery(is_dispatched)
    
    Lr.transaction do
      self.delivered_at_location = self.delivered_at_location.to_s[0,100]
      save!
      if self.can_record_pod? && !self.pod.present?
        if SidekiqWorker.is_worker_active?(LrCreatePodRecordWorker)
          Rails.logger.info("Lr---record_pod_and_update---LrCreatePodRecordWorker---")
          LrCreatePodRecordWorker.perform_async(self.id, is_pod_copy_received, current_user_id, self.delivered_at)
        else
          Rails.logger.info("Lr---record_pod_and_update---DelayedJob---")
          self.send_later(:create_pod_record, is_pod_copy_received, current_user_id, self.delivered_at)
        end
      end

      emr = EventMasterRecord.find_by_entity_type_and_name("Lr", Event::POD_COPY_RECEIVED)
      update_pod_status(emr) if self.internal?

      if SidekiqWorker.is_worker_active?(LrComputeAndUpdateDeliveryDistanceDeviationWorker)
        Rails.logger.info("Lr---record_pod_and_update---LrComputeAndUpdateDeliveryDistanceDeviationWorker---")
        LrComputeAndUpdateDeliveryDistanceDeviationWorker.perform_async(self.id)
      else
        Rails.logger.info("Lr---record_pod_and_update---DelayedJob---")
        self.send_later(:compute_and_update_delivery_distance_deviation)
      end
      e_description = "Delivered to #{delivered_to_contact_name}"
      
      if seal_number_required?
        raise ShipxException.new("Seal Intact or Seal Mismatch should be present", self) if !is_seal_intact && !is_seal_mismatch
        raise ShipxException.new("Actual Seal Number should be present", self) if is_seal_mismatch && actual_seal_number.blank?
        if is_seal_intact && !is_seal_mismatch
          e_description += ", #{event_seal_num}"
        else
          if !is_seal_intact
            e_description += ", #{event_seal_num} is broken"
          end
          if is_seal_mismatch
            e_description += ", Seal# mismatch. Actual Seal# #{actual_seal_number}. Expected #{event_seal_num}"
          end
        end
      end

      self.events.create!(:creator_id => current_user_id,
                          :event_type => Event::DELIVERED,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::DELIVERED).try(:id),
                          :occurred_at => self.delivered_at,
                          :reported_by => delivery_reported_by,
                          :event_location => delivered_at_location, :description => e_description,
                          :temperature => temperature,
                          :lat => delivery_lat, :lng => delivery_lng
                          )
      self.events.create!(:creator_id => current_user_id,
                          :event_type => Event::REACHED_DESTINATION,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::REACHED_DESTINATION).try(:id),
                          :occurred_at => self.vehicle_arrived_at_destination_at,
                          :reported_by => delivery_reported_by,
                          :event_location => delivered_at_location, :description => "Vehicle Reached at #{TranstechHelper.notify_date(vehicle_arrived_at_destination_at)}",
                          :lat => delivery_lat, :lng => delivery_lng
                          ) if create_vehicle_arrived_event.present?

      if is_pod_copy_received.to_s == 'true' || attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE).present?
        if User.find_by_id(current_user_id).try(:company).try(:tt?)
          user_facility = serving_facility_at_destination.presence
        else
          user_facility = User.find_by_id(current_user_id).try(:facility)
        end

        _attachments = attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE)
        event_type = _attachments.present? ? Event::EPOD_COPY_RECEIVED : Event::POD_COPY_RECEIVED
        event_description = attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE).present? ? 'EPOD Copy Received' : 'POD Copy Received'
        _epod_event_attrs = {}
        _verified_attach = _attachments.select(&:is_verified?).last
        if _verified_attach.present?
          _epod_event_attrs[:reported_by] = _verified_attach.verified_by
          _epod_event_attrs[:creator_id] = _verified_attach.creator_id
        end
        record_pod_event!(user_facility, current_user_id, self.delivered_at + 10.seconds, event_description,event_type, false, _epod_event_attrs)
      end
      if quote.present? && quote.is_a?(Quote) && quote.consignments_created? && quote.all_lrs_delivered_or_canceled?
        quote.update_attributes!(:status => Request::CLOSED)
        quote_service_provider_response.close! if quote_service_provider_response.present?
      end

      dispatch_inventory_update!(intransit_update_reqd) if !is_dispatched && is_self_pickup_or_delivery? && inventory_update_reqd_at_dispatch
      delivery_inventory_update!(intransit_update_reqd) if inventory_update_reqd_at_delivery
      # deconsolidate! if child_lrs.present?
      active_manifest_lrs.map { |mlr| mlr.unload!(self.delivered_at - 10.seconds, consignee_address_id) }
      _consignee_address_id = self.parent_lr.present? && (self.parent_lr.request_rto? || self.parent_lr.rto?) ? consignor_address_id : consignee_address_id
      if manifests.present? && manifests&.last&.lrs&.select{|lr| lr.delivered?}.count == manifests&.last&.lrs&.count
        manifests.map { |m| m.close_if_all_lrs_are_delivered!(consignee_address_id) }
      else
        manifests.map { |m| m.auto_close_on_unload?(_consignee_address_id) && m.close_if_all_lrs_are_delivered!(consignee_address_id) }
      end

      _toe_attrs = {delivered_through: delivered_through.presence || DEFAULT_DELIVERED_THROUGH}
      _toe_attrs[:delivery_verification_code] = rand(10**5..10**6-1).to_s if shipper.try(:delivery_verification_required?)
      self.create_or_update_transport_order_extension!(_toe_attrs)
      
      
      if SidekiqWorker.is_worker_active?(CreateCostRevenueRequestWorker)
        Rails.logger.info("lr-model---CreateCostRevenueRequestWorker---")
        CreateCostRevenueRequestWorker.perform_async(self.class.name,self.id) if requestable.present?
      else
        Rails.logger.info("lr-model---CreateCostRevenueRequestWorker---")
        send_later :create_cost_revenue_for_requestable if requestable.present?
      end

      _vo_challan = challan.try(:secondary_transport_orders) if challan.is_a?(VehicleOrder)
      _requestable = requestable.is_a?(Lr) && !(requestable.request_rto? || requestable.closed?) ? requestable : nil
      [outsourced_from_lr, secondary_transport_order, last_mile_parent_lr, from_challan, _vo_challan, _requestable].flatten.compact.uniq.select{|l| !l.delivered?}.map(&:reload).each do |_to|
        if _to.respond_to?(:record_pod_and_update) && !_to.delivered?
          flag = _to.record_pod_and_update(extract_delivery_attrs(attrs))
          raise ShipxException.new("#{_to.id}: #{_to.number}: " + _to.errors.full_messages.join(","), self) unless flag
        end
      end
      record_cost_plus_charges_offline
      ExtensionManager.call_extension(:after_lr_delivery, participants, self)
      send_ptl_delivery_request if can_track_ptl_lr?(true) && transport_order_extension.gps_trip_id.present?
      true
    end
  end

  def update_recorded_delivery_with_error_handling(attrs={})
    begin
      update_recorded_delivery(attrs)
    rescue Exception => e
      errors.add(:base, e.message)
      false
    end
  end

  def update_recorded_delivery(attrs={})
    if !inventory_update_reqd_at_delivery
      is_dispatched = self.dispatched?
      merge_attributes_delivery(attrs)
      #self.current_location_facility_id = consignee_address_id
      self.current_location_facility_id = nil

      return false unless validate_for_delivery(is_dispatched)
      toe = self.transport_order_extension

      Lr.transaction do
        e_description = ""
        e_description += "Ref 1 (#{delivery_ref1_was} => #{delivery_ref1}) " if toe.try(:delivery_ref1_changed?)
        e_description += "Ref 2 (#{delivery_ref2_was} => #{delivery_ref2}) " if toe.try(:delivery_ref2_changed?)
        e_description += "Ref 1 Type (#{delivery_ref1_type_was} => #{delivery_ref1_type}) " if toe.try(:delivery_ref1_type_changed?)
        e_description += "Ref 2 Type (#{delivery_ref2_type_was} => #{delivery_ref2_type}) " if toe.try(:delivery_ref2_type_changed?)
        e_description += "Vehicle arrival time  is modified" if vehicle_arrived_at_destination_at_changed?
        #delivered_at_changed? is true even though deliverd_at_was and delivered_at was same
        e_description += "Delivery time is modified" if delivered_at_changed? && (delivered_at_was.blank? || delivered_at.blank? || (delivered_at_was - delivered_at).abs > 30.seconds)
        e_description += attrs[:delivery_notes].to_s
        save!
        self.events.create!(:creator_id => current_user_id,
                            :event_type => Event::GENERAL,
                            :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::GENERAL).try(:id),
                            :occurred_at => Time.now ,
                            :reported_by => delivery_reported_by,
                            :event_location => delivered_at_location,
                            :temperature => temperature,
                            :description => e_description
                            )
        emr = EventMasterRecord.where("entity_type = 'Lr' and name in ('POD_COPY_RECEIVED')")
        if !pod_received? && (is_pod_copy_received.to_s == 'true' || attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE).present?) && validate_pod_status(emr.first.id)
          user_facility = User.find_by_id(current_user_id).try(:facility)
          event_type = attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE).present? ? Event::EPOD_COPY_RECEIVED : Event::POD_COPY_RECEIVED
          event_description = attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE).present? ? 'EPOD Copy Received' : 'POD Copy Received'
          record_pod_event!(user_facility, current_user_id, self.delivered_at + 10.seconds, event_description,event_type )        
        end
        # record delivery for associated transport orders
        if !outsourced_from_lr.blank? || last_mile_parent_lr.present? || secondary_transport_order.present?
        [outsourced_from_lr,secondary_transport_order, last_mile_parent_lr, from_challan].compact.each do |_to|
          if !_to.canceled? && check_for_duplicate_delivery_updation(_to, attrs)
            flag = _to.update_recorded_delivery(extract_delivery_attrs(attrs))
            raise ShipxException.new("#{_to.id}: #{_to.number}: " + _to.errors.full_messages.join(","), self) unless flag
          end
        end
        end
        ExtensionManager.call_extension(:after_lr_delivery, participants, self)
        true
      end
    end
  end

  def delivery_event_occurred_at
    r = extn_attr "delivery_event_occurred_at" do 
      delivery_event = events.detect { |e| e.event_type == Event::DELIVERED }
      v = delivery_event.present? ? delivery_event.occurred_at : nil
      [ v , v.present? ] 
    end
    r.is_a?(String) ? DateTime.parse(r) : r 
  end

  def delivery_event_recorded_at
    r = extn_attr "delivery_event_recorded_at" do
      delivery_event = events.detect { |e| e.event_type == Event::DELIVERED }
      v = delivery_event.present? ? delivery_event.created_at : nil
      [ v , v.present? ]
    end
    r.is_a?(String) ? DateTime.parse(r) : r
  end

  def check_for_duplicate_delivery_updation(_to, attrs)
    (
      (extract_delivery_attrs(attrs).except("current_user_id", "lr_contents_attributes", "delivered_at", "is_pod_copy_received", "delivered_through", "transport_order_extension_attributes") != _to.send(:extract_delivery_attrs).except("current_user_id", "delivered_at", "delivered_through")) ||
      ((attrs["lr_contents_attributes"] != _to.extract_contents_attrs) && (attrs["lr_contents_attributes"] != _to.extract_contents_attrs_min)) ||
      (attrs["delivered_at"].present? && DateTime.parse(attrs["delivered_at"].to_s).strftime("%m-%e-%y %H:%M") != DateTime.parse(_to.delivered_at.to_s).strftime("%m-%e-%y %H:%M")) ||
      (attrs["is_pod_copy_received"] != _to.is_pod_copy_received.present?.to_s)
    )
  end

  # used for offline (file, last mile, auto track) only
  def can_record_delivery_offline?
    (outsourced_from_lr_id.present? && !service_provider.shipx_customer?) || # allow delivery of GATI/BLUEDART without dispatch
      can_be_delivered?
  end

  def record_delivery(attrs={})
    raise ShipxException.new("Lr already Delivered/Canceled", self) if ["delivered", "canceled"].include?(self.state)
    raise ShipxException.new("Invoice number must be entered", self) unless can_record_delivery_offline? && self.try(:invoice_number).present?
    raise ShipxException.new("Lr cannot be delivered", self) unless can_record_delivery_offline?
    Lr.transaction do
      late_delivery_reason_required = attrs[:skip_late_delivery_reason].present? || attrs["skip_late_delivery_reason"].present?
      attrs = extract_delivery_attrs(attrs)
      attrs.except!("skip_late_delivery_reason") unless late_delivery_reason_required
      if attrs["delivered_with_exception"] || attrs["delivery_attempt_failed"]
        event_type = attrs["delivered_with_exception"].present? ? Event::DELIVERED_WITH_EXCEPTION : Event::DELIVERY_ATTEMPT_FAILED
        delivery_attempt_reason_code = attrs["delivery_attempt_reason_code_id"].presence
        self.events.create!(:creator_id => attrs["current_user_id"],
                            :event_type => event_type,
                            :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id),
                            :event_location => attrs["delivered_at_location"].presence || destination,
                            :reported_by => delivery_reported_by,
                            :occurred_at => attrs["delivered_at"].presence || Time.current,
                            :description => attrs["delivery_notes"].presence || event_type,
                            :lat => attrs["delivery_lat"].presence, :lng => attrs["delivery_lng"].presence,
                            :operational_reason_code_id => delivery_attempt_reason_code
                            )
        [self, self.master_lr].compact.uniq.map{|_lr| _lr.create_or_update_transport_order_extension!(delivery_attempt_count: self.events.where(event_type: Event::DELIVERY_ATTEMPT_FAILED).count,delivery_attempt_reason_code_id: delivery_attempt_reason_code) && attempt_wise_recompute}
      else
        # self.create_or_update_transport_order_extension!(delivery_ref1: attrs["delivery_ref1"],
        #                                                  delivery_ref2: attrs["delivery_ref2"],
        #                                                  delivery_ref1_type: attrs["delivery_ref1_type"],
        #                                                  delivery_ref2_type: attrs["delivery_ref2_type"],
        #                                                  delivered_through: delivered_through.presence || DEFAULT_DELIVERED_THROUGH)
        attrs = add_transport_order_extension_as_attrs_if_required(attrs) # hack for supporting import
        attrs = create_cod!(attrs)
        attrs = extract_delivery_seal_attrs(attrs) if seal_number_required? && !attrs.key?("is_seal_intact")
        flag = record_pod_and_update(attrs.with_indifferent_access)
        raise ShipxException.new(errors.full_messages.join("\n"), self) unless flag
      end
    end
  end

  def extract_delivery_seal_attrs(attrs)
    { is_seal_intact: attr_seal_intact,
      is_seal_mismatch: attr_seal_mismatch,
      actual_seal_number: attr_actual_seal_number
    }.merge(attrs).stringify_keys
  end

  def extract_delivery_attrs(attrs={})
    { "delivered_with_exception" => delivered_with_exception,
      "delivered_at" => delivered_at,
      "delivered_to_contact_name" => delivered_to_contact_name,
      "delivery_notes" => delivery_notes,
      "delivery_reported_by" => delivery_reported_by,
      "current_user_id" => current_user_id,
      "pending_charge_updates" => "false",
      "temperature" => temperature,
      "skip_late_delivery_reason" => skip_late_delivery_reason.nil? ? true : skip_late_delivery_reason, # not reqd for secondary or offline updates
      "is_delivery_by_package_scan" => is_delivery_by_package_scan.nil? ? false : is_delivery_by_package_scan,
      "reason_for_delay_code_id" => reason_for_delay_code_id.presence.to_s,
      "delivered_at_location" => delivered_at_location.presence || destination,
      "delivered_through" => delivered_through.presence || DEFAULT_DELIVERED_THROUGH,
      "delivery_ref1" => attr_delivery_ref1 || delivery_ref1,
      "delivery_ref2" => attr_delivery_ref2 || delivery_ref2,
      "delivery_ref1_type" => attr_delivery_ref1_type || delivery_ref1_type,
      "delivery_ref2_type" => attr_delivery_ref2_type || delivery_ref2_type
    }.merge(attrs.stringify_keys)
  end

  def add_transport_order_extension_as_attrs_if_required(attrs)
    if attrs["transport_order_extension_attributes"].blank?
    attrs["transport_order_extension_attributes"] = {"delivery_ref1_type"=>attrs["delivery_ref1_type"].presence || attr_delivery_ref1_type.presence || delivery_ref1_type,
                                                     "delivery_ref2_type"=>attrs["delivery_ref2_type"].presence || attr_delivery_ref2_type.presence || delivery_ref2_type,
                                                     "delivery_ref1"=>attrs["delivery_ref1"].presence || attr_delivery_ref1.presence || delivery_ref1,
                                                     "delivery_ref2"=>attrs["delivery_ref2"].presence || attr_delivery_ref2.presence || delivery_ref2
                                                    }
    end
    if attrs.present? && attrs["transport_order_extension_attributes"].blank? && transport_order_extension.try(:changes).present?
      attrs["transport_order_extension_attributes"] = {"id" => transport_order_extension.id }
      transport_order_extension.changes.map { |k, v| attrs["transport_order_extension_attributes"][k] = v.last }
    end
    attrs
  end

  def create_cod!(attrs)
    if is_cod? && attrs["cod_payment_attributes"].present? || self.cod_payment.present?
      cod_payment = cod.presence || self.cod_payment.presence || primary_lr_value_of(:itself).build_cod_payment
      cod_payment.assign_attributes(attrs["cod_payment_attributes"]) if attrs["cod_payment_attributes"].present?
      cod_payment.transport_order_id = primary_lr_value_of(:id) if self.id != primary_lr_value_of(:id)
      cod_payment.save
      self.reload
    end
    self.cod_payment.mark_for_destruction if !is_cod? && self.cod_payment.present?
    attrs.delete_if{|k,v| k == "cod_payment_attributes" }
  end

  def extract_contents_attrs
    return {} if contents.blank?
    Hash.new.tap do |outer|
      contents.each_with_index do |content, index|
        outer[index.to_s] = Hash.new.tap do |inner|
          inner["units"] = content.units.to_s
          inner["units_delivered"] = content.units_delivered.to_s
          inner["units_damaged"] = content.units_damaged.to_s
          inner["id"] = content.id.to_s
          inner["is_delivered"] = content.is_delivered
          inner["units_short"] = content.units_short.to_f
        end
      end
    end
  end

  def extract_contents_attrs_min
    return {} if contents.blank?
    Hash.new.tap do |outer|
      contents.each_with_index do |content, index|
        outer[index.to_s] = Hash.new.tap do |inner|
          inner["units"] = content.units.to_s
          inner["units_delivered"] = content.units_delivered.to_s
          inner["units_damaged"] = content.units_damaged.to_s
          inner["id"] = content.id.to_s
        end
      end
    end
  end

  def notes
    n = read_attribute(:notes)
    n.try(:gsub, /\n/, "<br />").try(:gsub, /\r/, '')
  end

  def pickup_notes
    n = read_attribute(:pickup_notes)
    n.try(:gsub, "\n", "<br />").try(:gsub, /\r/, '')
  end

  def delivery_notes
    n = read_attribute(:delivery_notes)
    n.try(:gsub,"\n", "<br />").try(:gsub, /\r/, '')
  end

  def origin
    extn_attr "origin" do 
      v = consignor_address.try(:full_name)
      [ v , v.present? ]
    end
  end

  def destination
    extn_attr "destination" do 
      v = consignee_address.try(:full_name)
      [v , v.present?]
    end
  end

  # for SMS
  def origin_full_name
    extn_attr "origin_full_name" do 
      v = consignor_address.try(:company_and_city_name) || consignor_city
      [ v , v.present? ]
    end
  end

  # for SMS
  def destination_full_name
    extn_attr "destination_full_name" do 
      v = consignee_address.try(:company_and_city_name) || consignee_city
      [ v , v.present? ]
    end
  end

  def last_active_manifest_challan
    ml = last_active_manifest_lr
    ml.present? ? ml.manifest.try(:challan) : nil 
  end

  def last_active_manifest_record
    ml = last_active_manifest_lr
    ml.present? ? ml.manifest : []
  end

  def last_active_manifest_lr
    self.manifest_lrs&.select { |ml| !ml.unloaded?}&.last
  end

  def has_active_manifest?
    last_active_manifest_lr.present?
  end

  def last_active_manifest
    ml = last_active_manifest_lr
    ml.present? ? [ml.manifest_id, ml.manifest.number] : []
  end

  def last_manifest_record
    ml = self.manifest_lrs.last
    ml.try(:manifest)
  end

  def last_manifest
    ml = self.manifest_lrs.last
    ml.present? ? [ml.manifest_id, ml.manifest.number] : []
  end

  def manifest_created?
    self.manifest_lrs.present?
  end

  def hide_procure_for_manifest?
    ml = last_active_manifest_lr
    if ml.present?
      m = ml.manifest
      m.present? && !m.needs_secondary_lr
    else
      false
    end
  end

  def added_to_manifest?(manifest_id)
    self.manifest_lrs.select { |ml| ml.manifest_id == manifest_id}.present?
  end

  def reached_destination_facility?
    r= extn_attr "reached_destination_facility?" do 
      v = self.manifest_lrs.select { |mlr| mlr.unloaded? && mlr.unloaded_at_facility_id == self.serving_facility_at_destination_id }.present?
      [v , v]
    end
    r.is_a?(String) ? r == "true" : r 
  end

  # NOTE not used anymore
  def unloaded_at?(facility_id)
    self.manifest_lrs.select { |mlr| mlr.unloaded? && mlr.unloaded_at_facility_id == facility_id }.present?
  end

  # NOTE not used anymore
  def added_at?(facility_id)
    self.manifest_lrs.select { |mlr| mlr.added_at?(facility_id) }.present?
  end

  def number_of_package_labels
    display_lr_contents&.map(&:no_of_packages)&.map(&:to_i)&.sum.to_i
  end

  def number_of_packages
    @number_of_packages ||= number_of_pieces.to_i
  end

  def number_of_packages_for(product_category_id)
    contents_for(product_category_id).map(&:units).compact.sum
  end

  def contents_for(product_category_id)
    product_category_id.blank? ? contents : contents.select { |lrc| lrc.product_category_id == product_category_id }
  end

  def contents
    @contents ||= (is_secondary && requestable.is_a?(Manifest) && requestable.contents) || display_lr_contents
    #display_lr_contents
    #@contents ||= outsourced_from_lr.try(:contents) || (is_secondary && requestable.respond_to?(:contents) && requestable.contents) || lr_contents
  end

  def number_of_damaged_and_short_packages
    h = {DAMAGED => 0, SHORT => 0, DELIVERED_SAFELY => 0 }
    display_lr_contents.each do |c|
      h[DAMAGED] = h[DAMAGED] + (c.units_damaged || 0)
      h[SHORT]   = h[SHORT]   + (c.units_short || 0)
      h[DELIVERED_SAFELY]  = h[DELIVERED_SAFELY]   + (c.units_delivered || 0)
    end
    h
  end

  def damaged? 
    # is_damaged is not getting updated. So, writing this method. 
    return false unless delivered?
    return @damaged if @damaged.present?
    @damaged = number_of_damaged_and_short_packages[DAMAGED] != 0
  end

  def shortage?
    # is_shortage is not getting updated. So, writing this method.
    return false unless delivered?
    return @shortage if @shortage.present?
    @shortage = number_of_damaged_and_short_packages[SHORT] != 0
  end

  def delivered_without_damage_and_shortage?
    if delivered?
      hash = number_of_damaged_and_short_packages
      hash[:damaged] == 0 && hash[:short] == 0
    else
      false
    end
  end

  def number_of_delivery_feedback_events
    events.find_all_by_description(Event::DELIVERY_FEEDBACK).size
  end
  def delivery_feedback
    extn_attr "delivery_feedback" do 
      delivery_feedback_event     = events.detect{ |e|  e.event_type  == Event::DELIVERY_FEEDBACK }
      v = delivery_feedback_event.present? ? delivery_feedback_event.description : ""
      [ v , delivery_feedback_event.present? ]
    end
  end

  def line_item_unit_type
    types  = contents.map { |c| c.unit_type }.uniq
    type   = types.size == 1 ? types.first : ITEMS
  end

  def current_location_facility_list
    @current_location_facility_list ||= [["", ""]] + [consignor_address, serving_facility_at_origin].map { |f| [f.try(:name), f.try(:id)] }
  end

  # ugly reports method
  def self.prepare_shipments_by_customers_report(user, criteria)
    return if criteria.blank?
    logger.info "########" + criteria.inspect
    company = user.employed_by
    # TODO use start_date & end_date..
    start_date  = (criteria[:start_date].present? ? criteria[:start_date] : 1.day.ago).to_date
    end_date    = ((criteria[:end_date].present? ? criteria[:end_date] : Time.current).to_date + 1).to_date
    branch_id   = criteria[:branch_id] unless criteria[:branch_id].blank?
    branch_present = criteria[:branch_id].blank? ? false : true
    date_type  = criteria[:date_type].present? ? criteria[:date_type] : 'delivery_date'
    shipper_id   = criteria[:shipper_id] unless criteria[:shipper_id].blank?
    shipper_present = criteria[:shipper_id].blank? ? false : true

    conditions = "(service_provider_id = ? AND state = ?"
    values = [company.id, 'delivered']

    if (date_type == 'delivery_date')
      conditions << " AND delivered_at BETWEEN ? AND ?"
      values << start_date
      values << end_date
    else
      conditions << " AND exists (select '1' from events where event_type = ? AND eventable_type = ? AND eventable_id = transport_orders.id AND created_at BETWEEN ? AND ?)"
      values << Event::DELIVERED
      values << TransportOrder.to_s
      values << start_date
      values << end_date
    end

    if branch_present
      conditions << " AND serving_facility_at_origin_id = ?"
      values = values + [branch_id]
    end

    if shipper_present
      conditions << " AND shipper_id = ?"
      values = values + [shipper_id]
    end

    if criteria[:mode] == PARTIAL_SERVICE
      conditions << " AND service_id = ?"
      values = values + [Service.partial_load_service.try(:id)]
    elsif criteria[:mode] == FTL_SERVICE
      conditions << " AND service_id = ?"
      values = values + [Service.ftl_service.try(:id)]
    end

    conditions << " AND archive = ?"
    values = values + [false]

    conditions << ")"

    lrs = Lr.where(conditions, *values).all #TODO: redo in 3.0 way
    shipper_ids = lrs.map { |lr| lr.shipper_id}.uniq
    performance_hash = {}
    s = shipper_ids.map { |sid| performance_hash[sid] = ReportDrawer::ShipperShipmentReport.new(sid) }
    lrs.map { |l| performance_hash[l.shipper_id].add l }

    ReportDrawer::ShipmentsByCustomersReport.new(performance_hash)
  end

  def should_do_line_item_unit_check?
    @should_do_line_item_unit_check ||= line_item_unit_type == ITEMS ? false : true
  end

  def distance
    return @d if @d.present?
    facility_pair_distance = facility_pair.try(:distance).to_f
    @d = facility_pair_distance > 0.0 ? facility_pair_distance : super
  end

  def group_by_column(type=CONSIGNOR)
    if type == CONSIGNOR
      "#{consignor_address_line2} #{consignor_address_line3} #{consignor_city} #{consignor_company_name}"
    else
      "#{consignee_address_line2} #{consignee_address_line3} #{consignee_city} #{consignee_company_name}"
    end
  end

  def area(type=CONSIGNOR)
    str = ""
    if type == CONSIGNOR
      if consignor_address_line3.present?
        str = consignor_address_line3
      elsif consignor_address_line2.present?
        str = consignor_address_line2
      end
    else
      if consignee_address_line3.present?
        str = consignee_address_line3
      elsif consignee_address_line2.present?
        str = consignee_address_line2
      end
    end
  end

  def full_area(type=CONSIGNOR)
    str = ""
    if type == CONSIGNOR
      [consignor_address_line1, consignor_address_line2, consignor_address_line3].select { |l| l.present? }.join(', ')
    else
      [consignee_address_line1, consignee_address_line2, consignee_address_line3].select { |l| l.present? }.join(', ')
    end
  end

  def area_and_city(type=CONSIGNOR)
    if type == CONSIGNOR
    "#{area(type)} #{consignor_city}"
    else
    "#{area(type)} #{consignee_city}"
    end
  end

  def build_new_procurement_request
    self.build_procurement_request(:requester_id              => service_provider_id,
                                   :truck_category_id         => truck_category_id,
                                   :truck_size_id             => truck_category.try(:truck_size_id),
                                   :truck_type_id             => truck_category.try(:truck_type_id),
                                   :number_of_trucks_required => 1,
                                   :distance                  => distance,
                                   :weight                    => weight,
                                   :weight_measure            => weight_measure,
                                   :weight_updated_manually   => true,
                                   :is_full_load              => service.is_full_load,
                                   :consignor_company_id      => consignor_company_id,
                                   :consignor_company_name    => consignor_company_name,
                                   :consignee_company_id      => consignee_company_id,
                                   :consignee_company_name    => consignee_company_name,
                                   :ready_for_pickup_at       => transaction_date,
                                   :service_option_id         => provided_service_option.try(:service_option_id),
                                   :creator_shipper_facility_id => serving_facility_at_origin_id
                                  ).tap do |pr|

      pr.origin_facility_id = procurement_origin_facility.try(:id)

      unless pr.origin_facility_id
        pr.pickup_area  = "#{consignor_address_line3} [#{consignor_pin}]"
        pr.origin_input = "#{consignor_city}, #{consignor_state}"
      end

      pr.destination_facility_id = procurement_destination_facility.try(:id)

      unless pr.destination_facility_id
        pr.delivery_area     = "#{consignee_address_line3} [#{consignee_pin}]"
        pr.destination_input = "#{consignee_city}, #{consignee_state}"
      end
      pr.consignor_company_name = consignor_company_name if outsourced? && pr.origin_facility_id.blank?
      pr.consignee_company_name = consignee_company_name if outsourced? && pr.destination_facility_id.blank?
    end
  end

  def procurement_origin_facility
    o_facility = (dispatched? && !outsourced? && current_location_facility.presence) || consignor_address.presence
    o_facility.try(:facility_for, service_provider_id, check_city=true)
  end

  def procurement_destination_facility
    consignee_address.try(:facility_for, service_provider_id, check_city=true)
  end


  def create_lastmile_transport_order!(user_id, from_facility_id, lastmile_service_provider, pickup_time=Time.current, _number = nil, _should_generate_lr_number = true, _dispatched = true)
    return if lastmile_service_provider.blank?

     if secondary_transport_order.present?
        if _dispatched && secondary_transport_order.outsourced_from_lr_id.blank? && Lr::DASHBOARD_STATUS_WO_DISPATCHED_ARRAY.include?(secondary_transport_order.state)
          secondary_transport_order.dispatch!({ occurred_at: pickup_time }, create_event=false)
        end
        return
      end

    raise ShipxException.new("Service not subscribed", self) if provided_service_option_for(lastmile_service_provider).blank?

    Lr.transaction do
      build_new_lastmile_delivery_request(user_id, from_facility_id, lastmile_service_provider.id, pickup_time).save!  if procurement_request.blank?
      self.reload

      procurement_request = self.procurement_response.request
      if procurement_request.is_a?(Quote)
        procurement_request.initialize_permissions
        procurement_request.save
      end

      if procurement_response.try(:service_provider_id) == lastmile_service_provider.id
        lastmile_to = service_provider.build_document_from_procurement_response(procurement_response)
        lastmile_to.ready_for_pickup_at = pickup_time
        lastmile_to.should_generate_lr_number = _should_generate_lr_number
        lastmile_to.number = _number unless _should_generate_lr_number
        lastmile_to.create_and_propagate!
        lastmile_to.dispatch!({ occurred_at: pickup_time }, create_event=false) if _dispatched
        true
      end
    end
  end

   def generate_last_mile_lrs_with_error_handling!(user_id, facility_id, secondary_service_provider, dispatch_time, lm_lr_number, _should_generate_lr_number, _dispatched)
    begin
      create_lastmile_transport_order!(user_id, facility_id, secondary_service_provider, dispatch_time, lm_lr_number, _should_generate_lr_number, _dispatched)
    rescue Exception => e
      errors.clear
      errors.add(:base, e.message)
      false
    end
  end

  def build_request_for_eligibility_test(lane)
     Request.new(:requester_id              => service_provider_id,
                 :origin_facility_id        => consignor_address_id,
                 :destination_facility_id   => consignee_address_id,
                 :truck_category_id         => truck_category_id,
                 :truck_size_id             => truck_category.try(:truck_size_id),
                 :truck_type_id             => truck_category.try(:truck_type_id),
                 :number_of_trucks_required => 1,
                 :distance                  => distance,
                 :weight                    => weight,
                 :weight_measure            => weight_measure,
                 :is_full_load              => service.is_full_load,
                 :consignor_company_id      => consignor_company_id,
                 :consignee_company_id      => consignee_company_id,
                 :origin_coordinate_id      => lane.destination_coordinate_id,
                 :destination_coordinate_id => destination_coordinate.try(:id)
                )
  end

  def number_of_items_delivered
    if delivered?
      display_lr_contents.inject(0) do |sum, c|
        sum = c.units_delivered.to_f + sum if c.units_delivered.present?
        sum
      end
    end
  end

  def number_of_items_damaged
    if delivered?
      display_lr_contents.inject(0) do |sum, c|
        sum = c.units_damaged.to_f + sum if c.units_damaged.present?
        sum
      end
    end
  end

  def number_of_items_short
    if delivered?
      display_lr_contents.inject(0) do |sum, c|
        sum = c.units_short.to_f + sum if  c.units_short.present?
        sum
      end
    end
  end

  def show_procure?(user=nil)
    (created? || pickup_recorded? || dispatched? || show_procure_delivered?(user)) && !hide_procure_for_manifest?
  end

  def show_procure_delivered?(user)
    user && user.has_privilege?(:procure_against_delivered_consignments) &&
                      delivered? && (invoice || requires_invoice?) && edit_charge?
  end

  def can_edit_pickup_or_delivery_branch?(user)
    service_lane.present? && !delivered? && !closed? && user.has_privilege?(:edit_pickup_delivery_branch) &&(!dispatched? || user.has_privilege?(:edit_consignment_after_dispatch))
  end

  def still_to_be_procured?
    from_challan_id.blank? && (procurement_request.blank? || !procurement_request.is_booked?)
  end

  def secondary_transport_order
    secondary_transport_orders[0] # to avoid query being executed every time
  end

  def procurement_response
    booked_procurement_response
  end

  def dispatch_event_occurred_at
    #dispatch_event = events.find(:first, :conditions => ["event_type = ?", Event::DISPATCHED])
    r = extn_attr "dispatch_event_occurred_at" do 
      dispatch_event = events.detect { |e| e.event_type == Event::DISPATCHED }
      v = dispatch_event.present? ? dispatch_event.occurred_at : nil
      [ v , v.present? ] 
    end
    r.is_a?(String) ? DateTime.parse(r) : r 
  end

  def manifest_dispatch_time
    r = extn_attr "manifest_dispatch_time" do 
      v = manifests.detect { |m| m.dispatch_events.present? }.try(:dispatch_time)
      [v , v.present?]
    end
    r.is_a?(String) ? DateTime.parse(r) : r 
  end

  def dispatch_time
    dispatch_event_occurred_at || manifest_dispatch_time
  end

  def current_location_arc
    if current_location_facility.present?
      current_location_facility.set_coordinate if current_location_facility.coordinate.blank?
      d = consignee_address.present? ? consignee_address : serving_facility_at_destination
      d.set_coordinate if d.coordinate.blank?
      ShipX::GeoArc.new(current_location_facility.coordinate.try(:geo_vector), d.coordinate.try(:geo_vector))
    end
  end

  def origin_coordinate
    return @origin_coordinate if @origin_coordinate.present?
    if consignor_address.present?
      consignor_address.set_coordinate if consignor_address.coordinate.blank?
      @origin_coordinate = consignor_address.coordinate
    elsif consignor_city.present?
      consignor_city_record = City.find_by_name_and_state(consignor_city, consignor_state)
      if consignor_city_record.present?
        consignor_city_record.set_coordinate if consignor_city_record.coordinate.blank?
        @origin_coordinate = consignor_city_record.coordinate
      end
    end
    @origin_coordinate
  end

  def destination_coordinate
    return @destination_coordinate if @destination_coordinate.present?
    if consignee_address.present?
      consignee_address.set_coordinate if consignee_address.coordinate.blank?
      @destination_coordinate = consignee_address.coordinate
    elsif consignee_city.present?
      consignee_city_record = City.find_by_name_and_state(consignee_city, consignee_state)
      if consignee_city_record.present?
        consignee_city_record.set_coordinate if consignee_city_record.coordinate.blank?
        @destination_coordinate = consignee_city_record.coordinate
      end
    end
    @destination_coordinate
  end

# iQuote related methods -- start
  def recompute_rate
    return true if is_prepaid_lr? && @recompute_rate_required
    if self.is_rate_copied_from_response != true
      changed_attrs = changes.keys.map(&:to_sym)
      if new_record? || (changed_attrs & RATE_ATTRIBUTES).present?
        compute_rate_offline
      end
    end
  end
#iQuote related methods -- end

  def distance_with_no_precision
    d = distance
    d.present? ? d.round : 0
  end

  def product_category_ids
    return @product_category_ids if @product_category_ids
    @product_category_ids = Product.where(id: uniq_product_ids.compact).select(:product_category_id).map(&:product_category_id)
    @product_category_ids << nil if uniq_product_ids.include?(nil)
    @product_category_ids = @product_category_ids.uniq
  end

  def uniq_product_ids
    @product_ids ||= contents.map(&:product_id).uniq
  end

  def build_creation_event
    self.events.build(:creator_id => self.creator_id.presence || self.creator.try(:id),
                      :updater_id => self.creator_id.presence || self.creator.try(:id),
                      :description => creation_event_message,
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::CREATED).try(:id),
                      :occurred_at => create_event_occured_at,
                      :temperature => self.temperature)
  end

  def creation_event_message
    "LR #{number} created #{created_through_message.presence}"
  end

  # {"current_eta"=>"October 15, 2010 05:00 PM", "events"=>{"location_type"=>"event_facility", "occurred_at"=>"April 07, 2011 01:50 PM", "reported_by"=>"", "event_location"=>"Chennai, Tamil Nadu", "event_location_facility_id"=>"2", "description"=>"", "event_master_record_id"=>"40"}}
  # lr can't accepts nested attributes for events because we rely on events callbacks which it doesn't run.
  # Don't change "notes" string format it will affect the alert/notification
  def update_eta_attributes(lr_params)
    if lr_params.present? && lr_params[:current_eta].present? &&
          ready_for_pickup_at.present? && ready_for_pickup_at >= lr_params[:current_eta].to_datetime
      errors.add(:base, "ETA should be greater than ready for pickup time")
      return false
    end
    event_attributes = lr_params.delete("events")
    notes = event_attributes["description"]
    new_current_eta = lr_params["current_eta"]
    notes = "#{notes} [ETA modified from #{Request.formatted_date2(current_eta_was, true)} to #{new_current_eta}]"
    event_attributes["description"] = notes
    Lr.shipx_transaction { update_attributes!(lr_params) && self.events.create!(event_attributes)}
  end


  def update_barcoded_items(items_attributes)
    # item_attributes format: {"1300873388864"=>{"barcode"=>"1234"}, "1300873397400"=>{"barcode"=>"12345-12344"}, "0"=>{"barcode"=>""}}
    items_attributes = items_attributes || []
    items_attributes.reject! { |key, attributes| attributes['id'].present? || attributes['barcode'].blank? }
    items_attributes.each do |key, attributes|
      barcodes = barcodes_from_str(attributes['barcode'])
      barcodes.each do |barcode|
        next if barcode.blank?
        self.barcoded_items.build(:barcode => barcode)
      end
    end
    save
  end

  def barcodes_from_str(barcode_str)
    barcode_array = barcode_str.split('-')
    if barcode_array.size == 1
      barcode_array
    elsif barcode_array.size == 2
      first = barcode_array.first.to_i
      last  = barcode_array.last.to_i
      first, last = last, first if first > last
      (first..last).to_a
    else
      []
    end
  end

  def self.eta_modified_event_master_record_id
    e = EventMasterRecord.where(:name => Event::ETA_MODIFIED).where(:entity_type => Lr.to_s).first
    if e.blank?
      raise Exception.new("ETA Modified event not present")
    else
      e.id
    end
  end

  def number_of_items
    @number_of_items ||= number_of_pieces
  end

  # for xapian
  def consignor_address_name
    extn_attr "consignor_address_name" do 
      v = consignor_address.try(:name)
      [v , v.present? ]
    end
  end

  # for xapian
  def consignee_address_name
    extn_attr "consignee_address_name" do 
      v = consignee_address.try(:name)
      [v , v.present?]
    end
  end

  # for xapian
  def hold_status
    consignment_holds.map { |h| "hold, #{h.hold_type}" }.join(', ')
  end

## Commenting out consolidate/deconsolidate related code ##
  # def add_lrs(new_lrs)
  #   lrs = new_lrs||[]
  #   lrs += self.child_lrs if self.child_lrs.present?

  #   raise ShipxException.new("At least two consignments required for creating a consolidated consignment", self) if lrs.size < 2

  #   already_consolidated_lrs = new_lrs.map{|lr| lr.id if lr.parent_lr_id.present?}.compact
  #   raise ShipxException.new("Consignment(s) #{already_consolidated_lrs.join(',')} already consolidated", self) if already_consolidated_lrs.present?

  #   Lr.transaction do
  #     self.weight, self.weight_measure = Lr.consolidated_weight_and_measure(lrs)
  #     self.save!
  #     new_lrs.each do |new_lr|
  #       new_lr.parent_lr_id = self.id
  #       new_lr.save!
  #       new_lr.events.create!(:creator_id => self.creator_id,
  #                             :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(new_lr.class.name, Event::CONSOLIDATED).try(:id),
  #                             :occurred_at => Time.current,
  #                             :event_location_facility_id => new_lr.current_location_facility_id,
  #                             :location_type => 'event_facility',
  #                             :description => "Consolidated Consignment# #{self.number||self.id}")
  #     end
  #   end
  # end

## Commenting out consolidate/deconsolidate related code ##
  # def self.build_parent_lr(lane, service_provider)
  #   lr = self.new
  #   lr.request_id             = nil
  #   lr.shipper_id             = service_provider.id
  #   lr.payment_mode           = nil
  #   lr.weight                 = nil #calculate by summing up child_lrs when adding lrs
  #   lr.weight_measure         = nil #calculate by summing up child lrs when adding lrs
  #   lr.is_full_load           = false #enter on screen?
  #   lr.service_provider_id    = service_provider.id
  #   lr.distance               = nil #should calculate from lane?
  #   lr.is_pickup_from_door    = false
  #   lr.is_drop_to_door        = false
  #   lr.ready_for_pickup_at    = Time.current #enter on screen?

  #   lr.provided_service_option_id = nil # take from lane?
  #   if lr.provided_service_option_id.blank?
  #     lr.service_id               = lr.is_full_load? ? Service.ftl_service.try(:id) : Service.partial_load_service.try(:id)
  #   else
  #     lr.service_id               = ProvidedServiceOption.find(lr.provided_service_option_id).service_option.service_id
  #   end
  #   lr.truck_category_id          = nil

  #   lr.serving_facility_at_origin_id      = lane.origin.id
  #   lr.serving_facility_at_destination_id = lane.destination.id
  #   lr.creator_shipper_facility_id        = lane.origin.id
  #   lr.response_id                        = nil
  #   lr.mediator_id                        = nil #do we need to stamp service provider id here too?

  #   lr.consignor_company_name = service_provider.name
  #   lr.consignor_company_id   = service_provider.id
  #   lr.consignee_company_name = service_provider.name
  #   lr.consignee_company_id   = service_provider.id

  #   lr.consignor_name  = lane.origin.primary_user.try(:name)
  #   lr.consignor_phone = lane.origin.primary_user.try(:mobile_number)
  #   lr.consignor_email = lane.origin.primary_user.try(:email)

  #   lr.consignee_name  = lane.destination.primary_user.try(:name)
  #   lr.consignee_phone = lane.destination.primary_user.try(:mobile_number)
  #   lr.consignee_email = lane.destination.primary_user.try(:email)


  #   lr.consignor_address_id    = lane.origin.id
  #   lr.consignor_address_line1 = lane.origin.address_line1
  #   lr.consignor_address_line2 = lane.origin.address_line2
  #   lr.consignor_address_line3 = lane.origin.address_line3
  #   lr.consignor_city          = lane.origin.city
  #   lr.consignor_state         = lane.origin.state
  #   lr.consignor_pin           = lane.origin.pin

  #   lr.consignee_address_id    = lane.destination.id
  #   lr.consignee_address_line1 = lane.destination.address_line1
  #   lr.consignee_address_line2 = lane.destination.address_line2
  #   lr.consignee_address_line3 = lane.destination.address_line3
  #   lr.consignee_city          = lane.destination.city
  #   lr.consignee_state         = lane.destination.state
  #   lr.consignee_pin           = lane.destination.pin

  #   lr.number = nil #enter on screen
  #   lr
  # end

## Commenting out consolidate/deconsolidate related code ##
  # def deconsolidate!
  #   Lr.transaction do
  #     self.child_lrs.each do |lr|
  #       lr.parent_lr_id = nil
  #       lr.current_location_facility_id = self.current_location_facility_id unless self.created?
  #       lr.save!
  #       lr.events.create!(:creator_id => self.updater_id,
  #                         :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::DECONSOLIDATED).try(:id),
  #                         :occurred_at => self.delivered_at||Time.current,
  #                         :event_location => delivered_at_location,
  #                         :description => "De-consolidated from Consignment# #{self.number||self.id}")
  #     end
  #   end
  # end

  def auto_delivery_on_manifest_unload?(unloaded_at_facility_id)
    consignee_address_id == unloaded_at_facility_id && !inventory_update_reqd_at_target && !deps_incidents.present?
  end

  def consignment_type
    attr_consignment_type.presence || transport_order_extension.try(:consignment_type)
  end

  def risk_at
    transport_order_extension.try(:risk_at)
  end

  def update_consignment_type
    return if consignment_type.present?
    consignment_type = parent_lr.try(:consignment_type).presence || outsourced_from_lr.try(:consignment_type).presence || outsourced_lr.try(:consignment_type)
    create_or_update_transport_order_extension!({consignment_type: consignment_type}) if consignment_type.present?
  end

  def prevent_auto_delivery?
    consignment_type = transport_order_extension.try(:consignment_type)
    return false if consignment_type.nil?
    cc = CategoryCode.find_by_category_and_name("ConsignmentType", consignment_type) 
    cc.present? && cc.prevent_auto_delivery?
  end

  def inventory_update_reqd_at_dispatch
    inventory_update_reqd_at_source || inventory_update_reqd_at_target # to address intransit
  end

  def inventory_update_reqd_at_delivery
    inventory_update_reqd_at_target # a stub now. may change later
  end

  def dispatch_inventory_update!(intransit_update_reqd=true)
    Lr.transaction do
      source_inventory_update! if inventory_update_reqd_at_source
      #target_intransit_inventory_add if intransit_update_reqd && inventory_update_reqd_at_target
    end
  end

  def delivery_inventory_update!(intransit_update_reqd=true)
    Lr.transaction do
      #target_intransit_inventory_remove if intransit_update_reqd && inventory_update_reqd_at_target
      target_inventory_update! if inventory_update_reqd_at_target
    end
  end

  def generate_lr_number?
    self.should_generate_lr_number.present? && self.should_generate_lr_number.to_s == 'true'
  end

  def is_draft?
    self.draft_lr.present? && self.draft_lr.to_s == 'true' || unconfirmed? #Senthil add unconfirmed because draft_lr value acc_attributes once created it always false
  end

  def draft?
    number == DRAFT
  end

  def requires_consignee_address_entry
    if self.id.present?
      self.consignee_company_name.blank? || self.consignee_name.blank? || (self.consignee_email.blank? && self.consignee_phone.blank?)
    elsif self.request.present?
      quote = self.request
      consignee_user = quote.consignee_user
      quote.consignee_company_name.blank? || consignee_user.blank? || quote.display_consignee_name.blank? ||
                                             quote.display_consignee_email.blank? && quote.display_consignee_phone.blank?
    else
      true
    end
  end

  def requires_consignor_address_entry
    if self.id.present?
      self.consignor_company_name.blank? || self.consignor_name.blank? || (self.consignor_email.blank? && self.consignor_phone.blank?)
    elsif self.request.present?
      quote = self.request
      consignor_user = quote.consignor_user
      quote.consignor_company_name.blank? || consignor_user.blank? || quote.display_consignor_name.blank? ||
                                             quote.display_consignor_email.blank? && quote.display_consignor_phone.blank?
    else
      true
    end
  end

  def validate_consignee_consignor_city
    if consignee_city.present? && consignee_state.present?
      city = City.find_by_name_and_state(consignee_city, consignee_state)
      errors.add(:base, "Invalid consignee city") if city.blank?
    end

    if consignor_city.present? && consignor_state.present?
      city = City.find_by_name_and_state(consignor_city, consignor_state)
      errors.add(:base, "Invalid consignor city") if city.blank?
    end
  end

  def validate_consignee_state_change
    new_value = changes['consignee_state'].try(:last)

    if self.id.present?
      old_value = changes['consignee_state'].try(:first)
    elsif self.quote.present?
      old_value = self.quote.destination_state
    end

    errors.add(:base, "Consignee address should be in #{old_value}") if old_value.present? && old_value != new_value
  end

  def email_template(current_company=nil)
    'lr_email'
  end

  def print_template(current_company=nil)
    if self.try(:shipper_id) == self.try(:service_provider_id)
      'internal_lr_print'
    else
      'lr_print'
    end
  end

  def ugc_notice_print_template(current_company=nil)
    'lr_ugc_notice_print'
  end

  def mobile_print_template(current_company=nil)
    if self.try(:shipper_id) == self.try(:service_provider_id)
      'mobile_internal_lr_print'
    else
      'mobile_lr_print'
    end
  end

  def print_picklist_template(current_company=nil)
    'lr_picklist_print'
  end

  def print_labels_template(current_company=nil)
    'labels_print'
  end

  def print_masterpack_labels_template(current_company=nil)
    'master_package_labels_print'
  end

  def print_invoice_number
    return outsourced_from_lr.print_invoice_number if outsourced_from_lr_id.present?
    invoice_number.to_s.ends_with?('....') ? consignment_invoice.map(&:invoice_number).join(", ") : invoice_number
  end

  def shipper_type
    shipper_id == consignor_company_id ? "Consignor" : shipper_id == consignee_company_id ? "Consignee" : "Shipper"
  end

  PRINT_INHERITANCE_ATTRIBUTES = [:consignee_display_name, :consignee_name, :consignee_address_line1, :consignee_address_line2, :consignee_address_line3,
                                  :consignee_city, :consignee_state, :consignee_pin, :consignee_email, :consignee_phone, :consignee_company_name,
                                  :consignor_display_name, :consignor_name, :consignor_address_line1, :consignor_address_line2, :consignor_address_line3,
                                  :consignor_city, :consignor_state, :consignor_pin, :consignor_email, :consignor_phone, :consignor_company_name,
                                  :consignor_address_text, :consignee_address_text]

  PRINT_INHERITANCE_ATTRIBUTES.each do |attr|
    define_method("print_#{attr.to_s}") {
      outsourced_from_lr_id.present? ? outsourced_from_lr.send(attr) : self.send(attr)
    }
  end

  def print_xml
    lr_content_methods = [:product_name, :units, :unit_type, :units_delivered, :product_id, :length, :width, :height, :actual_product_name, :product_description, :uom, :inventory_reference]

    _pick_details_proc = Proc.new do |op, rec|
      pick_details = rec.lr_pick_details
      pick_details.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: [:location, :inventory_reference, :units] ) if pick_details.present?
    end

    _to_charges = Proc.new do |op, rec|
      rec.charges.sort.each do |k, v|
        op[:builder].tag!(k.gsub(/[ ,_\/]/, '-'), v)
      end
    end

    _consignment_invoices = Proc.new do |op, rec|
      op[:builder].tag!('invoice-number', rec.invoice_number)
      op[:builder].tag!('delivery-order-number', rec.delivery_order_number)
      op[:builder].tag!('invoice-date', rec.invoice_date)
      op[:builder].tag!('invoice-value', rec.invoice_value)
      rec.additional_ref_with_config.each do |key, values| 
        op[:builder].tag!(key.gsub(/[ ,_\/]/, '-'), values["value"])
      end
    end

    service_orders_proc = Proc.new do |op, rec|
      op[:builder].tag!('sso-no', rec.number)
      op[:builder].tag!('sso-service', rec.service&.name)
    end

    _proc = Proc.new do |op, rec|
      op[:builder].tag!('shipper-type', master_lr.try(:shipper_type))
      op[:builder].tag!('delivered-at', TranstechHelper.notify_date(rec.delivered_at))
      op[:builder].tag!('created-at', TranstechHelper.notify_date_without_time(rec.lr_date))
      op[:builder].tag!('lr-created-time',TranstechHelper.notify_date(rec.created_at))
      op[:builder].tag!('pickup-expected-at',TranstechHelper.notify_date(rec.pickup_expected_at))
      op[:builder].tag!('lr-created-at', TranstechHelper.notify_date_without_time(rec.created_at))
      op[:builder].tag!('confirmed-at', TranstechHelper.notify_date_without_time(rec.events.where(event_type: Event::CONFIRMED).first.try(:created_at)))
      op[:builder].tag!('truck-category', truck_category.try(:name))
      op[:builder].tag!('truck-max-weight', weight_capacity)
      op[:builder].tag!('truck-max-volume', volume_capacity)
      op[:builder].tag!('display-service-name', provided_service_option.try(:name))
      op[:builder].tag!('payment-mode', payment_mode.try(:titleize))
      op[:builder].tag!('original-payment-mode', master_lr.try(:payment_mode).try(:titleize))
      op[:builder].tag!('tin-consignor', consignor_address.try(:tin))
      op[:builder].tag!('tin-consignee', consignee_address.try(:tin))
      op[:builder].tag!('cst-number', service_provider.try(:cst_number))
      op[:builder].tag!('st-number', service_provider.try(:st_number))
      op[:builder].tag!('pan-number',service_provider.try(:pan_number))
      op[:builder].tag!('logo',service_provider.try(:logo))
      op[:builder].tag!('logo-small',service_provider.try(:logo, :small))
      op[:builder].tag!('logo-thumb',service_provider.try(:logo, :thumb))
      op[:builder].tag!('service-provider-address-text',service_provider.try(:address_text))
      op[:builder].tag!('delivery-branch-contact-details', serving_facility_at_destination.try(:contact_details))
      op[:builder].tag!('ftl-secondary-service-provider-name', ftl_challan_service_provider.try(:name))
      op[:builder].tag!('delivery-ba-name', delivery_ba.try(:name))
      op[:builder].tag!('delivery-ba-code', delivery_ba.try(:code))
      op[:builder].tag!('ftl-secondary-service-provider-code', ftl_challan_service_provider.try(:code))
      op[:builder].tag!('delivery-seal-number', delivery_seal_number)
      op[:builder].tag!('outsourced-shipper-id', outsourced_from_lr.try(:shipper_id))
      op[:builder].tag!('outsourced-shipper-name', outsourced_from_lr.try(:shipper_name))
      op[:builder].tag!('special-service-names', special_services.compact.map(&:name).join(', '))
      op[:builder].tag!('gst-consignor', consignor_address.try(:gst_no))
      op[:builder].tag!('gst-consignee', consignee_address.try(:gst_no))
      op[:builder].tag!('eway-bill', rec.try(:eway_bill))
      op[:builder].tag!('total-packages', rec.try(:number_of_pieces))
      op[:builder].tag!('dispatch-date', TranstechHelper.notify_date(rec.try(:dispatch_date)))
      op[:builder].tag!('indent-reference-number', rec.request.try(:invoice_number))
      op[:builder].tag!('invoice-number', print_invoice_number)
      op[:builder].tag!('total-charge-in-words', rec.try(:total_charge_in_words))
      op[:builder].tag!('currency-code', shipx_customer.try(:currency_code))
      op[:builder].tag!('pickup-request-number', rec.request.try(:number))
      op[:builder].tag!('delivery-verification-number', rec.delivery_verification_code)
      op[:builder].tag!('sac-code', provided_service_option.service&.code)
      op[:builder].tag!('weight-per-cft', rec.contract&.weight_per_cft.to_f)
      op[:builder].tag!('pickup-branch-address', serving_facility_at_origin&.short_address)
      op[:builder].tag!('delivery-branch-address', serving_facility_at_destination&.short_address)
      op[:builder].tag!('is-pickup-from-door', is_pickup_from_door)
      op[:builder].tag!('is-drop-to-door', is_drop_to_door)
      op[:builder].tag!('pan-consignor-branch', consignor_address.try(:tin))
      op[:builder].tag!('pan-consignee-branch', consignee_address.try(:tin))
      op[:builder].tag!('pan-pickup-branch', serving_facility_at_origin&.tin)
      op[:builder].tag!('gst-pickup-branch', serving_facility_at_origin&.gst_no)
      op[:builder].tag!('pan-delivery-branch', serving_facility_at_destination&.tin)
      op[:builder].tag!('gst-delivery-branch', serving_facility_at_destination&.gst_no)
      op[:builder].tag!('bill-from-facility-gst', bill_from_facility_gst)
      op[:builder].tag!('bill-from-facility-pan', bill_from_facility_pan)
      op[:builder].tag!('pod-received', pod_received?)
      op[:builder].tag!('master-chargable-weight', master_lr.try(:chargable_weight))
      op[:builder].tag!('physical-pod-required', provided_service_option&.physical_pod_required)
      op[:builder].tag!('consignor-company-code', rec.consignor_company&.code)
      op[:builder].tag!('consignor-gst', bill_to_facility_gst)
      op[:builder].tag!('creator-name', rec.creator&.name)
      op[:builder].tag!('trip-number', lr_print_trip_number(rec))
      service_provider_id = rec&.service_provider_id
      op[:builder].tag!('service-provider-id', service_provider_id.eql?(461511) ? '' : service_provider_id)
      op[:builder].tag!('trip-challan-number', lr_print_trip_challan_number(rec))
      op[:builder].tag!('trip-truck-category',lr_print_trip_vehicle_truck_category(rec))
      op[:builder].tag!('trip-vehicle-number',lr_print_trip_vehicle_number(rec))
      unless (rec.try(:state) == "created")
        op[:builder].tag!('lr-dispatch-date', TranstechHelper.notify_date_without_time(rec.dispatch_date))
      end
      supplementary_service_orders.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[service_orders_proc])
      rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_to_charges], root: 'charges')
      master_lr.consignment_invoice.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_consignment_invoices], root: 'consignment_invoices')
      display_lr_contents.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: lr_content_methods, procs:[_pick_details_proc])
      rec.additional_ref_with_config.each do |key, values| 
        op[:builder].tag!(key.gsub(/[ ,_\/]/, '-'), values["value"])
      end
      PRINT_INHERITANCE_ATTRIBUTES.each do |attr|
        op[:builder].tag!(attr.to_s.dasherize, send("print_#{attr.to_s}"))
      end
    end
    methods = [ :number, :summary, :barcode_url, :weight, :weight_measure, :service_provider_name,
                :delivered_to_contact_name, :delivery_notes, :number_of_items_damaged, :number_of_items_delivered, 
                :shipper_id, :shipper_name, :original_shipper_name, :notes,
                :number_of_pieces, :consignment_value, :ref1, :ref2, :vehicle_number_display, :volume_in_cft, :chargable_weight,
                :consignor_address_code, :consignee_address_code, :serving_facility_name, :serving_facility_code, :pickup_branch_facility_name,
                :pickup_branch_code, :total_charges, :pickable_units, :cod_amount, :display_original_eta, :customer_gst_number, :vendor_gst_number, :when_to_invoice, :is_shipper_risk, :active_manifest_number, :consignment_type, :display_delivery_appointment_slot]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], root: 'lr')
  end

  def ugc_notice_print_xml
    print_xml
  end

  def print_pod_xml
    
    scanned_pods = self.try(:internal_consignment_pods).includes(:pod).map(&:pod)

    pod_methods = [:lr_id, :clean_pod, :status, :customer_id, :received_at_branch_date, :clean_pod, :current_branch_id]
  
    _scanned_pods_proc = Proc.new do |op, rec|
      op[:builder].tag!('pod_current_branch', rec.branch_facility_name(rec.current_branch_id))
      op[:builder].tag!('delivered_at',TranstechHelper.notify_date(rec.lr.delivered_at))
      op[:builder].tag!('received_at_branch_date', TranstechHelper.notify_date(rec.received_at_branch_date))
      op[:builder].tag!('clean_pod', rec.clean_pod? ? "Yes" : "No" )
      op[:builder].tag!('customer', rec.get_customer )
      op[:builder].tag!('pod_branch', rec.branch_facility_name(rec.pod_branch_id))
    end
    _proc = Proc.new do |op, rec|
      op[:builder].tag!('status', rec.state)
      op[:builder].tag!('totalpods', scanned_pods.count)
      scanned_pods.to_xml(builder: op[:builder],skip_instruct: true, only: {}, methods: pod_methods, include: {lr: {only: [:number, :summary, :delivered_at] } }, procs:[_scanned_pods_proc])
    end


    methods = [:number, :status,:summary, :totalpods]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], root: 'lr')
  end

  def total_charge_in_words
    @currency_code ||= shipx_customer.try(:currency_code)
    @currency_subunit ||= shipx_customer.try(:currency_subunit)
    CurrencyHelper.number_to_word(total_charge, @currency_code, @currency_subunit)
  end

  def picklist_xml
    print_xml
  end

  def consignor_company_code
    consignor_company.try(:code)
  end

  def consignor_address_code
    extn_attr "consignor_address_code" do 
      v = consignor_address.try(:code)
      [v , v.present?]
    end
  end

  def consignee_address_code
    extn_attr "consignee_address_code" do 
      v = consignee_address.try(:code)
      [ v , v.present? ]
    end
  end

  def serving_facility_code
    extn_attr "serving_facility_code" do 
      v = serving_facility_at_destination.try(:code)
      [v , v.present? ]
    end
  end

  def serving_facility_name
    extn_attr "serving_facility_name" do 
      v = serving_facility_at_destination.try(:name)
      [ v, v.present? ]
    end
  end

  def labels_xml(selected_packages=nil)
    _proc = Proc.new do |op, rec|
      if selected_packages.present? 
        package_labels = selected_package_labels_with_barcode(selected_packages)
      else
       package_labels =  package_labels_with_barcode
      end 
      lr_package_labels = package_labels_with_barcode.map(&:first)
      
      package_labels.each do |number, barcode, reference_number|
        label = op[:builder].tag!('label') do |label|
          sequence = lr_package_labels.find_index(number)
          label.tag!("sequence", sequence + 1)
          label.tag!("number", number)
          label.tag!("barcode", barcode)
          label.tag!("reference", reference_number)
          label.tag!("unit-type", display_package_items.detect{|pi| pi.label == number}&.lr_content&.unit_type)
        end
      end
      op[:builder].tag!('lr-total-count', lr_package_labels.count)
      op[:builder].tag!('invoice-number', print_invoice_number)
      op[:builder].tag!("shipper-code", shipper.try(:code))
      op[:builder].tag!('lr-date', TranstechHelper.notify_date_without_time(rec.lr_date))
      op[:builder].tag!('payment-mode', TransportOrder.payment_mode_display(payment_mode))
      rec.additional_ref_with_config.each do |key, values| 
        op[:builder].tag!(key.gsub(/[ ,_\/]/, '-'), values["value"])
      end
    end

    methods = [:number, :ref1, :ref2, :consignor_address_code, :consignor_address_name, :serving_facility_code, :serving_facility_name, :consignor_name,
                :consignee_name, :consignor_city, :consignee_city, :consignee_state, :consignee_address_line1, :consignee_address_line2,:consignee_address_line3,:consignee_pin, :consignor_company_name, :consignee_company_name, :barcode_url, :pickup_branch_facility_name, :pickup_branch_code, :shipper_id]
    to_xml(skip_instruct: true, only: {}, methods: methods, root: 'labels', procs: [_proc])
  end

  def master_package_labels_xml
     _proc = Proc.new do |op, rec|
      master_package_labels_with_barcode.each do |number, barcode, reference_number|
        label = op[:builder].tag!('label') do |label|
          label.tag!("number", number)
          label.tag!("barcode", barcode)
        end
      end
      op[:builder].tag!('invoice-number', print_invoice_number)
      op[:builder].tag!("shipper-code", shipper.try(:code))
    end

    methods = [:number, :ref1, :ref2, :consignor_address_code, :consignor_address_name, :serving_facility_code, :serving_facility_name, :consignor_name,
                :consignee_name, :consignor_city, :consignee_city, :consignor_company_name, :consignee_company_name, :barcode_url, :pickup_branch_facility_name, :pickup_branch_code, :shipper_id]
    to_xml(skip_instruct: true, only: {}, methods: methods, root: 'labels', procs: [_proc])
  end

  def vehicle_number_display
    is_full_load ? pickup_vehicle_number.presence || challan.try(:pickup_vehicle_number).presence || last_delivery_lane_manifest.try(:challan).try(:vehicle_number).to_s : vehicle_number
  end

  def lr_print_trip_vehicle_number(rec)
    if is_quote_lr_or_lr_dispatched(rec)
      v_number = is_full_load ? pickup_vehicle_number.presence || challan.try(:pickup_vehicle_number).presence || last_delivery_lane_manifest.try(:challan).try(:vehicle_number).to_s : vehicle_number
      v_n = active_manifest.present? ? active_manifest.try(:challan).try(:vehicle).try(:registration_number) : (rec.manifests.present? ? rec.manifests.first.try(:challan).try(:vehicle).try(:registration_number) : rec.challan.try(:vehicle).try(:registration_number))
      v_number = v_n if v_n.present?
      v_number
    end
  end

  def is_quote_lr_or_lr_dispatched(rec)
    if (rec.quote.present? && rec.quote.is_booked && rec.quote.is_a?(Quote))
      rec.dispatch_event.present? ? true : false
    else
      rec.dispatch_date.present? ? true : false
    end
  end

  def lr_print_trip_number(rec)
    if is_quote_lr_or_lr_dispatched(rec)
      active_manifest.present? ? active_manifest.try(:number) : rec.manifests.first.try(:number)
    end
  end

  def lr_print_trip_challan_number(rec)
    if is_quote_lr_or_lr_dispatched(rec)
      active_manifest.present? ? active_manifest.try(:challan).try(:number) : (rec.manifests.present? ? rec.manifests.first.try(:challan).try(:number) : rec.challan.try(:number))
    end
  end

  def lr_print_trip_vehicle_truck_category(rec)
    if is_quote_lr_or_lr_dispatched(rec)
      vehicle_truck_cat = active_manifest.present? ? active_manifest.try(:challan).try(:truck_category).try(:name) : (rec.manifests.present? ? rec.manifests.first.try(:challan).truck_category.try(:name) : rec.challan.try(:truck_category).try(:name))
      unless vehicle_truck_cat.present?
        vehicle_truck_cat = Vehicle.where(registration_number: lr_print_trip_vehicle_number(rec)).last.try(:truck_category).try(:name)
      end
      vehicle_truck_cat
    end
  end

  def last_vehicle_number
    pickup_vehicle_number.presence || last_delivery_lane_manifest.try(:challan).try(:vehicle_number).to_s
  end

  def source_inventory_facility
    @source_inventory_facility ||= consignor_address.try(:inventory_facility)
  end

  def target_inventory_facility
    @target_inventory_facility ||= consignee_address.try(:inventory_facility)
  end

  def any_inventory_update_required?
    inventory_update_reqd_at_source || inventory_update_reqd_at_target
  end

  def track_inventory_by_location_at_source?
    r = extn_attr "track_inventory_by_location_at_source?" do
      v = inventory_update_reqd_at_source && source_inventory_facility.track_inventory_by_location?
      [ v , true ] 
    end
    r.is_a?(String) ? r == "true" : r 
  end

  def track_inventory_by_location_at_target?
    r = extn_attr "track_inventory_by_location_at_target?" do 
      v = inventory_update_reqd_at_target && target_inventory_facility.track_inventory_by_location?
      [v , true]
    end 
    r.is_a?(String) ? r == "true" : r 
  end

  def pick_complete?
    !track_inventory_by_location_at_source? || lr_contents.select { |x| !x.pick_complete? }.blank?
  end

  def source_inventory_owner
    consignor_company #leaving as stub since this may change again
  end

  def target_inventory_owner
    consignee_company #leaving as stub since this may change again
  end

  def require_location_level_pick?
    track_inventory_by_location_at_source? && lr_contents.select(&:require_location_level_pick?).present?
  end

  def to_be_picked?
    ### TODO CWT VENKY Should it not be 
    # track_inventory_by_location_at_source? && !pick_complete?  or 
    # track_inventory_by_location_at_source? && !record_pickup?  
    track_inventory_by_location_at_source? && record_pickup?
  end

  def can_print_lr?
    invoice_number.present? && (!is_cod? || (consignment_value.to_f > 0))
  end

  def can_be_added_by_scan?(manifest, user, acn="load")
    return false if canceled? || delivered? || manifest.blank? || manifest.lane.blank? || user.blank?
    return true if manifest.manifest_lrs.where(lr_id: self.id).exists?
    if acn == "unload"
      flag = can_add_to_manifest?(manifest) && !ManifestLr.in_another_manifest?(self.id, manifest.id)
    else
      flag = !manifest.pickup? || record_pickup?
      flag = flag && can_add_to_manifest?(manifest) && !ManifestLr.in_another_manifest?(self.id, manifest.id)
      flag = flag && ((!manifest.delivery? && !manifest.line_haul?) || ((orig_point = manifest.lane.match_origin(self)) && manifest.lane.match_destination(self, orig_point) && manifest.try(:dispatch_pending_facilities, user.try(:facility_ids)).present?))
    end
    flag
  end

  def can_be_dispatched?
    _can_be_dispatched = consignment_type == CONSIGNMENT_TYPE_RETURN && challan.present? && !challan.dispatched? && !challan.delivered?
    _can_be_dispatched || ((created? || pickup_recorded?) && confirmed? && !to_be_picked? && !on_dispatch_hold? &&
      !outsourced_lr_pending? && !has_non_dispatched_manifest? &&
      (is_full_load ? can_ftl_be_dispatched? : can_part_load_be_dispatched?))
  end

  def can_part_load_be_dispatched?
    outsourced? ?
       outsourced_service_provider.present? && !outsourced_service_provider.shipx_customer? :
       secondary_transport_order.present? # part load can be dispatched if procurement is done
  end

  def tracking_mobile_number
    if can_track_ptl_lr?
      requestable.transport_order_extension.driver_mobile_number
    else
      transport_order_extension.driver_mobile_number
    end
  end

  def can_ftl_be_dispatched?
    #pickup_vehicle_number.present? || secondary_transport_order.try(:pickup_vehicle_number).present?
    challan.try(:pickup_vehicle_number).present?
  end

  def can_shipper_assign_vehicle?
    is_full_load? && created? && !service_provider.try(:shipx_customer?) && challan.blank?
  end

  def delivered_by_company_name 
    extn_attr "delivered_by_company_name" do 
      v = secondary_transport_order.present? ? secondary_transport_order.service_provider_name : service_provider_name
      [ v, secondary_transport_order.present? ]
    end
  end

  def can_book_appoint_for_delivery?
    return false unless slots.present?
    !dispatched? || !delivered? || !canceled? || !closed?
  end

  def can_record_pod?
    return true if provided_service_option.physical_pod_required.present? &&
     delivered? && !internal?  && !is_secondary? && !canceled?
    return false
  end

  def update_pick_details(attrs)
    build_pick_details(attrs)
    return false unless validate_pick_details
    Lr.transaction do
      flag = save!
      if flag
        pick_inventory_update!
        current_user = User.find(attrs[:loading_supervisor_id])
        self.events.create!(:creator_id => current_user_id,
                            :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::PICKED).try(:id),
                            :occurred_at => Time.now,
                            :reported_by => current_user.try(:name),
                            :event_location_facility_id => current_user.try(:facility).try(:id),
                            :location_type => 'event_facility',
                            :description => nil
                            )
      end
      flag
    end
  end

  def undo_pick_details
    Lr.shipx_transaction do
      flag = undo_pick_inventory_update!
      if flag
        self.shipping_dock_location = nil
        self.loading_supervisor_id = nil
        self.state = 'created'
        self.is_pickup_recorded = false
        self.create_or_update_transport_order_extension!(pickedup_through: "") #reset the pickedup through value in case of unpick
        flag = save!
      end
      lr_contents.map(&:lr_pick_details).flatten.map(&:destroy) if flag
      flag
    end
  end

  def consignor_address_key_attributes_changed?
    consignor_address_id_changed? || consignor_pin_changed? || consignor_city_changed? || consignor_state_changed?
  end

  def consignee_address_key_attributes_changed?
    consignee_address_id_changed? || consignee_pin_changed? || consignee_city_changed? || consignee_state_changed?
  end

  def update_challan_origin_and_destination_offline
    self.assign_service_lane_offline if consignor_address_key_attributes_changed? || consignee_address_key_attributes_changed?
    if consignor_address_id_changed? ||  consignee_address_id_changed?
      self.current_location_facility_id = nil if self.created?
      set_current_location_facility_id if self.created?
      if challan.present?
        if SidekiqWorker.is_worker_active?(LrUpdateChallanWorker)
          Rails.logger.info("Lr---update_challan_origin_and_destination_offline---LrUpdateChallanWorker---")
          LrUpdateChallanWorker.perform_async(self.id, challan.id)
        else
          Rails.logger.info("Lr---update_challan_origin_and_destination_offline---DelayedJob---")
          self.send_later(:update_challan,challan)
        end
      end
      if (self.manifests.size == 1 && self.manifests.last.delivery?)
        if SidekiqWorker.is_worker_active?(LrUpdateChallanWorker)
          Rails.logger.info("Lr---update_challan_origin_and_destination_offline---LrUpdateChallanWorker---")
          LrUpdateChallanWorker.perform_async(self.id, self.manifests&.last&.challan&.id)
        else
          Rails.logger.info("Lr---update_challan_origin_and_destination_offline---DelayedJob---")
          self.send_later(:update_challan, self.manifests&.last&.challan)
        end
      end
    end
  end

  def update_challan(ch)
    req = ch.try(:requestable)
    return unless req.present?
    if req.is_a?(Lr)
      origin_id,destination_id = get_origin_and_destination
      ch.update_consignor_and_consignee_address(origin_id,destination_id)
      ch.assign_service_lane
    elsif req.is_a?(Manifest)
      req.recompute_consignor_and_consignee_address
    elsif req.is_a?(Request)
      req  = ch.requestable_for_billing
      if req.is_a?(Lr)
        origin_id,destination_id = get_origin_and_destination
        ch.update_consignor_and_consignee_address(origin_id,destination_id)
        ch.assign_service_lane
      elsif req.is_a?(Manifest)
        req.recompute_consignor_and_consignee_address
      end
    end
  end

  def ptl_tracking_impl_klass
    service_provider.try(:ptl_tracking_integration_impl)
  end

  def can_track_ptl_lr?(from_lr=false)
    return challan.present? && challan.respond_to?(:can_track_ptl_lr?) && challan.can_track_ptl_lr? if from_lr
    !full_load? && requestable.present? && requestable.is_a?(Lr) && requestable.provided_service_option.try(:ptl_tracking_required?) && ptl_tracking_impl_klass.present?
  end

  def trigger_ptl_tracking
    return requestable.trigger_ptl_tracking if can_track_ptl_lr?
    return unless challan.can_track_ptl_lr?
    # if !dispatched? && !delivered?
    #   send_ptl_consent_request
    if dispatched? && !delivered?
      if transport_order_extension.gps_trip_id.present? && tracking_mobile_number.present?
        send_ptl_start_request
      elsif transport_order_extension.gps_trip_id.present? && tracking_mobile_number.blank?
        send_ptl_stop_request
      elsif transport_order_extension.gps_trip_id.blank? && tracking_mobile_number.present?
        send_ptl_dispatch_request
      end
    elsif delivered? && transport_order_extension.gps_trip_id.present?
      send_ptl_delivery_request
    end
  end

  def send_ptl_dispatch_request
    if transport_order_extension.gps_trip_id.blank? && tracking_mobile_number.present?
      if SidekiqWorker.is_worker_active?(TransportOrderExtensionSendPtlDispatchRequestWorker)
        Rails.logger.info("LR---send_ptl_dispatch_request---TransportOrderExtensionSendPtlDispatchRequestWorker---")
        TransportOrderExtensionSendPtlDispatchRequestWorker.perform_async(
          transport_order_extension.id,
          challan.id
        )
      else
        Rails.logger.info("LR---send_ptl_dispatch_request---DelayedJob---")
        transport_order_extension.send_later(:send_ptl_dispatch_request, challan)
      end
    end
  end

  def send_ptl_delivery_request
    if delivered? && transport_order_extension.gps_trip_id.present?
      if SidekiqWorker.is_worker_active?(TransportOrderExtensionSendPtlDeliveryRequestWorker)
        Rails.logger.info("LR---send_ptl_delivery_request---TransportOrderExtensionSendPtlDeliveryRequestWorker---")
        TransportOrderExtensionSendPtlDeliveryRequestWorker.perform_async(
          transport_order_extension.id,
          challan.id
        )
      else
        Rails.logger.info("LR---send_ptl_delivery_request---DelayedJob---")
        transport_order_extension.send_later(:send_ptl_delivery_request, challan)
      end
    end
  end

  def send_ptl_start_request
    if SidekiqWorker.is_worker_active?(TransportOrderExtensionSendPtlStartRequestWorker)
      Rails.logger.info("LR---send_ptl_start_request---TransportOrderExtensionSendPtlStartRequestWorker---")
      TransportOrderExtensionSendPtlStartRequestWorker.perform_async(
        transport_order_extension.id,
        challan.id
      )
    else
      Rails.logger.info("LR---send_ptl_start_request---DelayedJob---")
      transport_order_extension.send_later(:send_ptl_start_request, challan)
    end
  end

  def send_ptl_consent_request
    if consent_implemented?
      if SidekiqWorker.is_worker_active?(TransportOrderExtensionSendPtlConsentRequestWorker)
        Rails.logger.info("LR---send_ptl_consent_request---TransportOrderExtensionSendPtlConsentRequestWorker---")
        TransportOrderExtensionSendPtlConsentRequestWorker.perform_async(
          transport_order_extension.id,
          challan.id
        )
      else
        Rails.logger.info("LR---send_ptl_consent_request---DelayedJob---")
        transport_order_extension.send_later(:send_ptl_consent_request, challan)
      end
    end
  end

  def send_ptl_stop_request
    if SidekiqWorker.is_worker_active?(TransportOrderExtensionSendPtlStopRequestWorker)
      Rails.logger.info("LR---send_ptl_stop_request---TransportOrderExtensionSendPtlStopRequestWorker---")
      TransportOrderExtensionSendPtlStopRequestWorker.perform_async(
        transport_order_extension.id,
        challan.id
      )
    else
      Rails.logger.info("LR---send_ptl_stop_request---DelayedJob---")
      transport_order_extension.send_later(:send_ptl_stop_request, challan)
    end
  end

  def consent_implemented?
    challan.try(:ptl_tracking_impl_klass).respond_to?(:consent_implemented?) && challan.try(:ptl_tracking_impl_klass).try(:consent_implemented?)
  end

  def stop_implemented?
    challan.try(:ptl_tracking_impl_klass).respond_to?(:stop_implemented?) && challan.try(:ptl_tracking_impl_klass).try(:stop_implemented?)
  end

  def receipt?(user)
    target_inventory_facility&.track_inventory? && user.employed_by_id == target_inventory_facility&.company_id && inventory_update_reqd_at_target
  end

  def build_new_event(user)
    location_id = find_event_location_facility_id_by_status(user)
    events.build(:location_type => 'event_facility', :event_location_facility_id => location_id)
  end

  def find_event_location_facility_id_by_status(user)
    if created?
      consignor_address_id || current_location_facility_id
    else
      user.facility_ids.include?(current_location_facility_id) ? current_location_facility_id : user.facility_id
    end
  end

  def unpickable?
    pickup_recorded? && require_location_level_pick?
  end

  def record_cost_plus_charges_offline
    if apply_cost_plus_charges?
      if SidekiqWorker.is_worker_active?(RecordCostPlusChargesWorker)
        Rails.logger.info("Lr---record_cost_plus_charges_offline---RecordCostPlusChargesWorker---")
        RecordCostPlusChargesWorker.perform_async(self.id, self.class.name)
      else
        Rails.logger.info("Lr---record_cost_plus_charges_offline---DelayedJob---")
        self.send_later(:record_cost_plus_charges)
      end
    end
  end

  def apply_cost_plus_charges?
    true if delivered? && is_cost_plus_model && edit_charge?
  end

  def record_cost_plus_charges
    return unless apply_cost_plus_charges?

    cost_plus_charge_lines = charge_line_items.select(&:apply_cost_plus?)
    return if cost_plus_charge_lines.blank? || procurement_challans_with_weighting.blank?

    cost_plus_factor = 1 + (contract.cost_plus_percentage/100.0)
    total_charge_added = 0.0

    Lr.transaction do
      cost_plus_charge_lines.each do |cl|
        procurement_challans_with_weighting.each do |challan, weight|
          additional_charge = challan.charge_for(cl.description).to_f * weight
          additional_charge *= cost_plus_factor if cl.apply_cost_plus_percentage?
          cl.units = 1
          cl.unit_charge += additional_charge
          cl.total_charge += additional_charge
          total_charge_added += additional_charge
        end
        cl.save!
      end

      charge_line_items.select(&:recompute_after_cost_plus?).each do |cl|
        next unless cl.rating_rule.present?
        cl.units = cl.rating_rule.rateable_units(self)
        new_charge, _contents = cl.rating_rule.rate(self).to_f
        total_charge_added += new_charge - cl.total_charge.to_f
        cl.total_charge = new_charge
        cl.save!
      end

      total_charge_added += recompute_tax!(charge_line_items)
      self.total_charge += total_charge_added
      save!
    end
  end

  def procurement_vendor_pickup_facility_id
    extn_attr "procurement_vendor_pickup_facility_id" do 
      v = nil
      v = procurement_response.serving_facility_id if procurement_response && procurement_response.serving_facility_id
      [ v, v.present? ]
    end
  end

  def procurement_vendor_pickup_facility
    procurement_response.serving_facility if procurement_response && procurement_response.serving_facility_id
  end

  def manifest_delivery_branch(manifest)
    procurement_vendor_pickup_facility.presence || serving_facility_at_destination
  end

  def is_booking?
    is_booking.to_s == "true"
  end

  def booking_hash
    Hash.new.tap do |h|
      h[:type] = :booking if is_booking?
    end
  end

  def recompute_weight_if_required
    unless weight_updated_manually?
      if invoice_weight_in_kgs.to_f > 0.0
        new_weight_in_kgs = invoice_weight_in_kgs
        self.weight, self.weight_measure = invoice_weight_in_default_measure if (weight_in_kgs - new_weight_in_kgs.to_f).abs > 0.001
      else
        new_weight_in_kgs = contents_weight_in_kgs
        Rails.logger.info("recompute_weight_if_required:: id: #{id}, self.weight: #{self.weight}, new_weight_in_kgs: #{contents_weight_in_kgs.to_f}, weight_in_kgs: #{weight_in_kgs.to_f}")
        self.weight, self.weight_measure = content_weight_in_default_measure if (weight_in_kgs - new_weight_in_kgs.to_f).abs > 0.001
      end
    end
  end

  def update_weight_on_trip_challan
    unless secondary_transport_order.present?
      Rails.logger.info("update_weight_on_trip_challan:: id: #{id}, weight_changed?: #{weight_changed?}, volume_changed?: #{volume_changed?}, manifests: #{manifests.present?}, weight_was: #{weight_was.to_f}, weight: #{weight.to_f}")
      if (weight_changed? || volume_changed?) && manifests.present?
        m_challan = manifests.first.challan
        m_lane = manifests.first.lane
        if !m_lane.is_outsourced_delivery_lane && !m_lane.trip_level_billing && m_challan.present?
          Rails.logger.info("update_weight_on_trip_challan:: id: #{id}, self.weight: #{self.weight}, new_weight_in_kgs: #{contents_weight_in_kgs.to_f}, weight_in_kgs: #{weight_in_kgs.to_f}")
          m_challan.recompute_weight_based_on_lrs
        end
      end
    end
  end

  def recompute_volume_if_required
    unless transport_order_extension.try(:volume_updated_manually?)
     if self.lr_contents.present?
      lrc_inval = false
      self.lr_contents.each do |lrc|
        if lrc.length.present? || lrc.width.present? || lrc.height.present?
          lrc_inval = true if lrc.length.blank? || lrc.width.blank? || lrc.height.blank?
        end
      end
      if lrc_inval
        errors.add(:base, 'Invalid Dimensions')
        return false
      else
        self.lr_contents.map(&:set_dimension_by_product)
        self.volume, self.volume_measure = get_volume_from_lr_contents
      end
     end
    end
  end

  def recompute_weight_and_volume_on_all_trips
    if dispatched? || delivered?
      self.manifests.each do |_manifest|
        _manifest.planned_stops.each do |_stop|
          _manifest.recompute_weight_and_volume_for_stop(_stop)
        end
      end
    end
    if (weight_changed? || volume_changed?) && manifests.present?
      m_challan = manifests.first.challan
      m_lane = manifests.first.lane
      if !m_lane.is_outsourced_delivery_lane && !m_lane.trip_level_billing && m_challan.present?
        Rails.logger.info("recompute_weight_and_volume_on_all_trips:: id: #{id}, self.weight: #{self.weight}, new_weight_in_kgs: #{contents_weight_in_kgs.to_f}, weight_in_kgs: #{weight_in_kgs.to_f}")
        m_challan.recompute_weight_based_on_lrs
      end
    end
  end

  def update_weight_and_volume_on_secondary_transport_order
    return unless secondary_transport_order.present?
    if dispatched? || delivered?
      self.secondary_transport_order.update_attributes!(weight: self.weight, volume: self.volume, weight_measure: self.weight_measure)
    end
  end

  def can_reassign_procurement?(user)
    flag = show_procure? && procurement_request.try(:is_booked) &&
             (!dispatched? || (dispatched? && user.has_privilege?(:edit_consignment_after_dispatch)))
    flag = flag && (secondary_transport_order.blank? || secondary_transport_order.created?)
    flag = flag && challan.secondary_transport_orders.blank? if challan.present? && challan.is_a?(VehicleOrder)
    return flag
  end

  def procurement_challans
    Array.new.tap do |challans|
      challans.push(*procurement_request.transport_orders) if procurement_request
      challans << find_secondary_transport_order_for(from_challan_id) if from_challan_id.present?
      challans.push(*manifests.map(&:challan).flatten) if manifests.present?
    end.compact.sort_by(&:id)
  end

  def display_challans
		return @display_challans if @display_challans.present?
		@display_challans = procurement_challans
	  manifests.reject(&:challan).map do |m|
			@display_challans << OpenStruct.new(requestable: m, requestable_for_billing: m)
		end
		@display_challans
  end

  def transfer?
    consignor_company_id.presence && consignor_address_id.presence &&
      consignor_company_id == consignee_company_id &&
      consignor_address.try(:company_id) == consignee_address.try(:company_id)
  end

  def assign_service_lane
    Rails.logger.info("inside assign_service_lane #{self.id}")
    Lr.transaction do
      _service_lanes = get_service_lane
       Rails.logger.info("inside _service_lanes #{_service_lanes.present?}")
      if _service_lanes.present?
        self.draft_lr = true if read_attribute(:number).blank?
        self.service_lane = _service_lanes.first
        @service_lane_stop_ids = nil
        modify_pickup_branch_for_service_lane
        modify_delivery_branch_for_service_lane
        _pickup_service_lane   = _service_lanes[1]
        _delivery_service_lane = _service_lanes.last
        create_or_update_transport_order_extension!(pickup_service_lane_id: _pickup_service_lane.try(:id), delivery_service_lane_id: _delivery_service_lane.try(:id))
        self.force_recompute_eta = true
        self.extn_attrs = nil
        self.serving_facility_changed_manually = true unless service_lane_id_was.nil?
        save!
      elsif outsourced_from_lr_id.present?
        compute_and_set_etas # so that seocndary can inherit primary eta
        save!
        false
      else
        notify_service_lane_exception
        false
      end
    end
  end

  def transit_points
    extn_attr "transit_points" do
      v = service_lane && service_lane_stop_ids || [] # Only facility ids
      [v , service_lane_id.present?]
    end
  end

  def service_lane_stop_ids
    return @service_lane_stop_ids unless @service_lane_stop_ids.nil?
    @service_lane_stop_ids = transit_points_extended_required? ? service_lane.extended_transit_points(self) : service_lane.transit_points(false)
    @service_lane_stop_ids = [@service_lane_stop_ids].flatten.compact
  end

  def transit_points_extended_required?
    is_partial_load? && service_lane&.transit_points_extended?
  end

  def remaining_transit_points
    start_index = 0
    if !left_origin? && consignor_address_id.blank?
      start_index = 0
    elsif transit_points.include?(current_location_facility_id)
      start_index = transit_points.rindex(current_location_facility_id) + 1
    elsif transit_points.include?(last_known_transit_point_id)
      start_index = transit_points.rindex(last_known_transit_point_id) + 1
    end
    transit_points[start_index .. -1]
  end

  def alternate_pick_locations
    remaining_transit_points - [consignee_address_id]
  end

  def alternate_drop_locations
    remaining_transit_points - [consignor_address_id, consignee_address_id]
  end

  def show_shipper?
    r = extn_attr "show_shipper?" do 
      v = shipper_id.present? && shipper_id != consignor_company_id && shipper_id != consignee_company_id
      [v , true]
    end
    r.is_a?(String) ? r == "true" : r 
  end

  def procurement_service_provider_name
    extn_attr "procurement_service_provider_name" do 
      v = procurement_request.try(:booked_with_service_provider).try(:name)
      [v , v.present? ]
    end
  end

  def get_or_build_procurement(user, create_responses=true)
    pr = procurement_request
    Rails.logger.info("Value of pr in get_or_build_procurement #{pr.inspect}")
    Lr.transaction do
      if pr.present? && pr.requires_reprocurement?
        Rails.logger.info("Value of pr in if condition on get_or_build_procurement #{pr.inspect}")
        pr.destroy
        pr = nil
      end

      if pr.blank?
        Rails.logger.info("PR blank in if condition on get_or_build_procurement")
        pr = build_new_procurement_request
        pr.can_request_create_responses = create_responses
        pr.current_user = user
        pr.save!
      end
      pr
      Rails.logger.info("PR value in if condition on get_or_build_procurement #{pr.inspect}")
    end
  end

  def display_service_name
    extn_attr "display_service_name" do 
      v = booked_procurement_response.try(:service_provider).try(:name) ||
        provided_service_option.try(:name) 
      [v , v.present?]
    end
  end

  def valid_for_manifest(manifest_id)
    mlr = manifest_lrs.where(manifest_id: manifest_id).first
    mlr.present? && !mlr.unloaded? && mlr.manifest.active?
  end

  def valid_for_trailer_unload(manifest_id)
    mlr = manifest_lrs.where(manifest_id: manifest_id).first
    mlr.present? && !mlr.unloaded? && mlr.manifest.active?
  end

  def valid_for_trailer_load(manifest_id)
    mlr = manifest_lrs.where(manifest_id: manifest_id).first
    mlr.present? && (mlr.added? || mlr.being_loaded?) && mlr.manifest.active?
  end

  def get_booked_procurement_response_for(sp_id)
    pr = procurement_request
    response = pr.responses.detect{ |r| r.service_provider_id == sp_id.to_i } if pr.try(:responses)
    pr.book(response) if response
    return response.presence && pr.booked_response
  end

  def display_purpose_for_manifest(manifest)
    return unless manifest.present?
    manifest_lr_for(manifest.id).present? ? manifest_lr_for(manifest.id)&.purpose : manifest.lane&.manifest_lr_purpose(manifest, self)
  end

  def display_status_for_manifest(manifest)
     return state if manifest.blank?
     if manifest_lr_for(manifest.id).try(:status)== ManifestLr::STATUS_UNLOADED_DELIVERY_ATTEMPTED 
        status = "Delivery Attempted" 
     elsif manifest_lr_for(manifest.id).try(:status)== ManifestLr::STATUS_UNLOADED_WITH_ERROR 
        status = "Unloaded with Error" 
     else
        status = manifest_lr_for(manifest.id).try(:status)
     end
     status || state
  end

  def manifest_lr_for(manifest_id)
    return nil unless manifest_id.present?
    manifest_lrs.select { |mlr| mlr.manifest_id == manifest_id }.last
  end

  def sub_manifest_number(manifest_id)
    manifest_lrs.where(manifest_id: manifest_id).includes(:sub_manifest).first.try(:sub_manifest_number)
  end

  def unloaded?(manifest_id)
    manifest_lrs.where(manifest_id: manifest_id).map(&:unloaded?).include?(true)
  end

  def loaded?(manifest_id)
    manifest_lrs.where(manifest_id: manifest_id).map(&:loaded?).include?(true)
  end

  def on_hold?
    consignment_holds.map { |hold| hold.hold_type }.join(', ')
  end

  def hold_for_type(hold_type)
    consignment_holds.find_by_hold_type(hold_type) || consignment_holds.detect { |h| h.hold_type.eql?(hold_type) }
  end

  def service_lane_name
    extn_attr "service_lane_name" do 
      v = service_lane.try(:name)
      [v , v.present?]
    end
  end

  def late_delivery?
    return original_eta.present? && original_eta < (delivered_at.present? ? delivered_at : Time.current)
  end

  def generate_barcode
    TranstechHelper.generate_barcode(barcode_base_name, number)
  end

  def barcode_url
    TranstechHelper.barcode_url(barcode_base_name)
  end

  def generate_barcode_for_labels
    generate_package_items if display_package_items.blank?
    package_labels.map {|label, content_id, reference_number| TranstechHelper.generate_barcode(barcode_base_name_for_label(label), label)}
  end

  def generate_barcode_for_master_pack_labels
    master_package_labels.compact.map {|master_package_label| TranstechHelper.generate_barcode(barcode_base_name_for_master_package(master_package_label), master_package_label)}
  end

  def generate_package_items
    return if display_package_items.present?
    return [] unless confirmed?
    _custom_package_labels = custom_package_labels.presence || []
    PackageItem.transaction do
      package_count = 0
      lr = display_lr_contents.first.try(:lr) 
      return if lr.blank?
      lr.lock!
      leading_zeros = "%s%0#{TranstechHelper.operational_parameter_for(self.service_provider_id, :package_label_length)}d"
      _packages = []
      display_lr_contents.each do |lr_content|
        (1..lr_content.no_of_packages.to_i).to_a.each do |i|
          package_count += 1
          label = _custom_package_labels[package_count].presence || (leading_zeros % [lr.number, package_count])
          _packages << {label: label, lr_id: lr.id, lr_content_id: lr_content.id, shipper_id: lr.shipper_id, service_provider_id: lr.service_provider_id, provider_id: self.service_provider_id, is_system_recorded: true, product_id: lr_content.product_id, created_at: "'#{Time.now.strftime("%Y-%m-%d %H:%M:%S")}'", updated_at: "'#{Time.now.strftime("%Y-%m-%d %H:%M:%S")}'"}
          #_pi = lr.package_items.new(label: label, lr_content_id: lr_content.id, shipper_id: lr.shipper_id, service_provider_id: lr.service_provider_id, provider_id: self.service_provider_id, is_system_recorded: true, product_id: lr_content.product_id)
          #_pi.save!
        end
      end
      bulk_generate_package_items(_packages, lr)
    end
  end

  def bulk_generate_package_items(_packages, lr) #this we are checking validation on bulk 
    return unless _packages.present? || lr.present?
    _last_pi = _packages.pop
    _pi = lr.package_items.new(_last_pi)
    if _pi.package_label_uniqueness_validation(_packages.map{|pi| pi[:label]}.flatten.uniq.compact).present?
      lr.package_items.create!(_packages) if _packages.present?
    elsif _packages.present?
      sql = "INSERT INTO package_items (`label`, `lr_id`, `lr_content_id`, `shipper_id`, `service_provider_id`, `provider_id`, `is_system_recorded`, `product_id`, `created_at`, `updated_at`) VALUES "

      sql_values = []
      _packages.each do |pi|
        values = pi.values
        values[0] = "'#{values[0]}'"
        sql_values << "(#{values.join(", ")})"
      end

      sql += sql_values.join(", ")
      ActiveRecord::Base.connection.insert_sql(sql)
    end
    _pi.save!
  end

  def barcode_url_for_label(label)
    TranstechHelper.barcode_url(barcode_base_name_for_label(label))
  end

  def barcode_url_for_master_package_label(label)
    TranstechHelper.barcode_url(barcode_base_name_for_master_package(label))
  end

  def transport_order_reference
    "Lr #{number}"
  end

  def summary_with_delivery
    summary.to_s.tap do |s|
      s << "/ Delivered on #{TranstechHelper.notify_date(delivered_at)}" if delivered?
    end
  end

  def can_add_to_manifest?(manifest)
    consignment_holds.detect { |ch| ch.stop_action?(:add_to_manifest, manifest: manifest) }.blank? &&
      (!outsourced_lr_pending? || (manifest.lane_consider_draft_lr? && unconfirmed?))
  end

  def outsourced?
    r = extn_attr "outsourced?" do 
      v = provided_service.try(:outsourced?).present?
      [v , true]
    end
    r.is_a?(String) ? r == "true" : r 
  end

  def outsourced_lr
    outsourced? ? secondary_transport_order : nil
  end

  def outsourced_lr_number
    extn_attr "outsourced_lr_number" do 
      v = outsourced? ? (secondary_transport_order.try(:number) || UNASSIGNED) : nil
      [v.to_s , !outsourced? || v.present? && (v != UNASSIGNED)]
    end
  end

  def outsourced_lr_pending?
    outsourced? && secondary_transport_order.try(:number).blank?
  end

  def package_labels
    return [] unless display_lr_contents.present?
    if display_package_items.present?
      #display_package_items.map{|_pi| [_pi.label, _pi.lr_content_id, _pi.lr_content.inventory_reference]}
      PackageItem.where(lr_id: display_package_items.first.lr_id).preload(:lr_content).map{|_pi| [_pi.label, _pi.lr_content_id, _pi.lr_content.inventory_reference]}
    else
      return [] unless confirmed?
      package_count = 0
      leading_zeros = "%s%0#{TranstechHelper.operational_parameter_for(self.service_provider_id, :package_label_length)}d"
      display_lr_contents.map { |lr_content|
        packages = lr_content.no_of_packages
        (1..packages).to_a.map { |unit_number|
          package_count += 1
          leading_zeros % [self.number, package_count]
        }.map { |label| [label, lr_content.id, lr_content.inventory_reference] }
      }.sum
    end
  end

  def master_package_labels
    display_package_items.map{|_pi| _pi.master_package_label}.uniq.compact
  end

  def pkg_labels(acn, manifest, f_id)
    return [] unless display_lr_contents.present?
    if display_package_items.present?
      billable_weight = self.actual_chargeable_weight_in_kgs.to_f.round(2)
      actual_weight = self.weight_in_kgs.to_f.round(2)
      unloading_branch = self.manifest_lrs.where(manifest_id: manifest.id).last&.sub_manifest&.get_exit_facility
      display_package_items.map{|_pi| [{:_id => _pi.label, :lr_number => _pi.lr_content.try(:lr).try(:number), :acn => acn, :m_no => manifest.number, :status => get_package_status(_pi.label, acn, f_id, manifest), :delivery_hub => get_delivery_branch, :destination_code => delivery_branch_code, :hs => get_hold_status.presence || '', :lr_id => self.try(:id), shipper_name: self.original_shipper_name || '', :weight => billable_weight, :unloading_branch => unloading_branch, :actual_weight => actual_weight}]}
    else
      return [] unless confirmed?
      package_count = 0
      leading_zeros = "%s%0#{TranstechHelper.operational_parameter_for(self.service_provider_id, :package_label_length)}d"
      billable_weight = self.actual_chargeable_weight_in_kgs.to_f.round(2)
      actual_weight = self.weight_in_kgs.to_f.round(2)
      unloading_branch = self.manifest_lrs.where(manifest_id: manifest.id).last&.sub_manifest&.get_exit_facility
      display_lr_contents.map { |lr_content|
        packages = lr_content.no_of_packages
        (1..packages).to_a.map { |unit_number|
          package_count += 1
          leading_zeros % [self.number, package_count]
        }.map { |label| [{:_id => label, :lr_number => lr_content.try(:lr).try(:number), :acn => acn, :m_no => manifest.number, :status => get_package_status(label, acn, f_id, manifest), :delivery_hub => get_delivery_branch, :destination_code => delivery_branch_code, :hs => get_hold_status.presence || '', :lr_id => self.try(:id), shipper_name: self.original_shipper_name || '', :weight => billable_weight, :unloading_branch => unloading_branch, :actual_weight => actual_weight}] }
      }.sum
    end
  end

  def future_stop_pkgs(acn, manifest, f_id)
    return [] unless display_lr_contents.present?
    if display_package_items.present?
      display_package_items.map{|_pi| {:_id => _pi.label, :label => _pi.label} }
    else
      return [] unless confirmed?
      package_count = 0
      leading_zeros = "%s%0#{TranstechHelper.operational_parameter_for(self.service_provider_id, :package_label_length)}d"
      display_lr_contents.map { |lr_content|
        packages = lr_content.no_of_packages
        (1..packages).to_a.map { |unit_number|
          package_count += 1
          leading_zeros % [self.number, package_count]
        }.map { |label| {:_id => label, :label => label} }
      }.sum
    end
  end

  def get_hold_status
    hold_statuses = nil
    hold_statuses = self.consignment_holds.map(&:hold_type).join(', ') if self.consignment_holds.present?
    hold_statuses
  end

  def get_delivery_branch
    val_str = ""
    fac = serving_facility_at_destination
    val_str = "#{fac.code.present? ? fac.code : fac.name}(#{fac.city}, #{fac.state})"
  end

  def get_package_status(label, acn, f_id, manifest)
    lr = self
    m = manifest
    manifest_lr = m.manifest_lrs.find_by_lr_id(lr.id) if lr.present? && m.present?
    mp = ManifestPackage.find_by_manifest_lr_id_and_label(manifest_lr.id, label) if manifest_lr.present?
    if acn == 'load_trailer_by_package_scan'
      ((manifest_lr.present? && (manifest_lr.loaded? || manifest_lr.dispatched?)) || (mp.present? && mp.unloaded_at.blank?) || (mp.present? && (mp.loaded_at.present? && mp.unloaded_at.present?) && (mp.loaded_at > mp.unloaded_at)) ) ? 'loaded' : ''
    elsif acn == 'unload_trailer_by_package_scan'
      ((manifest_lr.present? && (manifest_lr.loaded? || manifest_lr.dispatched? || (m.is_out_for_pickup? && manifest_lr.added?))) || (mp.present? && mp.unloaded_at.blank?) || (mp.present? && (mp.loaded_at.present? && mp.unloaded_at.present?) && (mp.loaded_at > mp.unloaded_at)) || (mp.blank? && !manifest_lr.manifest_packages.blank? && manifest_lr.status != 'unloaded' && manifest_lr.manifest_packages.map(&:unloading_facility_id).compact.present?)) ? 'loaded' : ''
    end
  end

  def package_labels_with_barcode
    package_labels.map do |label, content_id, reference_number|
      [label, barcode_url_for_label(label), reference_number]
    end
  end

  def selected_package_labels_with_barcode(package_labels)
    partial_pacakge_labels = display_package_items.select{|_pi| package_labels.include? _pi.label.to_s }
    
    partial_pacakge_labels.map do |pi|
      [pi.label, barcode_url_for_label(pi.label), reference_number]
    end
  end

  def master_package_labels_with_barcode
    master_package_labels.map do |label, content_id, reference_number|
      [label, barcode_url_for_master_package_label(label), reference_number]
    end
  end

  def self.fetch_by_package_label(label, sp_id, search= true)
    return nil unless label.present?
    lrs = PackageItem.active_lrs(Lr, label)
    lr = lrs.map{|lr| [lr, lr.outsourced_lr] }.flatten.compact.detect { |lr| lr.service_provider_id == sp_id }
    if lr.blank? && search
      lr = TranstechHelper.operational_parameter_for(sp_id, :package_label_length) == 4 ? label.match(/^(\S+)(\d{4})$/) && Lr.where(number: $1, service_provider_id: sp_id).where('state <> ?', 'canceled').first :
      label.match(/^(\S+)(\d{3})$/) && Lr.where(number: $1, service_provider_id: sp_id).where('state <> ?', 'canceled').first
      #lr.present? && lr.package_labels.map(&:first).include?(label) ? lr : nil
    end
    lr = ((lr.present? && lr.request_rto? && lr.child_lrs.size == 1) ? lr.child_lrs.first : lr)
    return lr
  end


  def outsourced_service_provider
    outsourced? ? secondary_transport_order.try(:service_provider).presence : nil
  end

  def outsourced_service_provider_name
    extn_attr "outsourced_service_provider_name" do 
      v = outsourced_service_provider.try(:name)
      [v , !outsourced? || v.present?]
    end
  end

  def outsourced_booked_service_provider_name
    booked_procurement_response.try(:service_provider).try(:name)
  end

  def primary_service_provider
    outsourced_from_lr_id.present? ? outsourced_from_lr.try(:service_provider).presence : nil
  end

  def primary_service_provider_name
    extn_attr "primary_service_provider_name" do 
      v = primary_service_provider.try(:name)
      [v , !outsourced_from_lr_id.present? || v.present? ]
    end
  end

  def service_provided_by
    extn_attr "service_provided_by" do 
      v = nil
	    case
	    when outsourced_from_lr_id.present? then 
	      v = "#{primary_service_provider_name} via #{service_provider_name}" 
	    when outsourced_lr.present? then 
	      v = "#{service_provider_name} via #{outsourced_service_provider_name}" 
	    else 
	      v = "#{service_provider_name}"
	    end
      [ v , outsourced_from_lr_id.present? || outsourced_lr.present? || !outsourced? ]
    end
  end

  def ftl_secondary_service_provider
    extn_attr "ftl_secondary_service_provider" do 
      v = full_load? ? secondary_transport_order.try(:service_provider).presence : nil
      [v , full_load? && v.present? ]
    end
  end

  def ftl_challan_service_provider
    full_load? ? challan.try(:service_provider) : nil
  end

  def challan
    @challan ||= from_challan.presence || secondary_transport_order.presence
  end

  def create_with_secondary!
    Lr.transaction do
      check_attributes
      Rails.logger.info("LR attributes : #{self&.inspect}")
      Rails.logger.info("LR  consignment_invoice attributes : #{self&.consignment_invoice&.inspect}")

      if outsourced?
        ba_lr = read_attribute(:number).try(:strip)
        Rails.logger.info("case in create_with_secondary! 1 : #{ba_lr&.inspect}")
        write_attribute(:number, nil)
        self.should_generate_lr_number = 'true'
        Rails.logger.info("case in create_with_secondary! 2 : #{self&.inspect}")
      else
        ba_lr = ba_lr_number.try(:strip)
        Rails.logger.info("case in create_with_secondary! 3 : #{ba_lr&.inspect}")
      end
      Rails.logger.info("Determining whether to create normal LR : #{!read_attribute(:number).present? && !is_draft?}")
      if !read_attribute(:number).present? && !is_draft?
         self.should_generate_lr_number = 'true'
         Rails.logger.info("case in create_with_secondary! 4 : #{self&.inspect}")
      elsif is_draft?
        self.try(:transport_order_extension).update_attributes!(:draft => true, consolidate: true)
        Rails.logger.info("case in create_with_secondary! 5 : #{self&.transport_order_extension&.inspect}")
      end
      remove_lr_contents_with_zero_units
      Rails.logger.info("case in create_with_secondary! 6 #{self&.consignment_invoice&.inspect}")
      if vehicle_number.present? && truck_category_id.present? && (outsourced? || secondary_service_provider_id.present?)
        Rails.logger.info("case in create_with_secondary! 7 #{self&.consignment_invoice&.inspect}")
        Rails.logger.info("case in create_with_secondary! 71 #{outsourced?}")
        Rails.logger.info("case in create_with_secondary! 72 #{secondary_service_provider_id.present?}")
        validate_for_import(vehicle_number)
        Rails.logger.info("case in create_with_secondary! 73 #{self&.consignment_invoice.inspect}")
        v = Vehicle.find_by_registration_number(vehicle_number)
        vehicle = v.present? ? v : Vehicle.create!(registration_number: vehicle_number, truck_category_id: truck_category_id)
        vehicle_id = vehicle.try(&:id)
        Rails.logger.info("case in create_with_secondary! 8 #{vehicle&.inspect}")
      else
        Rails.logger.info("case in create_with_secondary! 9 #{self&.consignment_invoice&.inspect}")
        self.vehicle_number = nil
      end
      Rails.logger.info("LR  consignment_invoice attributes 10 : #{self&.consignment_invoice&.inspect}")
      save!
      Rails.logger.info("case in create_with_secondary! 11 #{self&.inspect}")
      self.update_delivery_slot!({appointment_slot_date: self.transport_order_extension.attributes['appointment_slot_date'].to_date, appointment_slot_id: self.transport_order_extension.attributes['appointment_slot_id'].to_i}) if self.transport_order_extension.attributes['appointment_slot_date'].present? && self.transport_order_extension.attributes['appointment_slot_id'].present?
      self.reload
      Rails.logger.info("LR Value after reload 12 #{self&.inspect}")
      update_invoice_number! if requestable.blank? && consignment_invoice.present?
      Rails.logger.info("case in create_with_secondary! 13 #{requestable&.inspect}")
      Rails.logger.info("case in create_with_secondary! 14 #{consignment_invoice&.inspect}")

      if outsourced? || secondary_service_provider_id.present?
        Rails.logger.info("if condition for create secondary where outsourced 15 #{outsourced?}")
        Rails.logger.info("secondary_service_provider_id present? 16 #{secondary_service_provider_id.present?}")
        pr = get_or_build_procurement(creator || service_provider.primary_user, create_responses=false)
        Rails.logger.info("case in create_with_secondary! 17 #{pr&.inspect}")
        create_secondary!(secondary_service_provider_id, ba_lr, ba_lr.blank?, pr.try(:requester))
      end

      if dispatch_date_and_time.present?
        self.reload
        Rails.logger.info("case in create_with_secondary! 18 #{self&.consignment_invoice&.inspect}")
        raise ShipxException.new("LR cannot be dispatched", self) unless can_be_dispatched?
        raise ShipxException.new("Driver details blank or Invalid", self) if is_full_load && challan.present? && challan.driver1_id.blank?
        da = get_dispatch_attributes(dispatch_date_and_time.to_datetime)
        Rails.logger.info("case in create_with_secondary! 19 #{da&.inspect}")
        dispatch!(da)
      end
    end
  end

  def vehicle_and_outsourced_lr_creation!(attrs)
    Lr.transaction do
      if (attrs['vehicle_number'].present? && truck_category_id.present?)
        validate_for_import(attrs['vehicle_number'])
        v = Vehicle.find_by_registration_number(attrs['vehicle_number'])
        vehicle = v.present? ? v : Vehicle.create!(registration_number: attrs['vehicle_number'], truck_category_id: truck_category_id)
        self.vehicle_id = vehicle.try(&:id)
      end

      save!

      if outsourced?
        pr = get_or_build_procurement(creator || service_provider.primary_user, create_responses=false)
        auto_lr = (attrs['auto_generate_lr_number'] == '1') ? false : true
        create_secondary!(secondary_service_provider_id, attrs['number'], auto_lr, pr.try(:requester))
      end
    end
  end

  def check_attributes
    if consignor_company_id.blank? && consignor_address_id.blank? && consignee_company_id.blank? && consignee_address_id.blank?
      errors.add(:base, 'Company code and facility code for either consignor or consignee is mandatory')
    else
      if consignor_company_id.blank? && consignor_address_id.blank? && (consignor_pin.blank? || consignor_city.blank? || consignor_state.blank?)
         errors.add(:base, 'Consignor city, state and pin must be entered')
      elsif consignor_company_id.blank? && consignor_address_id.blank?
        check_pin(consignor_pin)
      elsif consignor_address_id.present?
        blank_out_additional_consignor_details
      end

      if consignee_company_id.blank? && consignee_address_id.blank? && (consignee_pin.blank? || consignee_city.blank? || consignee_state.blank?)
        errors.add(:base, 'Consignee city, state and pin must be entered')
      elsif consignee_company_id.blank? && consignee_address_id.blank?
        check_pin(consignee_pin)
      elsif consignee_address_id.present?
        blank_out_additional_consignee_details
      end
    end
    lrc_validation = false
    lr_contents.each do |lrc|
      if lrc.length.present? || lrc.width.present? || lrc.height.present?
        lrc_validation = true if lrc.length.blank? || lrc.width.blank? || lrc.height.blank?
      end
    end
    errors.add(:base, 'Invalid data: Length X Width X Height') if lrc_validation
    
    errors.add(:base, 'Payment mode is invalid') if payment_mode.blank?
    if self.special_service_lines.detect{|ssl| ssl.special_service_id == 0 }.present?
      self.special_service_lines.map(&:destroy)
      errors.add(:base, 'Could not determine special service with the input provided')
    elsif self.special_services.compact.blank? && self.special_service_lines.present?
      self.special_service_lines.map(&:destroy)
   end
    # if number.present? && number != "draft" && delivery_order_numbers.present?
    #   errors.add(:base, 'Either LR number or Delivery Order Number should be given')
    # end
    if ConsignmentInvoice.check_duplicate_do_entry(shipper_id, consignment_invoice.map{|a| a['delivery_order_number']}.compact)
      errors.add(:base, 'Consignment wrt the delivery order is already addressed')
    end
    if is_draft?
     errors.add(:base, 'Draft Lr with BA is not valid!') if secondary_service_provider_id.present?
     errors.add(:base, 'Consignment Number not required for Draft Lr') if (number.present? && number != "draft" && number != "Unassigned")
    end 
    if self.transport_order_extension.try(:attributes).present? &&
        self.transport_order_extension.attributes['appointment_slot_date'].present? &&
        !self.transport_order_extension.attributes['appointment_slot_id'].present?
      errors.add(:base, 'Appointment Slot is not valid') 
    end
    raise ShipxException.new(errors.full_messages.join(", "), self) if errors.count > 0
  end

  def assign_company(name)
    Company.find_by_name(name).try(:id)
  end

  def check_pin(pin)
    errors.add(:base, 'Invalid Consignor Pin') if pin.present? && PinCode.find_by_code(pin).blank?
  end

  def blank_out_additional_consignor_details
    self.consignor_address_line1 = ''; self.consignor_address_line2 = ''; self.consignor_address_line3 = ''; self.consignor_city = ''; self.consignor_state = ''; self.consignor_pin = '';
  end

  def blank_out_additional_consignee_details
    self.consignee_address_line1 = ''; self.consignee_address_line2 = ''; self.consignee_address_line3 = ''; self.consignee_city = ''; self.consignee_state = ''; self.consignee_pin = '';
  end

  def create_secondary(secondary_sp_id, secondary_lr_number, should_generate_lr_number, current_company)
    Lr.shipx_transaction do
      create_secondary!(secondary_sp_id, secondary_lr_number, should_generate_lr_number, current_company)
    end
  end

  def create_secondary!(secondary_sp_id, secondary_lr_number, should_generate_lr_number, current_company)
    Rails.logger.info("Creating secondary LR check : #{self.inspect}")
    Lr.transaction do
      secondary_lr = nil
      if secondary_sp_id.present? && current_company.present? && (secondary_lr_number.present? || should_generate_lr_number.present?)
        raise ShipxException.new("Invalid BA  #{secondary_service_provider_id}", self) if service_provider.valid_vendors_for_procure(procurement_request).find_by_id(secondary_sp_id.to_i).blank?
        booked_response = get_booked_procurement_response_for(secondary_sp_id).presence ||
                           procurement_request.try(:book_response_now, ServiceProvider.find_by_id(secondary_sp_id))
        secondary_lr = current_company.build_document_from_procurement_response(booked_response) if booked_response
        procurement_request.add_manage_permission_to_ba(booked_response) if booked_response.present? && procurement_request.present?
        if secondary_lr.present?
          secondary_lr.number = secondary_lr_number.try(:strip)
          secondary_lr.should_generate_lr_number = should_generate_lr_number.present? if secondary_lr.is_a? Lr
          secondary_lr.vehicle_id = vehicle_id
          secondary_lr.driver1_id = driver1_id if driver1_id.present?
          secondary_lr.build_or_fetch_transport_order_extension(vendor_pan_number: vendor_pan_number) if secondary_lr.service_provider.try(:is_broker?) && self.vendor_pan_number.present?
          secondary_lr.create_and_propagate!
        end
      end
      if !is_draft?
        raise ShipxException.new("Unable to book against BA #{secondary_service_provider_id} -- #{secondary_lr_number}", self) unless secondary_lr.present?
      end
    end
  end

  def can_be_delivered?
    #TODO VENKY Can this be extn_attr?
    return @can_be_delivered unless @can_be_delivered.nil?
    return true if is_self_pickup_or_delivery? && invoice_number.present?
    return true if is_direct_delivery_required? && invoice_number.present?
    @can_be_delivered = dispatched? && (outsourced? ? outsourced_delivery_allowed? : non_outsourced_delivery_allowed?) && invoice_number.present?
  end

  def is_self_pickup_or_delivery?
    provided_service_option.try(:is_self_pickup).present?
  end

  def is_direct_delivery_required?
    dispatched? && !delivered? && !outsourced? && active_manifest.present? && active_manifest.can_record_direct_delivery_for(self)
  end
  
  #-- to skip the active delivery trip for API
  def skip_active_delivery_trip?
    return is_full_load? || is_self_pickup_or_delivery? || !service_provider.shipx_customer? 
  end

  def display_lr_contents
    return @display_lr_contents if @display_lr_contents.present?
    if outsourced_from_lr.present?
      @display_lr_contents = outsourced_from_lr.lr_contents
    elsif parent_lr.present?
      @display_lr_contents = lr_contents.presence || parent_lr.outsourced_from_lr.try(:lr_contents).presence || parent_lr.lr_contents.presence
    elsif last_mile_parent_lr.present?
      @display_lr_contents = last_mile_parent_lr.display_lr_contents
    elsif requestable.present? && requestable.is_a?(Lr)
      @display_lr_contents = requestable.display_lr_contents
    else
      @display_lr_contents = lr_contents
    end
    @display_lr_contents
  end

  def display_package_items
    return @display_package_items if @display_package_items.present?
    @display_package_items = primary_lr_value_of(:package_items).to_a
  end

  def total_units
    (display_lr_contents.presence || []).map(&:units).sum
  end

  def lr_content_first_line_uom
    self.lr_contents&.first&.uom.presence || self.active_manifest&.product_dimension_unit.presence || "inches"
  end
  
  def permit_hold_removed_at
    r = extn_attr "permit_hold_removed_at" do 
      permit_hold_event = events.select { |e| e.event_type == 'HOLD' && e.description.to_s.include?(ConsignmentHold.hold_event_description(ConsignmentHold::HOLD_ON_PERMITS))}.last

      permit_hold_release_event = events.select { |e| e.event_type == 'RELEASED_FROM_HOLD' && e.description.to_s.include?(ConsignmentHold.release_event_description(ConsignmentHold::HOLD_ON_PERMITS))}.last if permit_hold_event.present? 

      v = permit_hold_release_event.present? ? permit_hold_release_event.occurred_at : nil
      [v , v.present? || (permit_hold_event.blank? && dispatched?) ] # Holds cannot be put post dispatch
    end
    r.is_a?(String) ? DateTime.parse(r) : r
  end

  def hold_added_at(hold_type)
    r = extn_attr "#{hold_type}_hold_added_at" do 

      hold_event = events.select{ |e| e.event_type == 'HOLD' && e.description.to_s.include?(ConsignmentHold.hold_event_description(HOLD_DEF[hold_type]))}.last
      
      v = hold_event.present? ? hold_event.occurred_at : nil
      [v, v.present? || (hold_event.blank?  && dispatched?)]
      end
    r.is_a?(String) ? DateTime.parse(r) : r
  end 

  def permit_hold_added_at
    hold_added_at('permit')
  end
  
  def material_hold_added_at
    hold_added_at('material')
  end

  def consignee_hold_added_at
    hold_added_at('consignee')
  end

  def discrepancy_hold_added_at
    hold_added_at('discrepancy')
  end

  def material_hold_removed_at
    r = extn_attr "material_hold_removed_at" do 
      material_hold_event = events.select { |e| e.event_type == 'HOLD' && e.description.to_s.include?(ConsignmentHold.hold_event_description(ConsignmentHold::HOLD_ON_MATERIAL))}.last

      material_hold_release_event = events.select { |e| e.event_type == 'RELEASED_FROM_HOLD' && e.description.to_s.include?(ConsignmentHold.release_event_description(ConsignmentHold::HOLD_ON_MATERIAL))}.last if material_hold_event.present?

      v = material_hold_release_event.present? ? material_hold_release_event.occurred_at : nil

      [v , v.present? || (material_hold_event.blank? && dispatched?) ]
    end
    r.is_a?(String) ? DateTime.parse(r) : r
  end

  def discrepancy_hold_removed_at
    r = extn_attr "discrepancy_hold_removed_at" do
      discrepancy_hold_event = events.select { |e| e.event_type == 'HOLD' && e.description.to_s.include?(ConsignmentHold.hold_event_description(ConsignmentHold::HOLD_ON_DISCREPANCY))}.last
      discrepancy_hold_release_event = events.select { |e| e.event_type == "RELEASED_FROM_HOLD" && e.description.to_s.include?(ConsignmentHold.release_event_description(ConsignmentHold::HOLD_ON_DISCREPANCY))}.last if discrepancy_hold_event.present?
      v = discrepancy_hold_release_event.present? ? discrepancy_hold_release_event.occurred_at : nil
      [v, v.present? || (discrepancy_hold_event.blank? && dispatched?) ]
    end
    r.is_a?(String) ? DateTime.parse(r) : r
  end

  def consignee_hold_removed_at
    r = extn_attr "consignee_hold_removed_at" do 
      consignee_hold_event = events.select { |e| e.event_type == 'HOLD' and e.description.to_s.include?(ConsignmentHold.hold_event_description(ConsignmentHold::CONSIGNEE_HOLD))}.last
      consignee_hold_release_event = events.select { |e| e.event_type == "RELEASED_FROM_HOLD" && e.description.to_s.include?(ConsignmentHold.release_event_description(ConsignmentHold::CONSIGNEE_HOLD))}.last if consignee_hold_event.present?
      v = consignee_hold_release_event.present? ? consignee_hold_release_event.occurred_at : nil
      [v, v.present? || (consignee_hold_event.blank? && dispatched?) ]
    end
    r.is_a?(String) ? DateTime.parse(r) : r
  end


  def unloaded_at_delivery_branch
    return nil unless serving_facility_at_destination_id.present? && state != CREATED
    #Delivery report didnot use from cache manifest_lrs.includes(:sub_manifest).
    extn_attr "unloaded_at_delivery_branch" do 
      v = manifest_lrs.select {|mlr| mlr.status == 'unloaded' && mlr.sub_manifest&.exit_facility_id == serving_facility_at_destination_id }.first.try(:unloaded_at)
      [ v , v.present? ]
    end
  end

  def unloaded_at_delivery_branch?
    return nil unless serving_facility_at_destination_id.present? && state != CREATED
    manifest_lrs.select {|mlr| [ManifestLr::STATUS_UNLOADED, ManifestLr::STATUS_UNLOADED_DELIVERY_ATTEMPTED].include?(mlr.status) && mlr.sub_manifest&.exit_facility_id == serving_facility_at_destination_id }.present?
  end

  def primary_lr_value_of(_meth)
    return if _meth.blank? || !_meth.is_a?(Symbol)
    if outsourced_from_lr.present?
      outsourced_from_lr.try(_meth)
    elsif parent_lr.present?
      self.try(_meth).presence || parent_lr.outsourced_from_lr.try(_meth).presence || parent_lr.try(_meth)
    elsif last_mile_parent_lr.present?
      last_mile_parent_lr.try(:primary_lr_value_of, _meth)
    elsif requestable.present? && requestable.is_a?(Lr)
      requestable.try(_meth)
    else
      self.try(_meth)
    end
  end

  def cod_amount
    return 0.0 unless is_cod?
    @cod_amount ||= primary_lr_value_of(:consignment_invoice).to_a.sum{|ci| ci.cod_amount.to_f}.round(2)
  end

  def balance_cod_amount
    return 0.0 unless is_cod?
    (cod_amount - primary_lr_value_of(:cod_payment).try(:amount).to_f).round(2)
  end

  def cod
    return nil unless is_cod?
    @cod ||= primary_lr_value_of(:cod_payment)
  end

  def cod_payment_details
    return {} if cod.blank?
    {payment_mode: cod.payment_mode, ref1_name: cod.ref1_name, ref1: cod.ref1, ref2_name: cod.ref2_name, ref2: cod.ref2, notes: cod.notes}
  end

  def to_pay_amount
    return 0.0 unless is_master_to_pay?
    @to_pay_amount ||= to_pay_payable&.total_charge.to_f.round(2)
  end

  def edit_charge?
    automatic_charge_computation_required? ? super : chargeable_list.detect(&:edit_charge?).present?
  end

  def to_pay_invoice
    @to_pay_invoice ||= primary_lr_value_of(:chargeable_list).first&.invoice
  end

  def to_pay_payable
    @to_pay_payable ||= to_pay_invoice.presence || primary_lr_value_of(:chargeable_list).first
  end

  def balance_to_pay_amount
    return 0.0 unless is_master_to_pay?
    @balance_to_pay_amount ||= to_pay_payable&.total_balance_payable.to_f.round(2)
  end

  def balance_to_pay_amount_to_be_completed
    return 0.0 unless is_master_to_pay?
    @balance_to_pay_amount_to_be_completed ||= to_pay_payable&.balance_payment_to_be_completed.to_f.round(2)
  end

  def balance_customer_amount_in_process
    @balance_customer_amount_in_process ||= primary_lr_value_of(:total_payment_in_process)
  end

  def balance_prepaid_amount
    return 0.0 unless is_prepaid_lr?
    @balance_prepaid_amount ||= primary_lr_value_of(:total_balance_payable).to_f.round(2)
  end

  def balance_prepaid_or_to_pay_amount
    return balance_prepaid_amount if is_prepaid_lr?
    return balance_to_pay_amount if is_master_to_pay?
  end

  def original_payment_mode
    @original_payment_mode ||= primary_lr_value_of(:payment_mode)
  end

  def consignee_lat
    r= extn_attr "consignee_lat" do 
      v = consignee_address.try(:lat)
      [ v , v.present? ]
    end
    r.try(:to_f)
  end

  def consignee_lng
    r= extn_attr "consignee_lng" do 
      v = consignee_address.try(:lng)
      [ v, v.present? ] 
    end
    r.try(:to_f)
  end

  def consignor_lat
    r= extn_attr "consignor_lat" do
      v = consignor_address.try(:lat)
      [ v , v.present? ]
    end
    r.try(:to_f)
  end

  def consignor_lng
    r= extn_attr "consignor_lng" do
      v = consignor_address.try(:lng)
      [ v, v.present? ]
    end
    r.try(:to_f)
  end

  def selectable_event_types
    EventMasterRecord.selectable_by_type('Lr').where(name: eligible_event_types)
  end

  def increment_print_count!
    self.print_count = print_count.to_i + 1
    save!
  end

  def increment_package_print_count!
    self.package_print_count = package_print_count.to_i + 1
    save!
  end

  def master_lr
    outsourced_lr? ? outsourced_from_lr : self
  end

  def consignment_holds
    master_lr.try(:holds) || []
  end

  INHERITTED_ATTR_FOR_OUTSOURCED.each do |attr|
    define_method(attr.to_s) {
      master_lr.read_attribute(attr)
    }
  end

  def outsourced_lr?
    outsourced_from_lr_id.present?
  end

  def synchronize_outsourced_lr_offline
    return unless outsourced_lr.present?
    changed_attrs = changes.keys.map(&:to_sym)
    if (changed_attrs & (SYNCH_ATTR_FROM_PRIMARY + [:original_eta, :pickup_expected_at, :last_event_at, :consignor_address_id, :consignee_address_id])).present?
      if defined?(outsourced_lr.synchronize_from_primary_lr)
        if SidekiqWorker.is_worker_active?(LrSynchronizeFromPrimaryLrWorker)
          LrSynchronizeFromPrimaryLrWorker.perform_async(
            outsourced_lr.id,
            outsourced_lr.class.name,
            original_eta_previously_changed?
          )
        else
          outsourced_lr.send_later(:synchronize_from_primary_lr, original_eta_previously_changed?)
        end
      end
    elsif (changed_attrs & INHERITTED_ATTR_FOR_OUTSOURCED).present?
      if defined?(outsourced_lr.xapian_reindex)
        if SidekiqWorker.is_worker_active?(LrXapianReindexWorker)
          Rails.logger.info("LR---synchronize_outsourced_lr_offline---LrXapianReindexWorker---")
          LrXapianReindexWorker.perform_async(outsourced_lr.id, outsourced_lr.class.name)
        else
          Rails.logger.info("LR---synchronize_outsourced_lr_offline---DelayedJob---")
          outsourced_lr.send_later(:xapian_reindex)
        end
      end
    end
    if SidekiqWorker.is_worker_active?(ComputeRateOfflineWorker)
      Rails.logger.info("lr---ComputeRateOfflineWorker---")
      ComputeRateOfflineWorker.perform_async(outsourced_lr.id) if defined?(outsourced_lr.compute_rate_offline) && (changed_attrs & RATE_ATTRIBUTES).present?
      Rails.logger.info("lr---compute_rate_offline---")
    else
      outsourced_lr.send_later(:compute_rate_offline) if defined?(outsourced_lr.compute_rate_offline) && (changed_attrs & RATE_ATTRIBUTES).present?
    end
  end

  def synchronize_primary_lr_offline
    primary_lr = outsourced_from_lr
    return unless primary_lr.present?
    changed_attrs = changes.keys.map(&:to_sym)
    if (changed_attrs & (SYNCH_ATTR_FROM_OUTSOURCED + [:last_event_at])).present?
      if SidekiqWorker.is_worker_active?(LrSynchronizeFromOutsourcedLrWorker)
        Rails.logger.info("LR---synchronize_primary_lr_offline---LrXapianMarkNeedsIndexWorker---")
        LrSynchronizeFromOutsourcedLrWorker.perform_async(primary_lr.id, primary_lr.class.name)
      else
        Rails.logger.info("LR---synchronize_primary_lr_offline---DelayedJob---")
        primary_lr.send_later(:synchronize_from_outsourced_lr)
      end
    elsif (changed_attrs & [:number]).present?
      if SidekiqWorker.is_worker_active?(LrXapianMarkNeedsIndexWorker)
        Rails.logger.info("LR---synchronize_primary_lr_offline---LrXapianMarkNeedsIndexWorker---")
        LrXapianMarkNeedsIndexWorker.perform_async(primary_lr.id, primary_lr.class.name)
      else
        Rails.logger.info("LR---synchronize_primary_lr_offline---DelayedJob---")
        primary_lr.send_later(:xapian_mark_needs_index)
      end
      primary_lr.update_extn_attr_offline(refresh=true)
    end
  end

  def synchronize_from_outsourced_lr
    return unless outsourced_lr.present?
    Lr.transaction do
      SYNCH_ATTR_FROM_OUTSOURCED.each do |attr|
        write_attribute(attr, outsourced_lr.read_attribute(attr))
      end
      #self.state = get_new_status_from(outsourced_lr)
      set_last_event_at_if_required
      save!
    end
  end

  def synchronize_from_primary_lr(force_recompute_eta=false)
    primary_lr = outsourced_from_lr
    return unless primary_lr.present?
    Lr.transaction do
      SYNCH_ATTR_FROM_PRIMARY.each do |attr|
        write_attribute(attr, primary_lr.read_attribute(attr))
      end
      self.consignor_address_id = primary_lr.consignor_address.try(:facility_for, primary_lr.service_provider_id, check_city=true).try(:id)
      self.consignee_address_id = primary_lr.consignee_address.try(:facility_for, primary_lr.service_provider_id, check_city=true).try(:id)
      set_last_event_at_if_required
      self.force_recompute_eta = force_recompute_eta
      set_ready_for_pickup_at_if_required if changes.blank?
      save!
    end
    last_mile_child_lr.synchronize_last_mile_child_lr(force_recompute_eta, self) if last_mile_child_lr.present?
  end

  def synchronize_last_mile_child_lr(force_recompute_eta=false, from_lr=nil)
    return unless from_lr.present?
    Lr.transaction do
      SYNCH_ATTR_LAST_MILE.each do |attr|
        write_attribute(attr, from_lr.read_attribute(attr))
      end

      if from_lr.outsourced?
        self.volumetric_weight_input = from_lr.read_attribute(:volumetric_weight_input)
        self.volumetric_weight_input_measure = from_lr.read_attribute(:volumetric_weight_input_measure)
      else
        self.volumetric_weight_input = from_lr.volumetric_weight_input
        self.volumetric_weight_input_measure = from_lr.volumetric_weight_input_measure
      end

      self.consignee_address_id = from_lr.consignee_address.try(:facility_for, from_lr.service_provider_id, check_city=true).try(:id)
      set_last_event_at_if_required
      self.force_recompute_eta = force_recompute_eta
      save!
    end
  end

  def non_dispatched_return_lr?
    consignment_type == CONSIGNMENT_TYPE_RETURN && parent_lr.present? && 
    ((challan.present? && challan.require_dispatch_updates?) || (has_active_manifest? && !active_manifest.dispatched?))
  end

  def dispatch!(dispatch_attributes={}, create_event=true, manifest_id=nil, force_dispatch=false)
    return if dispatched?
    raise ShipxException.new("LR# #{requestable.number} is canceled status", self) if (requestable.is_a?(Lr)  && (requestable.canceled? || requestable.lost? || requestable.unclaimed?))
    date = dispatch_attributes[:occurred_at].presence || Time.current
    set_seal_number(dispatch_attributes[:seal_number], dispatch_attributes[:seal_number2]) if seal_number_required? && dispatch_attributes.key?(:seal_number)
    dispatch_location_id = dispatch_attributes[:event_location_facility_id]
    void_current_location_facility = void_current_location_facility?(dispatch_location_id, manifest_id)
    Lr.transaction do
      if delivered?
        if dispatch_date.blank?
          update_attributes!(dispatch_date: date)
          events.build(dispatch_attributes).save!  if create_event
        end
        [secondary_transport_order, outsourced_from_lr, from_challan].compact.map do |_to|
          _to.dispatch!(dispatch_attributes, create_event=true)
        end
      elsif (require_dispatch_updates? || non_dispatched_return_lr?) && (inventory_update_reqd_at_dispatch || !on_dispatch_hold?)
        _attrs = { state: TransportOrder::DISPATCHED, dispatch_date: date, pickup_expected_at: pickup_expected_from_dispatch(date) }
        _attrs[:current_location_facility_id] = nil if void_current_location_facility
        update_attributes!(_attrs)
        emr = EventMasterRecord.find_by_entity_type_and_name("Lr", Event::POD_DISPATCH_TO_COMMERCIAL)
        update_pod_status(emr) if self.internal?
        events.build(dispatch_attributes).save!  if create_event
        dispatch_inventory_update! if inventory_update_reqd_at_dispatch
        if SidekiqWorker.is_worker_active?(CreateCostRevenueRequestWorker)
          Rails.logger.info("lr---CreateCostRevenueRequestWorker---")
          CreateCostRevenueRequestWorker.perform_async(requestable.class.name, requestable.id) if requestable.present?
        else
          Rails.logger.info("lr---create_cost_revenue_for_requestable---")
          send_later :create_cost_revenue_for_requestable if requestable.present?
        end
        [secondary_transport_order, outsourced_from_lr, from_challan].compact.map do |_to|
          _to.dispatch!(dispatch_attributes, create_event=true)
        end
      else
        record_out_for_delivery_event(dispatch_attributes) if !on_dispatch_hold? && can_be_record_out_for_delivery_event!(dispatch_location_id)
        update_attributes!(current_location_facility_id: nil) if void_current_location_facility
        update_attributes!(dispatch_date: date) if force_dispatch
        [secondary_transport_order, outsourced_from_lr, from_challan].compact.map do |_to|
          _to.update_attributes!(current_location_facility_id: nil) if _to.void_current_location_facility?(dispatch_location_id)
        end
      end
    end
    send_ptl_dispatch_request if can_track_ptl_lr?(true)
    trigger_eway_part_b_process if direct_procured?
    update_current_location_if_already_unloaded(manifest_id) if manifest_id.present? && void_current_location_facility
  end

  def seal_numbers
    @seal_numbers ||= challan.try(:seal_number).to_s.split(',')
  end

  def seal_number
    seal_numbers[0] if seal_number_count > 0
  end

  def seal_number2
    seal_numbers[1] if seal_number_count > 1
  end

  def seal_number=(seal_no)
    @seal_number = seal_no
  end

  def event_seal_num
    seal_num = "Seal# #{self.seal_number}"
    seal_num += ", Seal2# #{self.seal_number2}" if  seal_number_count > 1
    seal_num
  end

  def set_seal_number(seal_no,seal2_no)
    raise ShipxException.new("Seal Number cannot be blank.", self) if seal_no.blank? && seal_number_count > 0 && !skip_seal_number_validation?
    validate_seal_number(seal_no, seal2_no) if !skip_seal_number_validation?
    return true if seal_no.blank? && seal2_no.blank?
    raise ShipxException.new("Seal2 Number cannot be blank.", self) if seal2_no.blank? && seal_number_count > 1 && !skip_seal_number_validation?
    raise ShipxException.new("Seal Numbers should be unique", self) if seal2_no.presence && seal_no == seal2_no && !skip_seal_number_validation?
    if challan.present?
      challan.seal_number = [seal_no, seal2_no].select(&:present?).join(', ')
      challan.save!
      @seal_number = seal_no
    else
      raise ShipxException.new("Seal Number cannot be assigned before procuring vehicle", self)
    end
  end

  def seal_number_required?
    Rails.application.config.sealno_required_while_lr_dispatch && manifests.blank? && !skip_seal_number_validation? && seal_number_count > 0
  end

  def seal_number_count
    return @seal_number_count if @seal_number_count.present?
    tc_id = challan.try(:truck_category_id)
    serviced_tc = service_provider.serviced_truck_categories.find_by_truck_category_id(tc_id) if service_provider.present? && tc_id.present?
    @seal_number_count = serviced_tc.try(:seal_number_count).to_i
  end

  def skip_seal_number_validation?
    shipper.try(:seal_number_not_required) ? true : false
  end

  def update_pod_status(emr)
    return if emr.blank?
    pods = self.try(:internal_consignment_pods).includes(:pod, :lr).map(&:pod)
    current_user_id = current_user_id.presence || updater_id.presence || creator_id
    pods.map{|pod| pod.lr.update_pod_record_status(current_user_id,emr) unless [Pod::RECEIVED_BY_COMMERCIAL,Pod::CLOSED].include? pod.status}  
  end

  def update_current_location_if_already_unloaded(manifest_id)
    mlr = self.manifest_lrs.detect { |mlr| mlr.unloaded? && mlr.manifest_id == manifest_id }
    self.update_attributes!(current_location_facility_id: mlr.unloaded_at_facility_id) if mlr.present? && mlr.unloaded_at_facility_id.present?
  end

  def pickup_expected_from_dispatch(date=nil)
#    date = date.presence || dispatch_date
#    if !new_record? && change_eta_from_dispatch?(date) && !on_dispatch_hold?
#      get_date_from_pickup_calendar(date)
#    else
      pickup_expected_at
#    end
  end

  def change_eta_from_dispatch?(date)
    true
    #date < self.ready_for_pickup_at
  end

  def is_prepaid_lr?
    payment_mode == PREPAID
  end

  def is_to_pay_lr?
    payment_mode == TO_PAY
  end

  def invoice_trigger_state
    return @invoice_trigger_state unless @invoice_trigger_state.nil?

    # pre-paid need to be invoiced as soon as created irrespective of contract.when_to_invoice. same for generic/walk-in customer
    return @invoice_trigger_state = Contract::WHEN_TO_INVOICE_OPTIONS.last if shipper.is_generic_customer || is_prepaid_lr?

    # To-pay need to be invoiced as soon as dispatched irrespective of contract.when_to_invoice
    return @invoice_trigger_state = Contract::WHEN_TO_INVOICE_OPTIONS.last if is_to_pay_lr? && (delivered? || rto? || dispatched?)

    if delivered? || rto?
      @invoice_trigger_state = case 
                               when pod_for_invoicing_received? then Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD_COMMERCIAL
                               when pod_received? then Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD
                               when epod_received? then Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_EPOD
                               else Contract::WHEN_TO_INVOICE_OPTION_DELIVERED
                               end
    elsif dispatched?
      @invoice_trigger_state = Contract::WHEN_TO_INVOICE_OPTION_DISPATCHED
    else
      @invoice_trigger_state = Contract::WHEN_TO_INVOICE_OPTION_CREATED
    end
    @invoice_trigger_state
  end

  def pod_applicable?
    true
  end

  def record_service_change_event
    if changes['provided_service_option_id'].present? && (changes['provided_service_option_id'].compact.count > 1) && !new_record?
      old_pso = ProvidedServiceOption.find_by_id(provided_service_option_id_was)
      new_pso = ProvidedServiceOption.find_by_id(provided_service_option_id)

      if old_pso.try(:service_option_id) != new_pso.try(:service_option_id)
        self.events.create(creator_id: current_user_id,
                        event_type: Event::GENERAL,
                        event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::GENERAL).try(:id),
                        occurred_at: Time.current,
                        description: "Service Option Changed from #{old_pso.try(:name)} to #{new_pso.try(:name)}")
      end
    end
  end

  def sanitize_state_name
    self.consignor_state = State.get_state_name(self.consignor_state).presence || self.consignor_state if self.consignor_state_changed?
    self.consignee_state = State.get_state_name(self.consignee_state).presence || self.consignee_state if self.consignee_state_changed?
  end

  def sanitize_number
    self.number = self.read_attribute(:number).gsub(/[[:space:]]+$/, '').gsub(/^[[:space:]]+/, '') if self.read_attribute(:number).present?
  end

  def tracking_status
    if created? || pickup_recorded?
      status = display_hold_status.present? ? "#{display_hold_status} : " : ""
      status += before_dispatch_status
    elsif dispatched?
      status = display_hold_status.present? ? "#{display_hold_status} : " : ""
      status += last_tracking_status
    elsif delivered?
      "Delivered on #{TranstechHelper.notify_date(delivered_at)}"
    elsif canceled?
      "Canceled"
    elsif closed? && state == Lr::REQUEST_RTO
      "Requested RTO"  + " (#{last_tracking_status})"
    elsif closed? && state == Lr::RTO
      "Returned to Origin"
    elsif closed? && state == Lr::SPLIT
      "Split"
    elsif closed? && state == Lr::CONSOLIDATED
      "Consolidated"
    elsif closed?
      "Closed at #{TranstechHelper.notify_date(get_last_closed_event.try(:occurred_at))} without delivery"
    else
      "At #{current_location}"
    end
  end

  def operational_reason_code
    return outsourced_lr.operational_reason_code if outsourced_lr.present? && outsourced_lr.is_a?(Lr)
    operational_reason = operational_reasons.last
    if operational_reason.present?
      if created? || pickup_recorded?
        event = (before_dispatch_events + [last_tracking_event]).compact.sort_by(&:occurred_at).last
      elsif dispatched? ||  state == Lr::REQUEST_RTO
        event = last_tracking_event
      elsif delivered?
        event = delivery_event
      end
      if event.present? && (operational_reason.try(:occurred_at).try(:to_datetime) >= event.try(:occurred_at).try(:to_datetime))
        ops_event = operational_reason.try(:event)
        res = ops_event.try(:description).split('-')
        operational_reason_des = " #{res[0]} : #{ ops_event.try(:event_location_facility).try(:name).presence || ops_event.event_location} on #{TranstechHelper.notify_date(ops_event.occurred_at)} (#{res[1]})"
      end
    end
  end

  def before_dispatch_events
    return @before_dispatch_events if @before_dispatch_events.present?
    @before_dispatch_events = events.where(event_type: [Event::PICKED, Event::SCHEDULE_PICKUP, Event::REQUEST_RTO]).all
    return @before_dispatch_events
  end

  def before_dispatch_status
    return outsourced_lr.before_dispatch_status if outsourced_lr.present? && outsourced_lr.respond_to?(:before_dispatch_status)
    has_picked_up = before_dispatch_events.detect{|e| e.event_type == Event::PICKED}.present?
    event = (before_dispatch_events + [last_tracking_event]).compact.sort_by(&:occurred_at).last
    if event.present?
      if event.event_type == Event::PICKED
        "Picked at #{TranstechHelper.notify_date(event.occurred_at)}"
      elsif event.event_type == Event::SCHEDULE_PICKUP
        "Pickup Scheduled at #{TranstechHelper.notify_date(event.occurred_at)}"
      elsif event.event_type == Event::REQUEST_RTO
        "Requested for RTO at #{TranstechHelper.notify_date(event.occurred_at)}"
      elsif event.event_type == Event::OUT_FOR_PICKUP
        "Out for Pickup from #{event.event_location_facility.try(:name).presence || event.event_location} on #{TranstechHelper.notify_date(event.occurred_at)}"
      elsif event.event_type == Event::PICKUP_ATTEMPT
        "Pickup Attempted on #{TranstechHelper.notify_date(event.occurred_at)}"
      else
        waiting_for_dispatch_status(has_picked_up)
      end
    else
      waiting_for_dispatch_status(has_picked_up)
    end
  end

  def waiting_for_dispatch_status(has_picked_up=false)
    return "Waiting for pickup" if draft?

    facility_str = nil
    if current_location_facility_id.present? && (consignor_address_id.present? && current_location_facility_id != consignor_address_id || has_picked_up)
      facility_str = current_location_facility.try(:name).presence || current_location_facility.try(:code).presence
    end
    facility_str.present? ? "Waiting for dispatch at #{facility_str}" : "Waiting for dispatch"
  end

  def can_cancel_secondary?
    (created? || pickup_recorded?) && booked_procurement_response.present?
  end

  def cancel_secondary(additional_text="", current_user_id=nil)
    return unless can_cancel_secondary?
    Lr.shipx_transaction do
      self.events.create!(creator_id: current_user_id.presence || updater_id,
                        event_type: Event::GENERAL,
                        event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::GENERAL).try(:id),
                        occurred_at: Time.current,
                        description: "Canceled outsourced consignment #{number} (#{outsourced_service_provider.try(:name)}) -- #{additional_text.presence}")
      secondary_transport_order.try(:destroy)
      procurement_request.try(:responses).size == 1 ? procurement_request.try(:destroy) : procurement_request.try(:reject_booked_response, nil, additional_text)
      xapian_mark_needs_index
    end
  end

  def loading_sheet_lr_contents
    contents.map{|lr_c| [lr_c.inventory_reference, lr_c.units]}
  end

  def update_invoice_number(attrs)
    i_attr = Hash.new
    lr_attr = Hash.new
    iv = attrs["invoice_number"].values.reject { |c| c.empty? }
    cv = attrs["consignment_value"].values.reject { |c| c.empty? }
    ida = attrs["invoice_date"].values.reject { |c| c.empty? }
    if iv.present? && cv.present? && ida.present?
      lr_attr["invoice_number"] = iv.join(", ")
      c_val = cv.map{|x| x.to_f}
      lr_attr["consignment_value"] = c_val.inject(0.0, :+)
      begin
        Lr.transaction do
          iv.each_with_index do |in_num,index|
            i_attr["invoice_number"] = in_num
            i_attr["invoice_value"] = cv[index]
            i_attr["invoice_date"] = Time.parse(ida[index])
            i_attr["added_by"] = "manual"
            self.consignment_invoice.new(i_attr)
          end
          self.update_attributes!(lr_attr)
        end
        true
      rescue 
        false
      end

    else
      false
    end
  end

  def invoice_customer_facility_change_is_required?(customer_facility_id)
    customer_facility_id.present? && self.invoice_to_facility_id != customer_facility_id
  end

  def get_update_invoice_customer_attrs
    attrs ={}
    attrs['customer_id'] = consignee_company_id.presence || shipper_id if consignee_company_id_changed? && to_pay?
    attrs['customer_id'] = consignor_company_id.presence || shipper_id  if consignor_company_id_changed? && is_prepaid_lr?
    attrs['customer_facility_id'] = self.invoice_to_facility_id if (consignor_address_id_changed? || consignee_address_id_changed?) && self.is_prepaid_or_to_pay_lr? && invoice_customer_facility_change_is_required?(invoice.customer_facility_id)
    attrs
  end

  def update_invoice_customer
    return if self.is_draft?
    return unless invoice_id.present?
    return if self&.invoice&.status == Invoice::SUBMITTED || self&.invoice&.status == Invoice::CLOSED
    attrs = get_update_invoice_customer_attrs
    invoice.update_attributes!(attrs) if attrs.present?
  end

  def actual_current_eta
    return nil if delivered? || canceled?
    @actual_current_eta ||= case
                            when current_eta.present? then current_eta
                            when outsourced_from_lr_id.present? then outsourced_from_lr.current_eta
                            when outsourced_lr.present? then outsourced_lr.current_eta
                            end
  end

  def actual_original_eta
    return nil if canceled?
    @actual_original_eta ||= case
                             when original_eta.present? then original_eta
                             when outsourced_from_lr_id.present? then outsourced_from_lr.original_eta
                             when outsourced_lr.present? then outsourced_lr.original_eta
                             end
  end

  def display_current_eta
    TranstechHelper.notify_date_without_time(actual_current_eta).presence || ""
  end

  def display_original_eta
    TranstechHelper.notify_date_without_time(actual_original_eta).presence || ""
  end

  def display_original_eta_with_time
    TranstechHelper.notify_date(actual_original_eta).presence || ""
  end

  def consignee_phone
    TranstechHelper.normalize_phone(read_attribute(:consignee_phone), false, read_attribute(:consignee_country_code))
  end

  def consignor_phone
    TranstechHelper.normalize_phone(read_attribute(:consignor_phone), false, read_attribute(:consigonor_country_code))
  end

  def primary_lr
    outsourced_from_lr_id.present? ? outsourced_from_lr : nil 
  end

  def update_last_event_at!
    Lr.transaction do
      set_last_event_at_if_required
      # Handle the validation
      if self.volume.present?
        allowed_max = BigDecimal("999999999.999")
        if self.volume > allowed_max
          errors.add(:volume, "exceeds the maximum allowed value of #{allowed_max.to_s('F')}")
          return false
        end
      end
      return if changed.blank?
      self.draft_lr = true if read_attribute(:number).blank?
      save!
    end
  end

  def valid_city?(city, state)
    city.present? && (state.blank? || City.find_by_name_and_state(city, state).present?)
  end

  def valid_state?(state)
    state.present? && State.get_state_name(state).present?
  end

  def record_change(attrs={})
    return true if attrs.blank?
    Lr.shipx_transaction do
      update_attributes!(attrs)
    end
  end

  def earliest_delivery_date
    return @earliest_delivery_date if @earliest_delivery_date.present?
    earliest_delivery_time = last_mile_parent_lr.earliest_delivery_date if last_mile_parent_lr.present?
    earliest_delivery_time = ([master_lr.ready_for_pickup_at,master_lr.dispatch_date].compact.min.presence || master_lr.created_at) unless earliest_delivery_time.present?
    @earliest_delivery_date = earliest_delivery_time.try(:to_date).presence || Date.today
    return @earliest_delivery_date
  end

  def hold_status_for(type=:display)
    hold_types = case type
                 when :dispatch then ConsignmentHold::DISPATCH_HOLD_TYPES
                 when :delivery then ConsignmentHold::DELIVERY_HOLD_TYPES
                 when :display then ConsignmentHold::DISPLAY_HOLD_TYPES
                 end
    #-- to fetch all the hold types created by the company.
    hold = get_first_hold_for(hold_types)
    hold.present? ? "On Hold (#{hold.hold_type})" : ""
  end

  def dispatch_hold_status
    return @dispatch_hold_status unless @dispatch_hold_status.nil?
    @dispatch_hold_status = hold_status_for(:dispatch)
  end

  def delivery_hold_status
    return @delivery_hold_status unless @delivery_hold_status.nil?
    @delivery_hold_status = hold_status_for(:delivery)
  end

  def display_hold_status
    return @display_hold_status unless @display_hold_status.nil?
    @display_hold_status = hold_status_for(:display)
  end

  def all_attachments
    (attachments_without_pod + all_pod_attachments).select(&:present?).uniq
  end

  def attachments_without_pod(additional_types = [])
    pod_types = [Attachment::POD_DOCUMENT_TYPE, Attachment::EPOD_DOCUMENT_TYPE] + additional_types
    attachments.where('document_type not in (?)', pod_types)
  end

  def pod_attachment_by_type(doc_type)
    attachments.find_by_document_type(doc_type)
  end

  def all_pod_attachments(additional_types = [])
    (pod_attachments(additional_types) +
    secondary_transport_order_pod_attachments.to_a +
    outsourced_from_lr.try(:pod_attachments,additional_types).to_a +
    last_mile_parent_lr.try(:pod_attachments, additional_types).to_a +
    outsourced_lr_last_mile_child_lr.try(:pod_attachments, additional_types).to_a +
    child_lrs_pod_attachments.to_a).compact.uniq
  end

  def pod_attachment(additional_types = [])
    return @pod_attachment if @pod_attachment_fetched && additional_types.blank?
    _attachment = pod_attachments(additional_types).last.presence ||
    secondary_transport_order_pod_attachments.try(:last).presence ||
    outsourced_from_lr.try(:pod_attachments, additional_types).try(:last).presence ||
    last_mile_parent_lr.try(:pod_attachments, additional_types).try(:last).presence ||
    outsourced_lr_last_mile_child_lr.try(:pod_attachments, additional_types).try(:last).presence ||
    child_lrs_pod_attachments.try(:last).presence
    if additional_types.blank?
      @pod_attachment_fetched = true
      @pod_attachment = _attachment
    end
    _attachment
  end

  def epod_attachment
    _attachment = epod_attachments.last.presence ||
      secondary_transport_order.try(:epod_attachments).try(:last).presence ||
      outsourced_from_lr.try(:epod_attachments).try(:last).presence ||
      last_mile_parent_lr.try(:epod_attachments).try(:last).presence ||
      outsourced_lr_last_mile_child_lr.try(:epod_attachments).try(:last).presence
    _attachment
  end

  def outsourced_lr_last_mile_child_lr
    outsourced_lr.try(:last_mile_child_lr) if outsourced_lr.present? && outsourced_lr.respond_to?(:last_mile_child_lr,true)
  end

  def pod_image_uri
    pod_attachment.try(:document).try(:url)
  end

  def pod_document_type
    pod_attachment.try(:document_type)
  end

  def pod_recorded_at
    pod_attachment.try(:created_at)
  end

  def dispatch_hold_release_date
    dispatch_hold_status.present? ? nil : pickup_expected_at
  end

  def tax_line_item_required?
     return false if invoice.try(:tax_exempt?)
     invoice_provided_service = invoice.try(:invoice_provided_service_option).try(:provided_service)
     invoice_provided_service.present? ?  invoice_provided_service.service_tax_exempt? ? false : true  : contract.present? ? contract.is_taxable? : !provided_service&.service_tax_exempt?
  end

  def can_record_location?
    confirmed? && !outsourced? && !delivered? && !closed? && manifest_lrs.where(status: ManifestLr::LOADED_STATUS_LIST).blank?
  end

  def record_location_for_lr(unloaded_at_facility, current_user, unload_time, temp=nil, _split=false)
    lr = self
    raise ShipxException.new("Cannot record location for the LR", self) unless can_record_location?
    ExtensionManager.call_extension(:validate_record_location_creation, lr.try(:participants), lr: lr, location: unloaded_at_facility)
    raise ShipxException.new(lr.errors.full_messages.join(','), self) if lr.errors.present?
    m = lr.last_active_manifest_record if lr.present? && lr.has_active_manifest?
    _split = _split && unloaded_at_facility.present? ? (unloaded_at_facility.try(:id) == consignee_address_id || unloaded_at_facility.try(:id) == consignee_address.try(:inventory_facility_id)) : _split
    Lr.transaction do
      if m.present?
        if _split
          m.unload_manifest_lr_on_split(lr, unloaded_at_facility.presence || consignee_address, unload_time, current_user)
        else
          m.unload_lrs([lr], unloaded_at_facility, current_user, true, nil, unload_time, nil, is_record_location=true)
        end
      else
        raise ShipxException.new('Unload at facility at is blank!') unless unloaded_at_facility.present?
        lr.update_attributes!(current_location_facility_id: unloaded_at_facility.try(&:id))
        lr.events.create!(creator_id: current_user.id,
                        event_location_facility_id: lr.current_location_facility.try(&:id),
                        event_type: Event::VEHICLE_REACHED,
                        event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::VEHICLE_REACHED).try(:id),
                        description: DESC_FOR_MANUALLY_UNLOADED_EVENT,
                        occurred_at: unload_time,
                        temperature: temp)
        lr.creation_of_reached_delivery_branch_event(current_user, unload_time, lr.current_location_facility) if lr&.current_location_facility_id == lr&.delivery_branch&.id
      end
    end
  end

   def creation_of_reached_delivery_branch_event(user, time, unloaded_at_facility)
      events.create!(creator_id: user.try(:id),
                      event_type: Event::REACHED_DELIVERY_BRANCH,
                      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::REACHED_DELIVERY_BRANCH).try(:id),
                      occurred_at: time.presence || Time.current,
                      event_location: unloaded_at_facility.try(:full_name),
                      description: "Unloaded at delivery branch #{unloaded_at_facility.try(:facility_name_and_code)}",
                      event_location_facility_id: unloaded_at_facility.try(:id))
  end

  def manually_unloaded_at_pickup_branch?
    return @manually_unloaded_at_pickup_branch if @manually_unloaded_at_pickup_branch_fetched
    @manually_unloaded_at_pickup_branch_fetched = true
    @manually_unloaded_at_pickup_branch = vehicle_reached_events.detect { |e| e.event_location_facility_id == self.serving_facility_at_origin_id &&
                                                                                e.description == DESC_FOR_MANUALLY_UNLOADED_EVENT }.present?
  end

  def hold_status_updatation(params)     
    all_params = clean_holds_params(params)
    Lr.transaction do
      lr = self
      lr.attributes = all_params[:lr]
      lr&.consignment_holds.each do |hold|
        if hold.marked_for_destruction?
          lr.events.create!(creator_id: current_user_id,
                            event_type: Event::RELEASED_FROM_HOLD,
                            event_master_record_id: EventMasterRecord.find_by(entity_type: lr.class.name, name: Event::RELEASED_FROM_HOLD)&.id,
                            # occurred_at: Time.zone.parse(params[hold&.hold_type]),
                            occurred_at: (params.dig(:hold, :hold_type).present? ? Time.zone.parse(params.dig(:hold, :hold_type)) : nil),
                            event_location_facility_id: current_location_facility_id,
                            description: [ConsignmentHold.release_event_description(hold.hold_type), hold.remarks, hold.reason ].reject(&:blank?).join(' - '))
        elsif hold.new_record?
          lr.events.create!(creator_id: current_user_id,
                            event_type: Event::HOLD,
                            event_master_record_id: EventMasterRecord.find_by(entity_type: lr.class.name, name: Event::HOLD)&.id,
                            # occurred_at: Time.zone.parse(params[hold&.hold_type]),
                            occurred_at: (params.dig(:hold, :hold_type).present? ? Time.zone.parse(params.dig(:hold, :hold_type)) : nil),
                            event_location_facility_id: current_location_facility_id,
                            description: [ConsignmentHold.hold_event_description(hold.hold_type), hold.remarks, hold.reason ].reject(&:blank?).join(' - '))
        end
      end
      lr.save!
    end
  end

  def clean_holds_params(params)
    
    params[:lr][:holds_attributes].values.each do |a|
      if a[:reason_code_id].blank? && a[:added] == "false"
         raise ShipxException.new("Reason field cant be blank !", self) 
      end
      if a[:added] == "false" && (ct_tasks.where(hold_id: a[:id]).where(status: Ct::Task::OPEN).present? || (outsourced_lr.present? && outsourced_lr&.ct_tasks.where(hold_id: a[:id]).where(status: Ct::Task::OPEN).present?))
        raise ShipxException.new("Please complete the task.", self)
      end
    end  

    all_attributes = params[:lr][:holds_attributes].values

    all_attributes.each do |a|
       params[a[:hold_type]] = a['date_and_time']
    end

    params[:lr][:holds_attributes].values.each do |a|
      a.delete(:date_and_time)
    end
    return params
  end

  def calculate_billable_weight(lr_attrs)
      return nil if lr_attrs[:lr_contents_attributes].blank?
      return nil unless lr_attrs[:lr_contents_attributes].values.first.include?('weight')

      weight_values = lr_attrs[:lr_contents_attributes].values.map{|a| a['weight']}.compact.reject(&:empty?)
      b_weight_values = lr_attrs[:lr_contents_attributes].values.map{|a| a['b_weight']}.compact.reject(&:empty?)
      return nil if weight_values.blank? && b_weight_values.blank? && lr_attrs['weight'].blank? && lr_attrs['volumetric_weight_input'].blank?
      if (lr_attrs[:weight].present? || lr_attrs[:volumetric_weight_input].present?) &&
         (weight_values.present? || b_weight_values.present?)
        errors.add(:base, 'Either header weight or in line weight accepted')
      elsif lr_attrs[:weight].blank? && lr_attrs[:volumetric_weight_input].blank? && (lr_attrs[:lr_contents_attributes].count != weight_values.count)
        errors.add(:base, 'Weight attributes mandatory for all the items entered')
      end
      if errors.count == 0
        lr_attrs[:lr_contents_attributes].each_with_index do |b,i|
          next unless lr_contents[i].respond_to?(:weight_input)
          lr_contents[i].weight_input = b.last['weight'].present? ? b.last['weight'].to_f : nil
          lr_contents[i].weight_measure = b.last['unit_weight_measure'].presence
          lr_contents[i].volumetric_weight_input = b.last['b_weight'].present? ? b.last['b_weight'].to_f : nil
          lr_contents[i].volumetric_weight_input_measure = b.last['unit_weight_measure'].presence
        end
      end
      #lr_attrs[:weight] = weight.sum.to_s
  end

  def document_types(current_company_id, ignore_status_check=false)
    _document_types = Attachment.document_types_for('Lr',current_company_id)
    unless ignore_status_check
      _document_types = _document_types.reject { |dt| [Attachment::POD_DOCUMENT_TYPE].include?(dt) } if (!delivered? && !rto?) || pod_attachment.present?
      _document_types = _document_types.reject { |dt| [Attachment::EPOD_DOCUMENT_TYPE].include?(dt) } if (!delivered? && !rto?) || epod_attachment.present?
      _document_types = _document_types.reject { |dt| [Attachment::POD_DOCUMENT_BACKSIDE].include?(dt) } if !delivered? && !rto?
    end

    if request.present?
      additional_types = Documentation.get_form_numbers_for(request.documentation_ids)
      _document_types += additional_types if additional_types.present?
    end

    _document_types
  end


  def record_out_for_pickup_event(attrs)
    return true if attrs.blank?
    Lr.transaction do
      self.events.create!(creator_id: attrs[:creator_id], event_type: Event::OUT_FOR_PICKUP, event_location_facility_id: attrs[:event_location_facility_id],
                          event_location: attrs[:event_location], reported_by: attrs[:reported_by], description: attrs[:description].presence || 'Out for pickup',
                          event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::OUT_FOR_PICKUP).try(:id),
                          occurred_at: attrs[:occurred_at].presence || Time.current)
    end
  end

  def can_be_record_out_for_delivery_event!(dispatch_location_id)
    dispatch_location_id.present? &&
    serving_facility_at_origin_id != serving_facility_at_destination_id &&
    dispatch_location_id == serving_facility_at_destination_id &&
    active_delivery_manifest.present?
  end

  def record_out_for_delivery_event(attrs)
    return true if attrs.blank?
    current_user = get_current_user
    attrs[:reported_by] ||= current_user.try(:name)
    Lr.transaction do
      self.events.create!(creator_id: attrs[:creator_id].presence || current_user_id, event_type: Event::OUT_FOR_DELIVERY, event_location_facility_id: attrs[:event_location_facility_id],
                          event_location: attrs[:event_location], reported_by: attrs[:reported_by], description: 'Out for delivery',
                          event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::OUT_FOR_DELIVERY).try(:id),
                          occurred_at: attrs[:occurred_at].presence || Time.current)
    end
  end

  def lr_date
    master_lr.ready_for_pickup_at
  end

  def weight_utilized
    weight_in_tonnes.to_f
  end

  def chargable_weight_utilized
    chargable_weight_in_tonnes.to_f
  end

  def volume_utilized
    volume_in_cft.to_f
  end

  def weight_capacity
    truck_category.try(:max_weight).to_f
  end

  def volume_capacity
    truck_category.try(:volume_limit).to_f
  end

  def utilization_lane_id
    service_lane_id
  end

  def populate_transport_order_extensions!(last_event)
    return unless last_event.present?
    last_event_type = last_event.try(:event_type)
    last_event_description = Event.tracking_event_description(last_event)
    if transport_order_extension.present?
      transport_order_extension.update_attributes!(last_event_type: last_event_type, last_event_description: last_event_description) if !((transport_order_extension.try(:last_event_type) == last_event_type) && (transport_order_extension.try(:last_event_description) == last_event_description))
    else
      self.create_transport_order_extension!(last_event_type: last_event_type, last_event_description: last_event_description)
    end
  end

  def direct_procured?
    challan.present? &&
      (challan.is_a?(Challan) ||
        !challan.outsourced_lr?)
  end

  def temperature_controlled?
    return @temperature_controlled unless @temperature_controlled.nil?
    @temperature_controlled = contents.detect { |lrc| lrc.temperature_controlled? }.present?
  end

  def temperature_required
    return "Y" if temperature_controlled?
  end

  def delivery_temperature
    delivery_event.present? && delivery_event.temperature
  end

  def delivery_event
    @delivery_event ||= events.detect { |e| e.event_type == Event::DELIVERED }
  end

  def add_attachement(attrs, current_user_id=nil)
    document_type, file = attrs[:attachment_type], attrs[:file]
    attrs['replace'] = ['y','yes','true'].include?(attrs['replace'].to_s.downcase)
    verification_attempted = pod_verification_attempts.try(:to_i) > 0 #self.manifests.last.present? && self.manifests.last.delivery? && self.manifests.last.pod_verification_tries > 0
    current_user = current_user_id.present? ?  User.find_by_id(current_user_id) : nil
    Lr.transaction do
      begin
        self.lock!
      rescue => e
        Rails.logger.error("Lock failed for Lr ##{self.id}: #{e.message}")
        raise APIError.new(message: "Lock failed for Lr ##{self.id}: #{e.message}", status: APIError::SystemError, code: APIError::UNKNOWN_ERROR_CODE)
      end

      self.attachments.where(document_type: document_type).map(&:destroy) if attrs['replace'] && [Attachment::POD_DOCUMENT_TYPE, Attachment::EPOD_DOCUMENT_TYPE].include?(document_type)
      attachment = self.attachments.new(document_type: document_type, verification_attempted: verification_attempted)

      #"Caught exception in api! #<Paperclip::AdapterRegistry::NoHandlerError: No handler found" 
      #for resolving this issue added below solution
      if file.class == String
        open(file) do |file_data|
          # Create a temporary file
          tempfile = Tempfile.new(["file", File.extname(file)]) # Use the extension from the URL
          tempfile.binmode
          tempfile.write(file_data.read)
          tempfile.rewind

          # Now assign the tempfile to the Paperclip attachment
          attachment.document = tempfile
        end
      else
        attachment.document = file
      end

      attachment.assign_attributes(is_verified: true, verified_by: attrs[:reported_by].presence || current_user.try(:name)) if attrs[:is_verified].present? && ['y', 'true', 'yes'].include?(attrs[:is_verified].to_s.downcase)

      begin
        attachment.save!
      rescue => e
        Rails.logger.error("Attachment save failed: #{e.message}")
        raise APIError.new(message: "Attachment save failed: #{e.message}", status: APIError::SystemError, code: APIError::UNKNOWN_ERROR_CODE)
      end

      if self.delivered?
        facility = consignee_address.presence || serving_facility_at_destination.presence
        if document_type == Attachment::EPOD_DOCUMENT_TYPE && !epod_received?
          record_pod_event!(facility, current_user_id, Time.now,'EPOD Copy Received', Event::EPOD_COPY_RECEIVED, false, {reported_by: attrs[:reported_by].presence, description: attrs[:description].presence || "Verified through API"})
        elsif document_type == Attachment::POD_DOCUMENT_TYPE && !pod_received?
          record_pod_event!(facility, current_user_id, Time.now,'Scanned POD Copy Received', Event::POD_COPY_RECEIVED, false, {reported_by: attrs[:reported_by].presence, description: attrs[:description].presence || "Verified through API"})
        end
        if attrs[:is_verified_event_required].present? && ['y', 'true', 'yes'].include?(attrs[:is_verified_event_required].to_s.downcase) && !epod_verified?
          create_general_event({reported_by: attrs[:reported_by], location_type: 'event_facility', event_location_facility_id: facility.try(:id), event_location: facility.try(:name), description: attrs[:description].presence || "Verified through API"}, Event::EPOD_COPY_VERIFIED)
        end
      end
    end
  end

  def tracking_url
    if outsourced?
      outsourced_service_provider.try(:get_tracking_url, {:lr => number}) unless outsourced_lr_pending?
    else
      service_provider.try(:get_tracking_url, {:lr => number})
    end
  end

  def show_revised_eta?
    actual_current_eta.present? && actual_original_eta.present? &&
      actual_current_eta > actual_original_eta
  end

  def left_origin?
    ![CREATED, PICKUP_RECORDED].include?(state) ||
      current_location_facility_id.blank? ||
      (consignor_address_id.present? && consignor_address_id != current_location_facility_id) ||
      (consignor_address_id.blank? &&
        (last_known_transit_point_id.present? ? last_known_transit_point_id != current_location_facility_id : manifest_lrs.present?)) ||
      manually_unloaded_at_pickup_branch?
  end

  def product_name
    lr_contents.first.try(:product_name).to_s
  end

  def last_five_events(user=nil)
    all_events(user, false).reject{|e| e.id.nil? }.last(5).try(:reverse) || []
  end

  def can_dispatch_from_city?
    consignor_address.blank?
  end

  def default_event_city(event_type)
    "#{consignor_city}, #{consignor_state}" if event_type == Event::DISPATCHED
  end

  def delivery_ba
    sec_tro_or_last_delivery_lane_manifest.try(:service_provider)
  end

  def delivery_seal_number
    sec_tro_or_last_delivery_lane_manifest.try(:seal_number)
  end

  def last_delivery_lane_manifest
    manifests.eager_load(:lane).where('coordinate_pairs.is_delivery_lane = ?', true).last
  end

  def sec_tro_or_last_delivery_lane_manifest
   sec_tro = challan.presence || manifests&.last&.challan.presence || last_delivery_lane_manifest.try(:challan).presence || self
   sec_tro.is_a?(VehicleOrder) && sec_tro.secondary_transport_orders.last.presence || sec_tro
  end

  def get_last_event_type
    self.try(:transport_order_extension).try(:last_event_type)
  end

  def get_last_event_description
    get_last_event_type == Event::IN_TRANSIT && self.last_event.description.present? ? self.last_event.description.presence : self.try(:transport_order_extension).try(:last_event_description)
  end

  def last_event
    self.try(:events).sort_by(&:occurred_at).try(:last)
  end

  def get_last_intransit_location(current_company)
    self.last_event.try(:location, current_company)
  end

  def last_intransit_event
    self.try(:events).sort_by(&:occurred_at).try(:reverse).detect{|e| e.event_type == Event::IN_TRANSIT && e.lat.present? && e.lng.present?}
  end

  def last_dispatch_event
    self.events.detect { |e| e.event_type == Event::DISPATCHED }
  end

  def last_tracked_latlng_location
    lat, lng, address, occurred_at =[nil, nil, nil, nil]
    if (last_mile_lr = self.try(:last_mile_child_lr)).present? && last_mile_lr.try(:consignor_address).present? && last_mile_lr.try(:consignor_address).try(:lat).present?
      lat, lng, address, occurred_at = [last_mile_lr.try(:consignor_address).try(:lat), last_mile_lr.try(:consignor_address).try(:lng),
                            last_mile_lr.try(:consignor_address).try(:full_name), last_mile_lr.try(:ready_for_pickup_at)]  
    else
      if self.last_intransit_event.present? && self.last_intransit_event.try(:lat).present? && self.last_intransit_event.try(:lng).present?
        lat, lng, address, occurred_at = [self.last_intransit_event.try(:lat), self.last_intransit_event.try(:lng), self.last_intransit_event.try(:location), self.last_intransit_event.try(:occurred_at)]
      elsif self.last_dispatch_event.present? && self.last_dispatch_event.try(:event_location_facility).present?
        lat, lng, address, occurred_at = [self.last_dispatch_event.try(:event_location_facility).try(:lat), self.last_dispatch_event.try(:event_location_facility).try(:lng),
                            self.last_dispatch_event.try(:location), self.last_dispatch_event.try(:occurred_at)]
      end
    end
    [lat, lng, address, occurred_at]
  end

  def get_last_intransit_date_time
    self.last_event.try(:occurred_at)
  end

  ### Please add rub1.9 methods above this
  ### Please add ruby2 methods below this to avoid merge conflicts

  def update_transport_order_extension_table
    toe = self.try(:transport_order_extension)
    toe.update_attributes!(:draft => false)
  end

  def create_consolidate_event(do_numbers)
    self.events.create!(creator_id: self.updater_id,
                        event_type: Event::GENERAL,
                        event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::GENERAL).try(:id),
                        occurred_at: Time.current,
                        description: "Delivery order # #{do_numbers.join(', ')} (s) added to consignment")
  end

  def create_confirm_event
    self.events.create!(creator_id: current_user_id,
                       event_type: Event::CONFIRMED,
                       event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::CONFIRMED).try(:id),
                       occurred_at: Time.current,
                       description: "Consignment Confirmed")
  end

  def get_consignor_detail
    "#{consignor_company_name.presence || consignor_company.try(:name)} : " + "#{consignor_city}" + ", " + "#{consignor_state}" + ", " + "#{consignor_pin}"
  end

  def get_consignee_detail
    "#{consignee_company_name.presence || consignee_company.try(:name)} : " + "#{consignee_city}" + ", " + "#{consignee_state}" + ", " + "#{consignee_pin}"
  end

  def delivery_order_numbers
    consignment_invoice.map(&:delivery_order_number).join(', ')
  end

  def pickable_units
    consignment_invoice.map(&:pickable_units).compact.sum
  end

  def auto_generate_lr_number_for(company)
    (company.present? && company.allow_draft_consignment?) ? false : true
  end

  def draft_split_lr_creation(delivery_orders,consolidate = false)
    lr_attrs = self.attributes.except('invoice_number', 'number', 'created_at', 'updated_at', 'extn_attrs', 'id').merge(:draft_lr => true)
    lr_attrs = lr_attrs.except('weight') unless self.weight_updated_manually?
    lr_attrs = lr_attrs.except('volume') unless self.transport_order_extension.try(:volume_updated_manually?)
    new_draft_lr = Lr.new(lr_attrs)
    new_draft_lr.creator_id = self.creator_id
    new_draft_lr.build_transport_order_extension(:consolidate => consolidate, :draft => true, :multi_invoice => true, consignment_type: consignment_type)
    move_special_services(new_draft_lr)
    move_lr_contents(new_draft_lr, delivery_orders)
    if new_draft_lr.creator_id != self.creator_id
      new_draft_lr.update_attributes(creator_id: self.creator_id)
      _event = new_draft_lr.events.find_by_event_type(Event::CREATED)
      _event.update_attributes(creator_id: self.creator_id) if _event.present?
    end
    return new_draft_lr
  end

  def move_lr_contents(new_lr, content_ids)
    Lr.transaction do
      _additional_refs = {}
      content_ids.each do |c|
        content = self.lr_contents.where(id: c).try(:first)
	new_lc = new_lr.lr_contents.new(content.attributes.except('id','lr_id'))
        ci = ConsignmentInvoice.where(:lr_id => self.id, :delivery_order_number => content.delivery_order_number)
        if ci.present?
          deletable_ci_ids = Array.new
          ci.each do |each_ci|
            deletable_ci_ids << each_ci.try(:id)
            new_ci = new_lr.consignment_invoice.new(each_ci.attributes.except('lr_id', 'id').merge(:skip_lr_invoice_update => 'true'))
            if each_ci.additional_ref.present?
              old_additional_ref = each_ci.additional_ref
              _additional_ref = new_ci.build_additional_ref_for_company
              _additional_ref.data = old_additional_ref.data if _additional_ref.present?
            end
            #_additional_refs[new_ci] = each_ci.additional_ref if each_ci.additional_ref.present?
          end
          ConsignmentInvoice.find(deletable_ci_ids.compact).map(&:destroy)
        end
        if content.additional_ref.present?
          old_c_additional_ref = content.additional_ref
          _o_additional_ref = new_lc.build_additional_ref_for_company
          _o_additional_ref.data = old_c_additional_ref.data if _o_additional_ref.present?
        end
        content.delete
      end
      self.skip_duplicate_invoice_check = true
      self.update_invoice_number!
      new_lr.save!
      new_lr.reload
      new_lr.skip_duplicate_invoice_check = true
#      _additional_refs.map{|k,v| v.update_attributes(additional_referenceable_id: k.id)} if _additional_refs.present?
      new_lr.update_invoice_number!
    end
  end

  def move_special_services(new_lr)
    special_services.each do |ss|
      new_lr.special_service_lines.build(special_service_id: ss.id) if ss.present? # lr import to extension calls this method without saved value
    end
  end

  def trip_ton_kilometer_for(total_weight_in_tonnes, kilometer=1)
    return 0.000 unless total_weight_in_tonnes.to_f != 0.0 &&
                          kilometer.to_f != 0.0 &&
                          chargable_weight_in_tonnes != 0.0000
    (chargable_weight_in_tonnes * kilometer * 100 / total_weight_in_tonnes ).round(3)
  end

  def actual_chargeable_weight_in_tonnes
    chargable_weight_in_tonnes.to_f
  end

  def actual_chargeable_weight_in_kgs
    chargable_weight_in_kgs.to_f
  end

  def actual_chargeable_weight_in_lbs
    chargable_weight_in_lbs.to_f
  end

  def extended_validation_on_create
    ExtensionManager.call_extension(:validate_lr_on_create, participants, lr: self, user: get_current_user)
  end

  def extended_validation_on_update
    ExtensionManager.call_extension(:validate_lr_on_update, participants, lr: self, user: get_current_user)
  end

  def last_manifest_challan
    @last_manifest_challan ||= manifests.last.try(:challan)
  end

  def notification_driver
    driver1.presence || last_manifest_challan.try(:driver1)
  end

  def notification_vehicle_number
     vehicle_number_display.presence || last_manifest_challan.try(:pickup_vehicle_number)
  end

  def self.check_if_draft_lr(attr)
    return (attr == nil) ? true : ([true, '','Y', 'Yes'].include? attr) ? true : false
  end

  def create_assign_invoice_event(ci_attrs)
    # self.events.create!(creator_id: self.updater_id,
    #                     updater_id: self.updater_id,
    #                     event_type: Event::GENERAL,
    #                     event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::GENERAL).try(:id),
    #                     occurred_at: Time.current,
    #                     description: "Invoice Number Updated")
  end

  def self.formatted_date2(date=Time.current, with_time=false)
    if date.present?
      if date.is_a?(String)
        date
      else
        date = date.in_time_zone if date.is_a?(DateTime) || date.is_a?(Time)
        with_time ? date.strftime('%d-%b-%Y %I:%M %p') : date.strftime('%d-%b-%Y')
      end
    end
  end

  def display_invoice_number
    d_str = ""
    ci = self.consignment_invoice
    ci.each do |i|
      d_str = d_str + "#{i.invoice_number}" + ", " + "#{Lr.formatted_date2(i.invoice_date, false)}" + "; " if i.invoice_number.present?
    end
    return d_str
  end

  def ci_updations(attrs, current_user=nil)
    Lr.transaction do
      @consignment = self
      ci_attrs = attrs.except(:ref1, :ref2)

      old_values = {}
      @consignment.consignment_invoice.each_with_index do |ci, index|
        value_hash = Hash.new
        value_hash["eway_bill_status"]             = ci.eway_bill_status
        value_hash["eway_bill_number"]             = ci.eway_bill_number
        value_hash["invoice_date"]                 = ci.invoice_date
        value_hash["invoice_number"]               = ci.invoice_number
        value_hash["invoice_value"]                = ci.invoice_value
        value_hash["consolidate_eway_bill_number"] = ci.consolidate_eway_bill_number
        value_hash["eway_bill_expiry_date"]        = ci.eway_bill_expiry_date
        value_hash['additional_ref_data']          = ci.additional_ref_with_config.present? && ci.additional_ref.try(:data).present? ? ci.additional_ref.data : nil
        value_hash["ewb_owner_name"]               = ci.ewb_owner_name
        value_hash["ewb_owner_id"]                 = ci.ewb_owner_id
        old_values[index.to_s] = value_hash
      end

      if ci_attrs.present?
        @consignment.consignment_invoice.destroy_all
        ci_attrs.each do |ci_k, ci_v|
          ci_v.each do |k, valu|
            delivery_order_number = ci_k.include?(DELIVERY_ORDER_DUMMY_NUMBER_TEXT) || ci_k.include?(DELIVERY_ORDER_NEW_NUMBER_TEXT)  ? nil : ci_k
            added_by = ci_k.include?(DELIVERY_ORDER_NEW_NUMBER_TEXT) ? "manual" : valu["added_by"]

            eway_status = if old_values[k].nil?
                            EwayApi::EWAY_REQ_VERIFICATION_PENDING
                          elsif old_values[k]["invoice_number"] != valu["invoice_number"] || old_values[k]["invoice_value"].to_f != valu["invoice_value"].to_f ||
                                 old_values[k]["eway_bill_number"] != valu["eway_bill_number"] || old_values[k]["invoice_date"] != valu["invoice_date"]
                            EwayApi::EWAY_REQ_VERIFICATION_PENDING
                          else
                            valu["eway_bill_status"]
                          end
            valu["eway_bill_status"]        = eway_status
            valu["skip_ewb_hold_removal"]   = true

            if eway_status != EwayApi::EWAY_REQ_VERIFICATION_PENDING
              valu["ewb_owner_name"]        = old_values[k]["ewb_owner_name"]
              valu["ewb_owner_id"]          = old_values[k]["ewb_owner_id"]
            end

            ci = @consignment.consignment_invoice.create!(valu.merge(:delivery_order_number => delivery_order_number,:added_by => added_by, :shipper_id => @consignment.shipper_id))

            if ci.additional_ref_with_config.present? && old_values[k].present? && old_values[k]['additional_ref_data'].present?
              additional_ref = ci.additional_ref
              additional_ref = ci.build_additional_ref_for_company unless additional_ref.present?
              additional_ref.data = old_values[k]['additional_ref_data']
              additional_ref.current_user_id = current_user.try(:id)
              additional_ref.save if additional_ref.data.present?
            end
          end
        end
        @consignment.consignment_invoice.map{|ci| ci.auto_remove_eway_holds }
        @consignment.assign_attributes(:ref1 => attrs[:ref1], :ref2 => attrs[:ref2])
        @consignment.update_invoice_number!
      else
        @consignment.update_attributes!(:ref1 => attrs[:ref1], :ref2 => attrs[:ref2])
      end
    end
  end

  def ci_updation_for_do_number(ci_attrs)
    Lr.shipx_transaction do
      ci_attrs.each do |do_number, values|
        values.each do |index, input|
          raise ShipxException.new("Invalid/blank delivery order number", self) if input['delivery_order_number'].to_s.blank?
          next if input['delivery_order_number'].to_s == do_number.to_s
          raise ShipxException.new("Duplicate Delivery Order number", self) if ConsignmentInvoice.check_duplicate_do_entry(self.shipper_id, input['delivery_order_number'])
          ci = self.consignment_invoice.where(delivery_order_number: do_number).all
          raise ShipxException.new("Invalid inputs", self) if ci.blank?
          cc = self.lr_contents.where(delivery_order_number: do_number).all
          ci.each{ |invoice| invoice.update_attributes!(delivery_order_number: input['delivery_order_number']) }
          cc.each{ |content| content.update_attributes!(delivery_order_number: input['delivery_order_number']) } if cc.present?
        end
      end
      self.create_attributes_modified_event!("Delivery Order Number is modified").save!
      true
    end
  end 

  def confirm_lr_transaction(attrs)
    Lr.transaction do
      @consignment = self
      raise ShipxException.new('At least one item must be present', self) if @consignment.number_of_packages.zero?
      raise ShipxException.new('Service option mandatory for LR confirmation', self) if attrs['provided_service_option_id'].blank?
      @consignment.assign_attributes(:secondary_service_provider_id => attrs['service_provider_id'], :provided_service_option_id => attrs['provided_service_option_id'], :draft_lr => true, :should_generate_lr_number => (attrs['auto_generate_lr_number'] == '0') ? true : false, :truck_category_id => attrs['truck_category_id'].present? ? attrs['truck_category_id'].try(:to_i) : @consignment.try(:truck_category_id), :notes => attrs['notes'], :ready_for_pickup_at => attrs['ready_for_pickup_at'].present? ? Time.zone.parse(attrs['ready_for_pickup_at']) : nil)
      if @consignment.outsourced?
        @consignment.update_attributes!(:should_generate_lr_number => true, :draft_lr => true)
        @consignment.vehicle_and_outsourced_lr_creation!(attrs)
      else
        @consignment.update_attributes!(:provided_service_option_id => attrs['provided_service_option_id'], :number => (attrs['auto_generate_lr_number'] == '1') ? attrs['number'] : nil, :should_generate_lr_number => (attrs['auto_generate_lr_number'] == '0') ? true : @consignment.should_generate_lr_number, :draft_lr => false)
      end
      if attrs['permit_hold'] == '1' || attrs['material_hold'] == '1' || attrs['dacc_hold'] == '1' || attrs['cod_hold'] == '1' || attrs['to_pay_hold'] == '1'
        hold_attrs = []
        hold_attrs << {'hold_type'=>ConsignmentHold::HOLD_ON_PERMITS, 'remarks'=>'Permit Hold from confirm LR section'} if attrs['permit_hold'] == '1'
        hold_attrs << {'hold_type'=>ConsignmentHold::HOLD_ON_MATERIAL, 'remarks'=>'Material Hold from confirm LR section'} if attrs['material_hold'] == '1'
        hold_attrs << {'hold_type'=>ConsignmentHold::HOLD_ON_DACC, 'remarks'=>'DACC Hold from confirm LR section'} if attrs['dacc_hold'] == '1'
        hold_attrs << {'hold_type'=>ConsignmentHold::COD_HOLD, 'remarks'=>'COD Hold from confirm LR section'} if attrs['cod_hold'] == '1'
        hold_attrs << {'hold_type'=>ConsignmentHold::TO_PAY_HOLD, 'remarks'=>'TO PAY Hold from confirm LR section'} if attrs['to_pay_hold'] == '1'
        hold_attrs.each do |hold_attr|
          @consignment.add_hold_status!(hold_attr)
        end
      end
      @consignment.confirm_lr_common_transaction
    end
  end

  def confirm_lr_common_transaction
    Lr.transaction do
      update_draft_status_of_toe
      if read_attribute(:number).present?
        assign_service_lane_offline if confirmed?
        self.automatic_charge_computation_required!
        if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
          Rails.logger.info("lr---DeleteRecomputeChargesWorker---")
          DeleteRecomputeChargesWorker.perform_in(10.seconds, self.class.name, self.id)
          Rails.logger.info("lr---delete_and_recompute_charges---")
        else
          self.send_later(:delete_and_recompute_charges)
        end
        create_confirm_event
      end
    end
  end

  def confirm_lr_new_transaction(attrs, manifest = nil)
    Lr.transaction do
      self.extn_attrs = nil
      @consignment = self
      number_of_units = attrs['lr_contents_attributes'].present? ? attrs['lr_contents_attributes'].values.sum{|l| l['units'].to_i} : @consignment.number_of_packages
      raise ShipxException.new('At least one item must be present', self) if number_of_units.zero?
      raise ShipxException.new('Service option mandatory for LR confirmation', self) if attrs['provided_service_option_id'].blank?
      attrs = attrs.except('volumetric_weight_input', 'volumetric_weight_input_measure') if attrs['weight'].present? && attrs['volumetric_weight_input'].present? && attrs['weight'].to_f >= attrs['volumetric_weight_input'].to_f
      is_ftl = attrs[:provided_service_option_id].present? ? ProvidedServiceOption.find_by_id(attrs[:provided_service_option_id]).try(:is_full_load_service?) : @consignment.is_full_load?
      attrs = attrs.except('truck_category_id', 'vehicle_number') unless is_ftl
      attrs = attrs.with_indifferent_access
      if attrs["holds_attributes"].present?
        attrs["holds_attributes"].values.map{|k| k["remarks"] = k["hold_type"] + " from confirm LR section" if k["remarks"].blank?};clean_holds_params({lr: attrs})
      end
      attrs["weight_updated_manually"] = true if self.weight.to_f != attrs["weight"].to_f
      @consignment.assign_attributes({provided_service_option_id: attrs['provided_service_option_id'], truck_category_id: attrs['truck_category_id'], draft_lr: true})
      raise ShipxException.new('Please select Service Provider', self) if @consignment.outsourced? && attrs['secondary_service_provider_id'].blank?
      if @consignment.outsourced? && manifest.try(:can_create_outsourced_lr_with_secondary?)
        self_attrs =  @consignment.outsourced? ? attrs.merge({should_generate_lr_number: true, number: nil, draft_lr: false}) : attrs['number'].present? ? 
                    attrs.merge({should_generate_lr_number: false, draft_lr: false}) : attrs.merge({should_generate_lr_number: true, draft_lr: false})
      else
        self_attrs =  @consignment.outsourced? ? attrs.merge({should_generate_lr_number: true, number: nil, draft_lr: true}) : attrs['number'].present? ? 
                    attrs.merge({should_generate_lr_number: false, draft_lr: false}) : attrs.merge({should_generate_lr_number: true, draft_lr: false})
        self_attrs = attrs.merge({serving_facility_at_destination_id: nil}) if can_make_delivery_branch_id_as_nil?(self_attrs)
      end
      raise ShipxException.new("#{@consignment.errors.full_messages.safe_join_for_html}", self) unless @consignment.update_attributes(self_attrs)
      @consignment.vehicle_and_outsourced_lr_creation_new!(attrs) if @consignment.outsourced?
      @consignment.confirm_lr_common_transaction if @consignment.is_draft?
      @consignment.close_pickup_request_only
    end
  end

  def async_confirm_lr_new(params, user_id)
    Rails.logger.info("[ASYNC LR CONFIRMATION] Started for consignment_id: #{self.id}, user_id: #{user_id}, params: #{params}")

    user = User.find(user_id)
    lr_params = params['lr']
    toe_params = params["toe"]
    delivery_appointment = params[:delivery_appointment]

    TransportOrder.transaction do
      begin
        Rails.logger.info("[ASYNC LR CONFIRMATION] Confirming LR for consignment_id: #{self.id}")
        self.confirm_lr_new_transaction(lr_params)
        Rails.logger.info("[ASYNC LR CONFIRMATION] Running unload checkboxes for consignment_id: #{self.id}")
        # check_box_based_lr_unload # this method written in the controller we move this to model because we run through using dj
        self.perform_unload_check(params, user)

        if delivery_appointment.present?
          date, slot = delivery_appointment[:slot].split(',')
          Rails.logger.info("[ASYNC LR CONFIRMATION] Updating delivery slot for consignment_id: #{self.id}, date: #{date}, slot_id: #{slot}")
          self.reload.update_delivery_slot!(appointment_slot_date: date.to_date, appointment_slot_id: slot.to_i) if date.present? && slot.present?
        end

        if toe_params.present?
          Rails.logger.info("[ASYNC LR CONFIRMATION] Updating transport order extension for consignment_id: #{self.id}")
          self.create_or_update_transport_order_extension!(toe_params)
        end

        Rails.logger.info("[ASYNC LR CONFIRMATION] Successfully completed for consignment_id: #{self.id}")
      rescue => e
        Rails.logger.error("[ASYNC LR CONFIRMATION] Failed for consignment_id: #{self.id} with error: #{e.message}")
        self.procurement_request&.destroy
        raise e
      end
    end
  end


  def perform_unload_check(params, user)
    pickup_manifest = confirmed? ? active_pickup_manifest : nil
    return unless pickup_manifest

    if params[:can_unload] == "true"
      pickup_manifest.unload_lrs([self], pickup_manifest.final_destination_facility, user)
    end

    if (pickup_manifest.is_out_for_pickup? && params[:can_unload] == "true") || params.dig(:lr, :loading_finished_at).present?
      pickup_time = params.dig(:lr, :loading_finished_at).presence &&
                    Time.zone.parse(params[:lr][:loading_finished_at]) || (Time.current - 1.minute)
      record_pickup_and_save(user, loading_finished_at: pickup_time)
    end
  end

  def close_pickup_request_only
    return unless quote.present? && quote.is_a?(Quote) && quote.respond_to?(:pickup_request_only?) && quote.pickup_request_only? && !self.draft_lr

    quote.update_attributes!(:status => Request::CLOSED)
    quote_service_provider_response.close! if quote_service_provider_response.present?

    quote.events.build(:occurred_at => Time.current,
                    :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name('Request', Event::CLOSED).try(:id),
                    :event_type  =>  Event::CLOSED)
  end

  def can_make_delivery_branch_id_as_nil?(self_attrs = nil)
    quote.present? && quote.is_a?(Quote) && quote.respond_to?(:pickup_request_only?) && quote.pickup_request_only? && is_draft?
  end

  def vehicle_and_outsourced_lr_creation_new!(attrs)
    Lr.transaction do
      if (attrs['vehicle_number'].present? && truck_category_id.present?)
        validate_for_import(attrs['vehicle_number'])
        v = Vehicle.find_by_registration_number(attrs['vehicle_number'])
        vehicle = v.present? ? v : Vehicle.create!(registration_number: attrs['vehicle_number'], truck_category_id: truck_category_id)
        self.vehicle_id = vehicle.try(&:id)
      end
      self.consignor_address_id = attrs[:consignor_address_id] if self.consignor_address_id.blank?
      save!
      if outsourced?
        pr = get_or_build_procurement(creator || service_provider.primary_user, create_responses=false)
        create_secondary!(secondary_service_provider_id, attrs['number'], attrs['should_generate_lr_number'] == "true", pr.try(:requester))
      end
    end
  end

  def active_manifests
    @active_manifests ||= active_manifest_lrs&.map(&:manifest)
  end

  def active_pickup_manifest
    active_manifests&.compact&.select(&:pickup?)&.last
  end

  def active_delivery_manifest
    active_manifests&.compact&.select(&:delivery?)&.last
  end

  def active_manifest
    active_manifests&.last
  end

  def active_manifest_lrs(bulk_unload=nil)
    if bulk_unload.present?
      @active_manifest_lrs ||= manifest_lrs.reject { |lr| ManifestLr::UNLOADED_STATUS_LIST.include?(lr.status) }
    else
      @active_manifest_lrs ||= manifest_lrs.where('status not in (?)', ManifestLr::UNLOADED_STATUS_LIST).includes(manifest: [:lane]).all
    end
  end

  def active_manifest_lrs_loaded
    has_loaded_lrs = manifest_lrs.includes(:sub_manifest).
                      where(status: [ManifestLr::STATUS_BEING_LOADED, ManifestLr::STATUS_LOADED])
  end

  def has_non_dispatched_manifest?
    active_manifests&.compact&.detect{ |m| !m.dispatched? }.present?
  end

  def valid_attributes_event_description
    changed_attrs = (self.changes.map{|k,v| k if v.detect(&:present?)}.compact + (self.lr_contents.present? ? self.lr_contents.map{|lc| lc.changes.map{|k,v| k if v.detect(&:present?)}.compact }.sum.uniq : [])).compact.uniq
    changed_attrs = changed_attrs - ['invoice_number'] if self.is_draft? && self.changes["invoice_number"].try(:first) == nil
    consignor_attrs    = ['consignor_company_name', 'consignor_address_line1', 'consignor_address_line2', 'consignor_address_line3', 'consignor_city', 'consignor_state', 'consignor_pin'].select{ |ch| changed_attrs.include?(ch) }
    consignee_attrs    = ['consignee_company_name', 'consignee_address_line1', 'consignee_address_line2', 'consignee_address_line3', 'consignee_city', 'consignee_state', 'consignee_pin'].select{ |ch| changed_attrs.include?(ch) }
    name_mention_attrs = ['weight', 'weight_measure', 'volumetric_weight_input', 'volumetric_weight_input_measure', 'units', 'unit_type','ref1','ref2','invoice_number'].select{ |ch| changed_attrs.include?(ch) }
    mention_attrs =      ['consignor_name', 'consignor_phone', 'consignor_email', 'consignee_name', 'consignee_phone', 'consignee_email', 'inventory_reference',
                          'length', 'width', 'height'].select{ |ch| changed_attrs.include?(ch) }

    if consignor_attrs.present? || consignee_attrs.present? || name_mention_attrs.present?
      desc = ""
      desc += " Consignor ( " + consignor_attrs.map{|str| str.gsub("consignor_", "").gsub("address", "").try(:titleize) }.join(", ") + " ) " if consignor_attrs.present?
      desc += " Consignee ( " + consignee_attrs.map{|str| str.gsub("consignee_", "").gsub("address", "").try(:titleize) }.join(", ") + " ) " if consignee_attrs.present?
      desc += name_mention_attrs.map{|str| str.gsub("volumetric", "billable").gsub("_input", "").gsub("_measure", "_uom").try(:titleize).gsub("Uom", "UOM") }.join(", ") if name_mention_attrs.present?
      desc += " is modified"
      (consignment_edit_reason_type.present? || reason_notes.present?) ? desc += ". #{consignment_edit_reason_type} (#{reason_notes})" : desc
    elsif mention_attrs.present?
      (consignment_edit_reason_type.present? || reason_notes.present?) ? "#{consignment_edit_reason_type} (#{reason_notes})" : "Consignment is updated"
    else
      (consignment_edit_reason_type.present? || reason_notes.present?) ? "#{consignment_edit_reason_type} (#{reason_notes})" : nil
    end
  end

  def can_be_create_attributes_modified_event?
    # Hack to avoid logging event when generate invoice is called from compute_rate_and_save_for_prepaid_lr
    return nil if @do_not_add_can_be_create_attributes_modified_event
    return nil unless valid_attributes_event_description.present? && get_current_user.present?
    create_attributes_modified_event!(valid_attributes_event_description)
  end

  def create_attributes_modified_event!(notes=nil, event_type=Event::GENERAL)
    return nil if notes.blank?
    current_user = get_current_user
    Lr.transaction do
     self.events.build(:creator_id => current_user_id,
                          :event_type => event_type,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id),
                          :occurred_at => Time.now,
                          :reported_by => current_user.try(:name),
                          :event_location => current_user.try(:facility).try(:full_name),
                          :event_location_facility_id => current_user.try(:facility).try(:id),
                          :description => notes
      )
    end
  end

  def create_consignee_pincode_modified_event
    notes = "Consignee Pin changed from #{consignee_pin_was} to #{consignee_pin}."
    current_user = get_current_user
    _event = create_attributes_modified_event!(notes, Event::CONSIGNEE_PINCODE_MODIFIED)
    raise Exception.new("#{_event.val?.join(', ')}") unless _event.save!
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

  def first_product_invoice_attachment
    return nil unless attachments.present?
    attachments.where(document_type: Attachment::INVOICE, document_content_type: "application/pdf").try(:first)
  end

  # def from_challan
  #   return nil unless from_challan_id.present?
  #   find_secondary_transport_order_for(from_challan_id)
  # end

  def self.get_table_value(key_arr, json_arr)
    resultant_arr = []
    if key_arr.present? && json_arr.present?
      key_arr.each do |k|
        sc = json_arr.select{|a| a["lr_number"] == k && a["status"] == 'loaded'}.try(:count)
        usc = json_arr.select{|a| a["lr_number"] == k && a["status"] == ''}.try(:count)
        sc = 0 unless sc.present?
        usc = 0 unless usc.present?
        resultant_arr << {"lr_number" => k, "count" => "#{sc}" + "/" + "#{sc + usc}"}
      end
    end
    return resultant_arr
  end

  def reassign_delivery_branch_if_required(manifest)
    return unless serving_facility_at_destination_id.present? &&
        transit_points.include?(serving_facility_at_destination_id)

    _branch_id = delivery_branch_id_for(manifest)

    if _branch_id.present? && _branch_id != serving_facility_at_destination_id
      update_attributes!(serving_facility_at_destination_id: _branch_id)
    end
  end

  def delivery_branch_id_for(manifest)
    return nil unless manifest.try(:delivery?)
    mlr = manifest_lr_for(manifest.id)
    entry_point, exit_point = mlr.try(:entry_facility_id), mlr.try(:exit_facility_id)

    return entry_point if transit_points.include?(entry_point) &&
                           !transit_points.include?(exit_point) &&
                           Facility.find_by_id(entry_point).try(:company_id) == service_provider_id
  end

  def shipper_select_list

    potential_shippers = [shipper]

    primary_customer_ids = service_provider.try(:primary_customer_ids) || []
    consignor_is_primary = consignor_company_id.present? && primary_customer_ids.include?(consignor_company_id)
    consignee_is_primary = consignee_company_id.present? && primary_customer_ids.include?(consignee_company_id)

    if consignor_is_primary
      potential_shippers += [consignor_company]
    elsif consignor_company.present?
      potential_shippers += Company.where(id: (primary_customer_ids & consignor_company.vendor_ids)).all
    end

    if consignee_is_primary
      potential_shippers += [consignee_company]
    elsif consignee_company.present?
      potential_shippers += Company.where(id: (primary_customer_ids & consignee_company.vendor_ids)).all
    end


    potential_shippers.compact.uniq.map { |c| ["#{c.name}(#{c.code})", c.id] }
  end

  def shipper_list_for_consumer_lr(current_user = nil)
    subscribed_primary_customers = current_user.shipper_list('external')  if current_user.present? && consignor_address.blank? && consignee_address.blank?
  end

  def check_consignment_invoice_data
    (self.consignment_invoice.blank? || !self.consignment_invoice.where("invoice_number IS null OR invoice_number = ''").present?)
  end

  def can_deliver_lr_on_hold?
   consignment_holds.detect { |hold| hold.stop_action?(:deliver_lr, lr: self)}.blank?
  end

  def lrs_check_for_autofill_units?
   quote.lrs.each do |lr|
     return true if !lr.canceled?
   end
   return false
  end

  def allocated_lr_content_units(cons_content)
   available_units = 0
   quote.lrs.each do |lr|
     contents = lr.lr_contents.where("product_id = ?",cons_content.product_id)
     available_units += contents.map{|c| c.try(:units).to_f - c.units_short.to_f - c.units_damaged.to_f}.sum if contents.present?
   end
   return available_units
  end

  def is_outbound_for?(lane)
    origin_facility_ids = [consignor_address_id, consignor_address.try(:inventory_facility_id)].compact
    origin_facility_ids.present? ? origin_facility_ids.include?(lane.try(:origin).try(:id)) : false
  end

#  def is_outbound_for?(lane)
#    destination_facility_ids = [consignee_address_id, consignee_address.try(:inventory_facility_id)].compact
#    destination_facility_ids.present? ? destination_facility_ids.include?(lane.try(:destination).try(:id)) : false
#  end

  def original_shipper
    self.outsourced_lr? ? self.try(:outsourced_from_lr).try(:shipper) : self.try(:shipper)
  end

  def original_shipper_id
    self.outsourced_lr? ? self.try(:outsourced_from_lr).try(:shipper_id) : self.try(:shipper_id)
  end

  def original_shipper_name
    original_shipper.try(:name)
  end

  def original_shipper_code
    original_shipper.try(:code)
  end

  # def is_outbound_for?(lane)
  #   origin_facility_ids = [consignor_address_id, consignor_address.try(:inventory_facility_id)].compact
  #   origin_facility_ids.present? ? origin_facility_ids.include?(lane.try(:origin).try(:id)) : false
  # end

  def display_permit_list(consignor_state, consignee_state)
    return nil unless consignor_state != consignee_state
    permits = []
    exit_forms = Documentation.state_and_direction(consignor_state, Documentation::OUT)
    entry_forms = Documentation.state_and_direction(consignee_state, Documentation::IN)
    permits << "For exiting #{consignor_state}: #{exit_forms.map { |d| d.form_numbers }.join(', ')}" if exit_forms.present?
    permits << "For entering #{consignee_state}: #{entry_forms.map { |d| d.form_numbers }.join(', ')}" if entry_forms.present?
    permits.present? ? permits.join('. ') : nil
  end

  def auto_generate_lr_number?
    if service_provider.lr_range_inherit_from_company_id.present?
      company = service_provider.lr_range_inherit_from_company
      _lr = outsourced_from_lr.presence
      if _lr.present? && company.id == _lr.service_provider.id
        lr_ranges = company.auto_generate_lr_number?([_lr.consignor_address, _lr.serving_facility_at_origin], company.provided_services.find_by_service_id(_lr.service_id).try(:id), [_lr.shipper])
      else
        lr_ranges = company.auto_generate_lr_number?([consignor_address, serving_facility_at_origin], company.provided_services.find_by_service_id(service_id).try(:id), [shipper])
      end
    else
      service_provider.auto_generate_lr_number?([consignor_address, serving_facility_at_origin], provided_service.try(:id), [shipper])
    end
  end

  def skip_dispatch_date_validation?
    skip_dispatch_date_validation.nil? ? Rails.application.config.shipx_override_asynch : YAML.load(skip_dispatch_date_validation)
  end

  def display_special_service_lines
    return @display_special_service_lines if @display_special_service_lines.present?
    if outsourced_from_lr.present?
      @display_special_service_lines = outsourced_from_lr.special_service_lines
    #elsif parent_lr.present?
    #  @display_special_service_lines = special_service_lines.presence || parent_lr.outsourced_from_lr.try(:special_service_lines).presence
    elsif last_mile_parent_lr.present?
      @display_special_service_lines = last_mile_parent_lr.display_special_service_lines
    else
      @display_special_service_lines = special_service_lines
    end
    @display_special_service_lines = [] if @display_special_service_lines.nil?
    @display_special_service_lines
  end

  def updatable_service_attrs(attrs)
    return attrs if attrs[:special_service_lines_attributes].blank?
    Lr.transaction do
      master_lr.attributes = {:special_service_lines_attributes => attrs[:special_service_lines_attributes]}
      master_lr.save!
      attrs.delete :special_service_lines_attributes
    end
    attrs
  end

  def is_on_outsourced_delivery_manifest?
    @is_on_outsourced_delivery_manifest ||= manifests.eager_load(:lane).where('coordinate_pairs.is_outsourced_delivery_lane = ?', true).present?
  end

  def event_validations(event)
    return [] if event.blank?
    all_msgs = super
    if event.new_record? && [Event::DISPATCHED].include?(event.event_type) && self.manifests.blank? && self.challan.is_a?(Challan) # skip check for LRs that are part of manifest, also non-FTL LRs
      active_challans = challan.active_challans_for_vehicle
      if active_challans.present?
        requestable_numbers = active_challans.map(&:procured_for).compact.uniq.join(", ")
        all_msgs.push("Already trip(s) active for vehicle: #{requestable_numbers}")
      end
    end
    if event.new_record? && Event::REACHED_DESTINATION == event.event_type && delivered?
      if delivered_at < event.occurred_at
        all_msgs.push("Reached destination time cannot be greater than delivered time")
      end
    end
    return all_msgs
  end

  def get_last_closed_event
    events.where(event_type: [Lr::UNCLAIMED_GOODS, Lr::LOST_GOODS]).last
  end

  def can_close_consignment?
    return false unless service_provider.try(:shipx_customer?)
    return false if parent_lr_id.present? && parent_lr.request_rto? 
    if outsourced?
      outsourced_lr.blank? || !outsourced_lr.service_provider.try(:shipx_customer?)
    else
      !last_mile_child_lr.present?
    end
  end

  def can_split_consignment?
    return false unless service_provider.try(:shipx_customer?)
    return true if parent_lr.present? && parent_lr.split?
    # return false if ((is_full_load? && (!still_to_be_procured? || current_location_facility_id.blank?)) || (provided_service_option.try(:is_part_load_service?) && current_location_facility_id.blank?))
    # return false if is_full_load? && !(still_to_be_procured? || current_location_facility_id.present?) && !has_active_manifest?
    # if provided_service_option.try(:is_part_load_service?) && current_location_facility_id.blank?
    return false if has_active_manifest? && !(active_manifest.delivery? || active_manifest.line_haul?)
    # end
    return false if outsourced? && outsourced_lr.present? && !outsourced_lr.service_provider.try(:shipx_customer?)
    # return false if active_manifest_lrs.present? && active_manifest_lrs_loaded.present? && !display_package_items.present?
    return false if parent_lr.present? && (parent_lr.request_rto? || parent_lr.split?)
    return false if is_cod?
    if outsourced?
      outsourced_lr.blank? || !outsourced_lr.service_provider.try(:shipx_customer?)
    else
      true
    end
  end

  def can_consolidate_as_child_lr?(user=nil)
    return false if user.blank? || delivered? || closed? || canceled?
    return false if has_active_manifest? #|| current_location_facility_id.blank?
  
    user.has_privilege?(:search_consignment_across_facilities) ||
      user.facility_ids.include?(current_location_facility_id)
  end

  def can_record_deps_incident?
    return  (delivered? || !has_active_manifest? || closed?) &&
           display_package_items.present?
  end

  def closed_or_dispatched?
    delivered? || !has_active_manifest? || closed?
  end
  
  def can_record_deps_excess?
    return (delivered? || !has_active_manifest? || closed?)
  end

  def can_record_hold_for_deps?
    return !delivered? && !on_discrepancy_hold
  end 

  def can_return_consignment?
    # return true if parent_lr.present? && parent_lr.split?
    return (request_rto? || rto_request_event.present?) && child_lrs.blank? && !requires_child_for_return? ? true : false
    return false unless service_provider.try(:shipx_customer?)
    if outsourced?
      outsourced_lr.blank? || !outsourced_lr.service_provider.try(:shipx_customer?)
    else
      !requires_child_for_return?
    end
  end

  def at_consignor_location?
    created? && current_location_facility_id.present? ||
      current_location_facility_id == consignor_address_id
  end

  def requires_child_for_return?
    # service_provider.try(:shipx_customer?) && (outsourced_from_lr_id.present? || (!outsourced? && service.is_hub_and_spoke?)) && !at_consignor_location?
    return_reason_code_reference_2 == "Yes" && !at_consignor_location?
  end

  def update_return_for_child_lr(return_to_facility=nil, charge_required=nil, user=nil)
    Lr.transaction do 
      old_lr = self.dup
      self.consignor_name    = old_lr.consignee_name
      self.consignor_phone   = old_lr.consignee_phone
      self.consignor_email   = old_lr.consignee_email
      self.consignor_company_name = old_lr.consignee_company_name
      self.consignor_company_id   = old_lr.consignee_company_id
      self.consignor_address_id    = old_lr.consignee_address_id
      self.consignor_address_line1 = old_lr.consignee_address_line1
      self.consignor_address_line2 = old_lr.consignee_address_line2
      self.consignor_address_line3 = old_lr.consignee_address_line3
      self.consignor_city          = old_lr.consignee_city
      self.consignor_state         = old_lr.consignee_state
      self.consignor_pin           = old_lr.consignee_pin
      if return_to_facility.present?
        self.consignee_company_name = return_to_facility.company_name
        self.consignee_company_id   = return_to_facility.company_id
        self.consignee_address_id   = return_to_facility.id
        self.try(:add_consignee_address_from_facility)
        self.try(:set_serving_facilities_if_empty)
      else
        self.consignee_company_name = old_lr.consignor_company_name
        self.consignee_company_id   = old_lr.consignor_company_id
        self.consignee_name    = old_lr.consignor_name
        self.consignee_phone   = old_lr.consignor_phone
        self.consignee_email   = old_lr.consignor_email
        self.serving_facility_at_destination_id = old_lr.serving_facility_at_origin_id
        self.consignee_address_id    = old_lr.consignor_address_id
        self.consignee_address_line1 = old_lr.consignor_address_line1
        self.consignee_address_line2 = old_lr.consignor_address_line2
        self.consignee_address_line3 = old_lr.consignor_address_line3
        self.consignee_city          = old_lr.consignor_city
        self.consignee_state         = old_lr.consignor_state
        self.consignee_pin           = old_lr.consignor_pin
      end
      self.service_lane_id     = nil if charge_required
      self.ready_for_pickup_at = DateTime.current
      self.create_or_update_transport_order_extension!({consignment_type: "RETURN"}) if CategoryCode.find_by_category_and_name("ConsignmentType", "RETURN").present?
      if charge_required
        self.payment_mode = self.parent_lr.payment_mode
        self.mark_as_rated!
      end
      self.save!      
      # self.mark_foc! unless charge_required #|| automatic_charge_computation_required?
    end
  end

  def create_child_return_lr(return_to_facility=nil, charge_required=nil, user=nil)
    Lr.transaction do 
      old_lr = (self.outsourced_from_lr.present? || !outsourced?) ? self : self.outsourced_lr
      # return if old_lr.parent_lr.present?
      Lr.transaction do
        remove_last_mile_child_lr! if last_mile_child_lr.present?
        cr_lr = Lr.new(self.attributes.except("id", "is_closed", "state", "outsourced_from_lr_id","invoice_id","contract_id"))
        cr_lr.state = Lr::CREATED
        cr_lr.number_of_pieces = old_lr.number_of_pieces

        cr_lr.current_location_facility_id = old_lr.current_location_facility_id.presence || old_lr.consignee_address_id

        cr_lr.invoice_number    = (old_lr.invoice_number + '(RTO)').gsub(' ','')
        cr_lr.consignment_value = old_lr.consignment_value
        cr_lr.ref1 = old_lr.ref1
        cr_lr.ref2 = old_lr.ref2

        cr_lr.attr_consignment_type = CONSIGNMENT_TYPE_RETURN

        cr_lr.consignor_company_name = old_lr.consignee_company_name
        cr_lr.consignor_company_id   = old_lr.consignee_company_id

        cr_lr.consignor_name    = old_lr.consignee_name
        cr_lr.consignor_phone   = old_lr.consignee_phone
        cr_lr.consignor_email   = old_lr.consignee_email

        cr_lr.consignor_address_id    = old_lr.consignee_address_id
        cr_lr.consignor_address_line1 = old_lr.consignee_address_line1
        cr_lr.consignor_address_line2 = old_lr.consignee_address_line2
        cr_lr.consignor_address_line3 = old_lr.consignee_address_line3
        cr_lr.consignor_city          = old_lr.consignee_city
        cr_lr.consignor_state         = old_lr.consignee_state
        cr_lr.consignor_pin           = old_lr.consignee_pin

        if return_to_facility.present?
          cr_lr.consignee_company_name = return_to_facility.company_name
          cr_lr.consignee_company_id   = return_to_facility.company_id
          cr_lr.consignee_address_id   = return_to_facility.id
          cr_lr.try(:add_consignee_address_from_facility)
        else
          cr_lr.consignee_company_name = old_lr.consignor_company_name
          cr_lr.consignee_company_id   = old_lr.consignor_company_id

          cr_lr.consignee_name    = old_lr.consignor_name
          cr_lr.consignee_phone   = old_lr.consignor_phone
          cr_lr.consignee_email   = old_lr.consignor_email

          cr_lr.consignee_address_id    = old_lr.consignor_address_id
          cr_lr.consignee_address_line1 = old_lr.consignor_address_line1
          cr_lr.consignee_address_line2 = old_lr.consignor_address_line2
          cr_lr.consignee_address_line3 = old_lr.consignor_address_line3
          cr_lr.consignee_city          = old_lr.consignor_city
          cr_lr.consignee_state         = old_lr.consignor_state
          cr_lr.consignee_pin           = old_lr.consignor_pin
        end

        cr_lr.serving_facility_at_origin_id = nil
        cr_lr.serving_facility_at_destination_id = nil
        cr_lr.try(:set_serving_facilities_if_empty)
        cr_lr.serving_facility_at_origin_id      = old_lr.serving_facility_at_destination_id unless cr_lr.serving_facility_at_origin_id.present?
        cr_lr.serving_facility_at_destination_id = old_lr.serving_facility_at_origin_id      unless cr_lr.serving_facility_at_destination_id.present?

        if old_lr.parent_lr.present? && old_lr.parent_lr.split?
          count = parent_lr.child_lrs.sum{|l| l.child_lrs.present? ? l.child_lrs.count + 1 : 1}
          cr_lr.number = old_lr.number.split('-').first + "-#{count + 1}"
        elsif rto_lr_no_generation
          cr_lr.number = cr_lr.send(:lr_number_from_range) || old_lr.number + '-1'
        else
          cr_lr.number = old_lr.number + '-1'
        end

        cr_lr.service_lane_id     = nil 
        cr_lr.parent_lr_id        = old_lr.id
        cr_lr.ready_for_pickup_at = DateTime.current
        cr_lr.service_provider_id = old_lr.service_provider_id
        cr_lr.creator_id          = old_lr.creator_id
        cr_lr.consignment_invoice.new(invoice_number: cr_lr.invoice_number,invoice_date: Time.now,invoice_value: cr_lr.consignment_value,added_by: "manual")
        cr_lr.extn_attrs = nil
        cr_lr.create_or_update_transport_order_extension!({consignment_type: "RETURN"}) if CategoryCode.find_by_category_and_name("ConsignmentType", "RETURN").present?
        cr_lr.save!
        cr_lr.mark_foc! unless charge_required #|| cr_lr.automatic_charge_computation_required?
        _active_manifest = has_active_manifest? ? old_lr.active_manifest : nil
        if _active_manifest.present?
          _active_manifest.add_lrs_with_exception([cr_lr.id], cr_lr.consignor_address_id)
          if _active_manifest.dispatched? && _active_manifest.dispatch_time.present?
            dispatch_attributes = cr_lr.send(:get_dispatch_attributes, Time.zone.parse(_active_manifest.dispatch_time.to_s))
            dispatch_attributes[:description] = "Dispatched while adding to manifest Throgh RTO(#{_active_manifest.number})"
            dispatch_attributes[:event_location_facility_id] = cr_lr.consignor_address_id.presence || cr_lr.serving_facility_at_origin_id
            cr_lr.dispatch!(dispatch_attributes, create_event=false, manifest_id=_active_manifest.id, force_dispatch=true)
            _active_manifest.update_manifest_lr_status(dispatch_attributes[:occurred_at], cr_lr.id)
            # _active_manifest.load_manifest_lr(dispatch_attributes[:occurred_at], cr_lr.id)
          end
          _active_manifest.unload_manifest_lr_on_rto(old_lr, old_lr.consignee_address, Time.now, user) #if !old_lr.parent_lr.present?
          # _active_manifest.remove_active_lr(old_lr.id) if !old_lr.parent_lr.present?
        else
          # old_lr.close!({'close_type' => "RTO"})
        end
      end
    end
  end

  def split_and_create_child_lrs(attrs=nil, loc_attrs=nil, wt_attrs=nil, vol_wt_attrs=nil, label_attrs=nil, close_attrs=nil, current_user=nil)
    Lr.transaction do 
      return if attrs.blank?      
      old_lr = self
      @child_lrs = old_lr.child_lrs.presence || old_lr.parent_lr.try(:child_lrs).presence
      validate_for_split(attrs, wt_attrs, vol_wt_attrs,label_attrs)
      if label_attrs.present?
        resultant_attrs = label_attrs
      else
        resultant_attrs = get_attributes_to_execute_split(attrs, @child_lrs,label_attrs)
      end
      resultant_attrs.each do |k, v|
      existing_c_lr = Lr.where(number: k, service_provider_id: old_lr.service_provider_id).uncanceled.last
        unless existing_c_lr.present?
          c_lr = Lr.new(old_lr.attributes.except("id", "is_closed", "state", "number", "outsourced_from_lr_id", "invoice_id"))
          c_lr.number = k

          c_lr.state = Lr::CREATED
          c_lr.current_location_facility_id = (loc_attrs.present? && loc_attrs[k].first.present?) ? loc_attrs[k].first.to_i : old_lr.current_location_facility_id
          c_lr.weight = (wt_attrs.present? && wt_attrs[k].present?) ? wt_attrs[k].to_f : old_lr.weight
          c_lr.volumetric_weight_input = (vol_wt_attrs.present? && vol_wt_attrs[k].present?) ? vol_wt_attrs[k].to_f : old_lr.volumetric_weight_input
          multiple_invoices = old_lr.invoice_number.split(",").map{|inv| (inv + "(#{k})").gsub(' ','')}
          c_lr.invoice_number    = multiple_invoices.join(",")
          c_lr.consignment_value = old_lr.consignment_value
          c_lr.ref1 = old_lr.ref1
          c_lr.ref2 = old_lr.ref2
          c_lr.creator_id = old_lr.creator_id
          c_lr.parent_lr_id        = old_lr.parent_lr_id.present? ? old_lr.parent_lr_id : old_lr.id
          c_lr.ready_for_pickup_at = DateTime.current
          c_lr.service_provider_id = old_lr.service_provider_id
          #c_lr.volume, c_lr.volume_measure = get_volume_from_lr_contents
          multiple_invoices.map{|inv| c_lr.consignment_invoice.new(invoice_number: inv,invoice_date:Time.now,invoice_value: c_lr.consignment_value,added_by:"manual") }
          # if old_lr.payment_mode == FOC
          c_lr.mark_foc!
          # else
          #   c_lr.payment_mode = old_lr.payment_mode
          #   c_lr.invoice_id = nil
          #   mark_as_rated!
          # end
          c_lr.current_user_id = current_user.try(:id)
          c_lr.save!    
          # c_lr.mark_foc! if c_lr.automatic_charge_computation_required?
          if label_attrs.present?
             create_lr_package_labels_for_the_child_lr(c_lr,v)           
          else
             create_lr_contents_for_the_child_lr(c_lr, v)
          end
          _volume, _volume_measure = c_lr.try(:get_volume_from_lr_contents)
          c_lr.update_attributes(volume: _volume, volume_measure: _volume_measure)
          if close_attrs.present? && close_attrs[k].present? 
             c_lr.close!({"close_type" => close_attrs[k].first})
          end
          if c_lr.active_manifest.present? && c_lr.active_manifest.dispatch_time.present?
            dispatch_attributes = old_lr.send(:get_dispatch_attributes, Time.zone.parse(c_lr.active_manifest.dispatch_time.to_s))
            dispatch_attributes[:seal_number], dispatch_attributes[:seal_number2] = challan.present? && challan.dispatched? ? challan.seal_number.try(:split, ', ') : nil
            dispatch_attributes[:description] = "Dispatched while adding to manifest Throgh SPLIT(#{c_lr.active_manifest.number})"
            dispatch_attributes[:event_location_facility_id] = c_lr.consignor_address_id.presence || c_lr.serving_facility_at_origin_id
            c_lr.dispatch!(dispatch_attributes, create_event=false, manifest_id=c_lr.active_manifest.id, force_dispatch=true)
            c_lr.active_manifest.update_manifest_lr_status(Time.zone.parse(c_lr.active_manifest.dispatch_time.to_s), c_lr.id)
          end
        else
          e_wt = (wt_attrs.present? && wt_attrs[k].present?) ? wt_attrs[k].to_f : nil
          e_vol_wt = (vol_wt_attrs.present? && vol_wt_attrs[k].present?) ? vol_wt_attrs[k].to_f : nil
          e_loc_attrs = (loc_attrs.present? && loc_attrs[k].present? ) ? loc_attrs[k].first : nil
          update_existing_child_lr(existing_c_lr, v, e_wt, e_vol_wt,label_attrs, e_loc_attrs)
        end
      end
      old_lr.active_manifest.remove_active_lr(old_lr) if old_lr.active_manifest.present? && !(old_lr.parent_lr.present? && old_lr.parent_lr.split?)
      if challan.present? && !challan.delivered?
        manifest = create_trip_by_split_challan!(challan, lane_id.presence || service_lane_id)
        # challan.update_attributes!(:state => TransportOrder::CANCELED, :reason_for_canceling => "Requested Split", :invoice_id => nil)
        # challan.record_cancel_event!
      end
      update_status_and_create_split_event(old_lr)
    end
  end

  def create_trip_by_split_challan!(challan, lane_id=nil)
    lane = find_lane_by_split_lr(challan) if lane.blank?
    lane = Lane.find_by_id(lane_id) if lane_id.present?
    child_lrs = Lr.where(parent_lr_id: self.id).all
    return if child_lrs.present? && child_lrs.map(&:manifests).flatten.compact.uniq.present?
    raise ShipxException.new("Unable to find lane to create Trip.", self) if lane.blank?
    manifest = challan.shipper.manifests.create!(:provided_service_option_id => challan.provided_service_option_id,
                                         :lane_id => lane.id, :vehicle_number => challan.vehicle_number, :manifest_date => Time.now,
                                         :truck_category_id => challan.truck_category_id)
    manifest.add_lrs_with_exception(child_lrs.map(&:id), child_lrs.first.try(:consignee_address_id).presence || manifest.creator.facility_id)
    if from_challan_id.present?
      manifest.update_attributes!(from_challan_id: from_challan_id)
      self.update_attributes!(from_challan_id: nil)
    else
      old_proc_req = self.procurement_request
      proc_request = manifest.build_new_procurement_request(true)
      proc_request.current_user = challan.creator
      proc_request.save!
      response = proc_request.quote_service_provider_responses.build(old_proc_req.booked_response.attributes.except(:request_id))
      response.save!
      challan.update_attributes(request_id: proc_request.try(:id), response_id: response.try(:id))
      self.update_attributes!(request_id: nil)
      self.procurement_request.destroy 
      self.save
    end
    if challan.dispatched?
      event = challan.events.where(event_type: Event::DISPATCHED).first
      attrs = event.try(:attributes)
      attrs[:event_location_facility_id] = manifest.origin_facility_id if attrs[:event_location_facility_id].blank? && manifest.origin_facility_id.present?
      attrs[:seal_number], attrs[:seal_number2] = challan.present? && challan.dispatched? ? challan.seal_number.try(:split, ', ') : nil
      # attrs[:seal_number] = "auto"  if manifest.send(:seal_number_required?)
      manifest.dispatch(attrs)
      dispatch_attributes = self.send(:get_dispatch_attributes, Time.zone.parse(manifest.dispatch_time.to_s))
      dispatch_attributes[:description] = "Dispatched while adding to manifest Throgh SPLIT(#{manifest.number})"
      dispatch_attributes[:event_location_facility_id] = consignor_address_id.presence || serving_facility_at_origin_id if dispatch_attributes[:event_location_facility_id].blank?
      child_lrs.map{|cr_lr| 
        cr_lr.dispatch!(dispatch_attributes, create_event=false, manifest_id=manifest.id, force_dispatch=true)
        manifest.update_manifest_lr_status(dispatch_attributes[:occurred_at], cr_lr.id)
        # manifest.load_manifest_lr(dispatch_attributes[:occurred_at], cr_lr.id)
      } 
    end
    manifest
  end

  def find_lane_by_split_lr(challan)
    lr = self.dup
    lr.current_location_facility_id = lr.serving_facility_at_origin_id if lr.current_location_facility_id.blank?
    shipper_lanes = challan.shipper.lanes.joins(:lane_services)
    lrs_lane      = shipper_lanes.where(is_delivery_lane: true, is_operation_lane: true, shipper_id: lr.shipper_id, vehicle_request_only: false)
                                 .where("lane_services.provided_service_option_id = ?", lr.provided_service_option_id)
    lrs_lane      = lrs_lane.where(is_outsourced_delivery_lane: false) if lr.service.ftl_service? && !lr.outsourced_lr?
    _orig_coordinate_ids = Coordinate.where(coordinatable_type: 'Facility').
                                      where(coordinatable_id: [lr.consignor_address_id, lr.consignor_address.try(:inventory_facility_id)].compact).
                                      pluck(:id)
    _dest_coordinate_ids = Coordinate.where(coordinatable_type: 'Facility').
                                      where(coordinatable_id: [lr.consignee_address_id, lr.consignee_address.try(:inventory_facility_id)].compact).
                                      pluck(:id)

    lrs_lane = lrs_lane.sort_by do |_lane|
      case
      when _orig_coordinate_ids.include?(_lane.origin_coordinate_id) && !_lane.origin_region? then 10
      when _dest_coordinate_ids.include?(_lane.destination_coordinate_id) && !_lane.destination_region? then 20
      else 30
      end
    end

    lrs_lane = lrs_lane.detect{|l| l.selectable_for_manifest?(lr, Time.now, false) }
    if lrs_lane.blank?
      lrs_lane = shipper_lanes.where(is_delivery_lane: true, is_operation_lane: true, shipper_id: nil, vehicle_request_only: false)
                              .where("lane_services.provided_service_option_id = ?", lr.provided_service_option_id)
      lrs_lane = lrs_lane.where(is_outsourced_delivery_lane: false) if lr.service.ftl_service? && !lr.outsourced_lr?
      lrs_lane = lrs_lane.detect{|l| l.selectable_for_manifest?(lr, Time.now, false) }
    end
    return lrs_lane
  end

  def validate_for_split(attrs, wt_attrs=nil, vol_wt_attrs=nil, label_attrs=nil)
    raise ShipxException.new('Atleast one item should be present in the Child LR', self) if attrs.values.any? {|h| h.blank? }
    raise ShipxException.new('Please enter valid Weight input for the resultant Child LR', self) if wt_attrs.present? && wt_attrs.values.any? {|a| a == "0" || a.blank?}
    raise ShipxException.new('Please enter valid Volumetric Weight input for the resultant Child LR', self) if vol_wt_attrs.present? && vol_wt_attrs.values.any? {|a| a == "0" || a.blank?}    
    raise ShipxException.new('Atleast one package label should be present in the Child LR', self) if display_package_items.present? && label_attrs.keys.count == 1   
     if wt_attrs.present? && vol_wt_attrs.present?
      attrs.keys.each do |k|
        raise ShipxException.new("Volumetric Weight should be more than Weight for the Child LR # #{k}", self) if (wt_attrs[k].to_i > vol_wt_attrs[k].to_i)
      end
    end    

  end

  def get_attributes_to_execute_split(attrs, c_lrs,label_attrs)
    parent_present = self.parent_lr_id.present? ? true : false
    if !parent_present
      lr_num1 = "#{self.number + '-1'}"
      lr_num2 = "#{self.number + '-2'}"
    else
      lr_num1 = self.number
      lr_num2 = "#{c_lrs.last.number.split("-").first + "-" + (c_lrs.last.number.split("-").last.to_i + 1).to_s}"
    end
    children_lr_content_hash = Hash.new
    children_lr_content_hash[lr_num1] = Hash.new
    children_lr_content_hash[lr_num2] = Hash.new
    
    attrs.each do |k, v|
      l_content = self.display_lr_contents.select{|a| a.id == k.to_i}.present? ? self.display_lr_contents.select{|a| a.id == k.to_i}.first : nil
      lr_content_units = l_content.units.to_i - v.to_i
      children_lr_content_hash[lr_num1]["#{k}"] = v.to_i if v.to_i > 0
      children_lr_content_hash[lr_num2]["#{k}"] = lr_content_units if lr_content_units.to_i > 0
    end
    return children_lr_content_hash
  end

  def create_lr_contents_for_the_child_lr(c_lr, content_attrs)
    Lr.transaction do
      content_attrs.each do |k, v|
        existing_lr_content = self.display_lr_contents.select{|a| a.id == k.to_i}.first
        lr_cont = c_lr.lr_contents.new(existing_lr_content.attributes.except("lr_id", "units", "id"))
        if lr_cont.present?
          lr_cont.units = v.to_f
          lr_cont.save!
        end
      if self.active_manifest.present?
        manifest_lr = self.active_manifest.manifest_lrs.find_by_lr_id(self.id)
        unless manifest_lr.unloaded? 
          self.active_manifest.add_lrs_with_exception([c_lr], self.active_manifest.origin_facility) 
        end
      end
      end
      c_lr.update_attributes!(number_of_pieces: c_lr.send(:set_number_of_pieces))
    end
  end

  def create_lr_package_labels_for_the_child_lr(c_lr, label_attrs)
    Lr.transaction do
      label_attrs.each do |k , v|
         existing_lr_package = self.display_package_items.select{|a| v.include?(a.label)}
         existing_lr_content = self.display_lr_contents.select{|a| a.id == k.to_i}.first
         lr_cont = c_lr.lr_contents.new(existing_lr_content.attributes.except("lr_id", "units", "id"))
        if lr_cont.present?
          lr_cont.units = v.count.to_f
          lr_cont.save!
        end
        existing_lr_package = existing_lr_package.each{|p| p.update_attributes!(lr_id: c_lr.id,lr_content_id: lr_cont.id)} 
        
        package_exist = PackageItem.where(id: existing_lr_package.map(&:id) )
        unless package_exist.present?
          existing_lr_package.map{|a| c_lr.package_items.new(a.attributes.except("id"))}
        end

        if self.active_manifest.present? 
          parent_manifest_lr = self.active_manifest.manifest_lrs.find_by_lr_id(self.id)
          unless parent_manifest_lr.unloaded? 
            self.active_manifest.add_lrs_with_exception([c_lr], self.active_manifest.origin_facility) 
            manifest_lr = c_lr.active_manifest.manifest_lrs.find_by_lr_id(c_lr.id)
            existing_lr_package.map{|p| update_manifest_lr_and_status(p.label,c_lr) } 
            if existing_lr_package.map(&:label).all? { |e| c_lr.active_manifest.manifest_packages.map(&:label).include?(e) }
              manifest_lr.update_attributes!(status: ManifestLr::STATUS_LOADED, loaded_by_mobile: parent_manifest_lr.loaded_by_mobile, loaded_at: parent_manifest_lr.updated_at) if manifest_lr.present?
            elsif existing_lr_package.map(&:label).any?{|x| c_lr.active_manifest.manifest_packages.map(&:label).include?(x)} 
              manifest_lr.update_attributes!(status: ManifestLr::STATUS_BEING_LOADED, loaded_by_mobile: parent_manifest_lr.loaded_by_mobile) if manifest_lr.present?
            end
          end
        end
        c_lr.update_attributes!(number_of_pieces: c_lr.send(:set_number_of_pieces))
      end
    end
  end

  def update_manifest_lr_and_status(label,lr)
    manifest_lr = lr.manifest_lrs.find_by_lr_id(lr.id)
    manifest_package = lr.active_manifest.manifest_packages.detect{|a| a.label==label}  
    manifest_package.update_attributes!(manifest_lr_id: manifest_lr.id ) if manifest_lr.present? && manifest_package.present?
  end


  def update_existing_child_lr(existing_c_lr, content_attrs, wt, vol_wt,label_attrs, loc)
    Lr.transaction do 
      content_attrs.each do |k, v|
        existing_lr_package = existing_c_lr.display_package_items.select{|a| v.include?(a.label)}
        lr_cont = existing_c_lr.display_lr_contents.select{|a| a.id == k.to_i}.first
        if lr_cont.present?
          if label_attrs.present?
            lr_cont.units = v.count.to_f 
          else
            lr_cont.units = v.to_f
          end
          lr_cont.save!
        end
        if existing_c_lr.active_manifest.present? && existing_c_lr.active_manifest_lrs.present?
          manifest_lr = existing_c_lr.active_manifest.manifest_lrs.find_by_lr_id(existing_c_lr.id)
          if existing_lr_package.map(&:label).all? { |e| existing_c_lr.active_manifest.manifest_packages.map(&:label).include?(e) }
            # manifest_lr.update_attributes!(status: ManifestLr::STATUS_LOADED ) if manifest_lr.present?
          elsif existing_lr_package.map(&:label).any?{|x| existing_c_lr.active_manifest.manifest_packages.map(&:label).include?(x)} 
            # manifest_lr.update_attributes!(status: ManifestLr::STATUS_BEING_LOADED ) if manifest_lr.present?
          end
        end
      end

      if existing_c_lr.display_lr_contents.size != content_attrs.size  
          existing_c_lr.display_lr_contents.reject{|a| content_attrs.keys.include? a.id.to_s}.map(&:mark_for_destruction)
      end

      existing_c_lr.mark_as_not_rated! if existing_c_lr.automatic_charge_computation_required?
      existing_c_lr.number_of_pieces = existing_c_lr.send(:set_number_of_pieces) 

      existing_c_lr.weight = wt if wt.present?
      existing_c_lr.volumetric_weight_input = vol_wt if vol_wt.present?
      existing_c_lr.volume, existing_c_lr.volume_measure = get_volume_from_lr_contents
      existing_c_lr.current_location_facility_id = loc if loc.present?

      existing_c_lr.save!
    end
  end

  def update_status_and_create_split_event(l)
    Lr.transaction do
      unless l.parent_lr.present?
        l.update_attributes!(state: Lr::SPLIT, is_closed: true) unless l.request_rto?
        l.outsourced_from_lr.update_attributes!(state: Lr::SPLIT, is_closed: true) if l.outsourced_from_lr.present? && !l.outsourced_from_lr.request_rto?
      else
        l.parent_lr.update_attributes!(state: Lr::SPLIT, is_closed: true) if !l.parent_lr.split? && !l.parent_lr.request_rto?
        l.parent_lr.outsourced_from_lr.update_attributes!(state: Lr::SPLIT, is_closed: true) if l.parent_lr.outsourced_from_lr.present? && !l.parent_lr.outsourced_from_lr.split? && !l.parent_lr.outsourced_from_lr.request_rto?
      end
      l.events.create!(:creator_id => current_user_id,
                       :event_type => Event::SPLIT,
                       :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(l.class.name, Event::SPLIT).try(:id),
                       :occurred_at => Time.current,
                       :reported_by => current_user_id,
                       :event_location_facility_id => User.find_by_id(current_user_id).try(:facility).try(:id),
                       :event_location => User.find_by_id(current_user_id).try(:facility).try(:full_name).presence || l.current_location,
                       :description => "LR Split",
                       :lat => delivery_lat, :lng => delivery_lng
                      )
    end
  end

  def consolidatable_draft_lrs
    _consignment_type = consignment_type.present? ? consignment_type : [nil, '']
    _ref1 = ref1.present? ? ref1 : [nil, '']
    _ref2 = ref2.present? ? ref2 : [nil, '']
    Lr.joins(:transport_order_extension).where(state: 'created').
        where(transport_order_extensions: {draft: true, consignment_type: _consignment_type}).
        where(consignor_company_id: consignor_company_id).
        where(consignor_address_id: consignor_address_id).
        where(consignee_company_id: consignee_company_id).
        where(consignee_address_id: consignee_address_id).
        where(provided_service_option_id: provided_service_option_id).
        where(ref1: _ref1).
        where(ref2: _ref2).
        where(payment_mode: payment_mode).
        where(weight_measure: weight_measure).
        where("not exists (select '1' from manifest_lrs where lr_id = transport_orders.id)").
        readonly(false).
        select{|lr| lr.id != self.id}
  end

  def consolidate_split_lrs(consol_lr_ids)
    Lr.transaction do
      consol_lrs = self.child_lrs.where(id: consol_lr_ids).all
      validate_for_consolidate(consol_lrs)
      target_lr = consol_lrs[0]
      consol_lrs[1..-1].each do |c_lr|
        copy_lr_contents_to_split_lr(target_lr, c_lr)
      end
    end
  end 

  def consolidate_draft_lrs(consol_lr_ids)
    Lr.transaction do
      consol_lrs = Lr.where(id: consol_lr_ids).all
      validate_for_consolidate(consol_lrs)
      target_lr = self
      consol_lrs[0..-1].each do |c_lr|
        ci_values = []
        copy_lr_contents_to_draft_cons_lr(target_lr, c_lr)
      end
    end
  end 

  def validate_for_consolidate(consol_lrs)
    raise ShipxException.new('Child LRs current location should be same to Consolidate.', self) unless consol_lrs.map(&:current_location_facility).uniq.count == 1
    raise ShipxException.new('Child LRs Consignee Location should be same to Consolidate.', self) unless consol_lrs.map(&:consignee_address).uniq.count == 1
    
    raise ShipxException.new('Child LRs should have package labels generated to Consolidate.', self) if consol_lrs.map(&:display_package_items).map(&:present?).any? && !consol_lrs.map(&:display_package_items).map(&:present?).all? 
    
    if consol_lrs.map(&:on_hold?).map(&:present?).any?
      raise ShipxException.new('Either no holds or all selected child LRs should have same hold types.', self) unless consol_lrs.map(&:on_hold?).map(&:present?).all?
      raise ShipxException.new('Selected child LRs should have same hold types to Consolidate.', self) unless consol_lrs.map(&:consignment_holds).flatten.compact.uniq.map(&:hold_type).uniq.count == 1
    end
  end

  def copy_lr_contents_to_draft_cons_lr(target_lr, c_lr)
    c1_contents = target_lr.lr_contents
    c2_contents = c_lr.lr_contents
    c2_packages = c_lr&.display_package_items
    c2_contents.each{|cl| cl.update_attributes!(lr_id: target_lr.id)}
    c2_packages.each{|p| p.update_attributes!(lr_id: target_lr.id)} 
    # c1_contents.each do |k|
    #   cont = c2_contents.detect{|a| a.product_id == k.product_id}
    #   pack = c2_packages.select{|a| a.product_id == k.product_id}
    #   if cont.present?
    #     k.units = k.units.to_f + cont.units.to_f
    #   end
    #   if pack.present?
    #     pack.each{|p| p.update_attributes!(lr_id: target_lr.id,lr_content_id: k.id)} 
    #   end 
    #   k.save!
    # end 
    c_lr.consignment_invoice.map{|ci| ci.update_attributes(lr_id: target_lr.id)}
    target_lr.mark_as_not_rated! if target_lr.automatic_charge_computation_required?
    target_lr.number_of_pieces = target_lr.send(:set_number_of_pieces) 

    total_weight = c_lr.weight.present? ? (target_lr.weight + c_lr.weight) : target_lr.weight

    total_volumetric_weight = c_lr.volumetric_weight_input.present? ? (target_lr.volumetric_weight_input + c_lr.volumetric_weight_input) : target_lr.volumetric_weight_input
    # target_lr.volume, target_lr.volume_measure = get_volume_from_lr_contents
    target_lr.assign_attributes(:weight => total_weight, :volumetric_weight_input => total_volumetric_weight, :draft_lr => true, :ready_for_pickup_at => [target_lr.ready_for_pickup_at, c_lr.ready_for_pickup_at].compact.max)
    update_status_and_create_consolidate_event(target_lr, c_lr, Lr::CANCELED)
    target_lr.save!
    target_lr.update_volume
    target_lr.update_invoice_number!
    target_lr.try(:set_number_of_pieces)
    target_lr.save
  end 

  def copy_lr_contents_to_split_lr(target_lr, c_lr)
   c1_contents = target_lr.lr_contents
   c2_contents = c_lr.lr_contents
   c2_packages = c_lr&.display_package_items

     c1_contents.each do |k|
      cont = c2_contents.detect{|a| a.product_id == k.product_id}
      pack = c2_packages.select{|a| a.product_id == k.product_id}
      if cont.present?
        k.units = k.units.to_f + cont.units.to_f
      end
      if pack.present?
        pack.each{|p| p.update_attributes!(lr_id: target_lr.id,lr_content_id: k.id)} 
      end 
      k.save!
     end 
      target_lr.mark_as_not_rated! if target_lr.automatic_charge_computation_required?
      target_lr.number_of_pieces = target_lr.send(:set_number_of_pieces) 

      target_lr.weight = c_lr.weight.present? ? (target_lr.weight + c_lr.weight) : target_lr.weight

      target_lr.volumetric_weight_input = c_lr.volumetric_weight_input.present? ? (target_lr.volumetric_weight_input + c_lr.volumetric_weight_input) : target_lr.volumetric_weight_input
      target_lr.volume, target_lr.volume_measure = get_volume_from_lr_contents

      target_lr.save!
      update_status_and_create_consolidate_event(target_lr, c_lr)
  end 
  
    def update_status_and_create_consolidate_event(target_lr, lr, _state=Lr::CONSOLIDATED)
    Lr.transaction do
        lr.update_attributes!(state: _state, is_closed: true) 
        lr.events.create!(:creator_id => current_user_id,
                       :event_type => Event::CONSOLIDATED,
                       :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::CONSOLIDATED).try(:id),
                       :occurred_at => Time.current,
                       :reported_by => current_user_id,
                       :event_location => lr.current_location, :description => "Consolidated with LR-#{target_lr.try(:number)}",
                       :lat => delivery_lat, :lng => delivery_lng
                      )
    end
  end

  def mark_to_as_returned(attrs={})
    Lr.transaction do
      [self, outsourced_from_lr].compact.each do |lr|
        lr.update_attributes!(:state => Lr::RTO, :is_closed => true)
        lr.events.create!(:creator_id => attrs["current_user_id"],
                          :event_type => Event::RTO,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::RTO).try(:id),
                          :occurred_at => attrs["delivered_at"],
                          :reported_by => attrs["delivery_reported_by"],
                          :event_location => attrs["delivered_at_location"], :description => "Returned to #{attrs["delivered_to_contact_name"]}",
                          :lat => attrs["delivery_lat"], :lng => attrs["delivery_lng"]
                          ) if attrs.present?
        if lr.challan.present? && lr.challan.dispatched? && !lr.challan.delivered?
          challan.update_attributes(:state => TransportOrder::DELIVERED, current_location_facility_id: nil, :is_closed => true)
          challan.events.create!(:creator_id => attrs["current_user_id"],
                            :event_type => Event::DELIVERED,
                            :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(challan.class.name, Event::DELIVERED).try(:id),
                            :occurred_at => attrs["delivered_at"],
                            :reported_by => attrs["delivery_reported_by"],
                            :event_location => attrs["delivered_at_location"], :description => "Returned to #{attrs["delivered_to_contact_name"]}",
                            :lat => attrs["delivery_lat"], :lng => attrs["delivery_lng"]
                            )
        end
      end
    end
  end

  def slots
    slots = master_lr.try(:consignee_company).try(:appointment_slots_for, self).presence
    slots ||= master_lr.try(:shipper).try(:appointment_slots_for, self).presence
    slots ||= master_lr.try(:service_provider).try(:appointment_slots_for, self).presence
    slots ||= []
    slots.flatten.uniq.compact
  end

  def active_slots
    slots.select{|s| s[:is_active]}
  end

  def active_slots_for(date)
    slots.select{|s| s[:date] == date.to_date}
  end
 

  def display_delivery_appointment_slot
    master_lr.try(:transport_order_extension).try(:appointment_slot_with_date)
  end

  def display_delivery_appointment_slot_company
    master_lr.try(:transport_order_extension).try(:appointment_slot).try(:company).try(:name)
  end

  def current_and_user_subscribed_facilities_list
    current_user = get_current_user
    ([[self.current_location_facility.try(:full_name), self.current_location_facility_id]] + current_user.facility_list).uniq
  end

  def current_and_user_subscribed_facilities_list_with_code
    current_user = get_current_user
    if self.current_location_facility.present?
    code = self.current_location_facility.code.present? ? " ("+ self.current_location_facility.code + ")" : ""
    ([[(self.current_location_facility.try(:print_name) +  code ), self.current_location_facility_id]] + current_user.facility_list_with_code).sort.uniq
    else
      current_user.facility_list_with_code.sort.uniq
    end 
  end

  def close_parent_lr_if_required
    Lr.transaction do
      return if (self.parent_lr.blank? || (self.parent_lr.is_closed && (self.split? || self.request_rto?)))
      p_lr = self.parent_lr
      unique_clrs_status = p_lr.child_lrs.map(&:is_closed).uniq

      if (unique_clrs_status.count == 1) && (unique_clrs_status.first == true)
        return if p_lr.child_lrs.where(state: Lr::REQUEST_RTO).present?
        if p_lr.request_rto?
          p_lr.mark_to_as_returned(construct_return_attrs(self))
        elsif p_lr.split?
          if p_lr.child_lrs.where(state: Lr::DELIVERED).present?
            p_lr.get_last_lr_and_update(Lr::DELIVERED)
          elsif p_lr.child_lrs.where(state: Lr::RTO).present?
            p_lr.get_last_lr_and_update(Lr::RTO)
          elsif p_lr.child_lrs.where(state: [Lr::UNCLAIMED_GOODS, Lr::LOST_GOODS]).present?
            p_lr.get_last_lr_and_update([Lr::UNCLAIMED_GOODS, Lr::LOST_GOODS])
          elsif p_lr.child_lrs.map(&:canceled?).uniq.count == 1 && p_lr.child_lrs.map(&:canceled?).uniq.first == true
            p_lr.get_last_lr_and_update(Lr::CANCELED)
          end
        end
      end 
    end
  end

  def get_last_lr_and_update(state)
    Lr.transaction do 
      p_lr = self
      last_lr = p_lr.child_lrs.where(state: state).sort_by(&:updated_at).last
      if state == Lr::DELIVERED
        deli_attrs = construct_delivery_attrs(last_lr)
        p_lr.record_pod_and_update_with_error_handling(deli_attrs)
      elsif state == Lr::RTO
        p_lr.mark_to_as_returned(construct_return_attrs(last_lr))
        p_lr.record_appropriate_event(state, last_lr)
      elsif [[Lr::UNCLAIMED_GOODS, Lr::LOST_GOODS]].include? state
        close_attrs = construct_close_attrs(last_lr)
        p_lr.close!(close_attrs)
      elsif state == Lr::CANCELED
        close_attrs = construct_close_attrs(last_lr)
        p_lr.close!(close_attrs)
      end

      p_lr.save!
    end
  end

  def record_appropriate_event(state, last_lr)
    current_user = get_current_user
    self.events.create!(:creator_id => current_user.try(:id),
                        :event_type => last_lr.state,
                        :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(last_lr.class, state).try(:id),
                        :occurred_at => Time.current,
                        :reported_by => last_lr.delivery_reported_by,
                        :event_location => last_lr.delivered_at_location, 
                        :description => (state == Lr::DELIVERED) ? "Delivered to #{last_lr.delivered_to_contact_name}" : (state == Lr::RTO) ? "Returned to #{last_lr.delivered_to_contact_name}" : "LR Closed / Canceled",
                        :lat => last_lr.delivery_lat, :lng => last_lr.delivery_lng
                        )
  end

  def construct_close_attrs(l)
    close_attrs = Hash.new.with_indifferent_access
    close_attrs["close_type"] = l.state
    close_attrs["occurred_at"] = l.updated_at
    close_attrs["reason_for_canceling"] = l.read_attribute(:reason_for_canceling)
    close_attrs["reason_for_canceling_additional_text"] = l.reason_for_canceling_additional_text
    close_attrs["transport_order_extension_attributes"] = {"reason_for_canceling_text"=> l.transport_order_extension.try(:reason_for_canceling_text)}

    return close_attrs
  end

  def construct_delivery_attrs(l)
    current_user = get_current_user || l.updater 
    deli_attrs = Hash.new
    deli_attrs["lr_contents_attributes"] = get_parent_lr_contents_attributes
    deli_attrs["delivered_to_contact_name"] = l.delivered_to_contact_name
    deli_attrs["delivered_at"] = l.delivered_at
    deli_attrs["delivered_at_location"] = l.delivered_at_location
    deli_attrs["delivery_notes"] = l.delivery_notes
    deli_attrs["is_pod_copy_received"] = l.is_pod_copy_received ? "true" : "false"
    deli_attrs["current_user_id"] = current_user.try(:id).to_s
 
    return deli_attrs
  end

  def get_parent_lr_contents_attributes
    child_contents = self.child_lrs.select(&:delivered?).
                 map(&:contents).flatten.
                 group_by{|c| [c.product_id,c.unit_type]} .
                 map { |k, v| [k, { units_delivered: v.map(&:units_delivered).map(&:to_f).sum,
                          units_damaged: v.map(&:units_damaged).map(&:to_f).sum }] }.to_h
    Hash.new.tap do |outer|
      self.contents.each_with_index do |c, index|
        to_be_delivered = c.units.to_f - c.units_delivered.to_f
        next if to_be_delivered <= 0.0

        child_hash = child_contents[[c.product_id,c.unit_type]] || {units_delivered: 0, units_damaged: 0}
       
        delivered = [child_hash[:units_delivered].to_f, c.units.to_f].min
        damaged = [child_hash[:units_damaged].to_f, delivered].min
        short = c.units.to_f - delivered
        
        outer[index.to_s] = {"units"=>"#{c.units}", "units_delivered"=>"#{delivered}", "units_damaged"=>"#{damaged}", "units_short"=>"#{short}", "id"=>"#{c.id}"}
        
        child_hash[:units_delivered] -= delivered
        child_hash[:units_damaged] -= damaged     
      end
    end
  end

   def construct_return_attrs(l)
    cu = l.service_provider.users.first
    ret_attrs = Hash.new
    ret_attrs["delivered_to_contact_name"] = l.delivered_to_contact_name
    ret_attrs["delivered_at"] = l.delivered_at
    ret_attrs["delivered_at_location"] = l.delivered_at_location
    ret_attrs["delivery_reported_by"] = l.delivery_reported_by
    ret_attrs["delivery_lat"] = l.delivery_lat
    ret_attrs["delivery_lng"] = l.delivery_lng
    ret_attrs["current_user_id"] = cu.try(:id).to_s
    
    return ret_attrs
  end

  def validate_delivery_slot(attrs)
    attrs = attrs.inject({}){|h,(k,v)| h[k.to_sym] = v; h}
    return false if attrs[:appointment_slot_id].blank? || attrs[:appointment_slot_date].blank?
    
    slot = AppointmentSlot.find_by_id(attrs[:appointment_slot_id])
    return false if slot.blank? 
    
    company_ids = [consignee_company_id, shipper_id, service_provider_id].compact
    appmnt_date = attrs[:appointment_slot_date]
    appmnt_date = Time.zone.parse(appmnt_date.to_s) unless appmnt_date.respond_to?(:in_time_zone)
    
    company_ids.include?(slot.company_id) &&
      slot.is_active?(appmnt_date) &&
      provided_service_option.try(:calendar).present? &&
      provided_service_option.calendar.open_on_day?(appmnt_date)
  end
  def update_delivery_slot!(attrs, e_attrs={}, _blank_out=false)
   attrs = attrs.inject({}){|h,(k,v)| h[k.to_sym] = v; h}
    return false if !_blank_out && (attrs[:appointment_slot_id].blank? || attrs[:appointment_slot_date].blank? || !validate_delivery_slot(attrs))
    return true if attrs[:appointment_slot_date] == transport_order_extension.try(:appointment_slot_date) && attrs[:appointment_slot_id] == transport_order_extension.try(:appointment_slot_id)
    if create_or_update_transport_order_extension!(attrs)
      remove_appointment_hold if hold_for_type("Delivery Appointment").present?
      if transport_order_extension.try(:transport_order).try(:events).try(:last).try(:event_type) == "DELIVERY_APPOINTMENT" 
        description = display_delivery_appointment_slot.present? ? 
          "Modified to #{display_delivery_appointment_slot}"  + "( #{display_delivery_appointment_slot_company})" : "Removed"
      elsif display_delivery_appointment_slot.present?
        description = "Scheduled to #{display_delivery_appointment_slot}"  + " (#{display_delivery_appointment_slot_company})" 
      else
        return true
      end
      description += ", Notes :- #{e_attrs[:notes]}" if e_attrs[:notes].present?
      create_general_event({description: description}, Event::DELIVERY_APPOINTMENT)
      true
    else
      false
    end
  end

  def remove_appointment_hold
    if hold_for_type("Delivery Appointment").try(:destroy)
      event_attrs = { description: ConsignmentHold.release_event_description("Delivery Appointment"),
                      event_location_facility_id: current_location_facility_id }
      create_general_event(event_attrs, Event::RELEASED_FROM_HOLD)
    end
  end

  def lr_count
    requestable.is_a?(Manifest) ? requestable.try(:lr_count) : 1
  end

  def additional_stops
    0
  end

  def current_position
    return current_location_facility.try(:coordinate).try(:latlng).to_a.join(',') if current_location_facility.present?
    lte = last_tracking_event
    [lte.try(:lat), lte.try(:lng)].compact.join(',').presence || lte.try(:event_location_facility).try(:coordinate).try(:latlng).to_a.join(',')
  end

  def pod_propagatable_documents
    [outsourced_from_lr, secondary_transport_order, last_mile_parent_lr, from_challan,parent_lr, requestable].compact.uniq.select { |tr| tr.respond_to?(:record_pod_event!) }
  end

  def can_edit_ready_for_pickup_at?
    !canceled? && outsourced_from_lr_id.blank? && requestable.blank? && edit_charge?
  end

  def update_ready_for_pickup_at(new_ready_for_pickup_at)
    return unless new_ready_for_pickup_at.present? && can_edit_ready_for_pickup_at?
    Lr.shipx_transaction do
      old_ready_for_pickup_at = ready_for_pickup_at.try(:strftime, '%d-%b-%Y %I:%M %p')
      update_attributes!(ready_for_pickup_at: new_ready_for_pickup_at)
      create_attributes_modified_event!("Ready For Pickup Date modified: #{old_ready_for_pickup_at} to #{new_ready_for_pickup_at}")
      created_event = events.where(event_type: CREATED).first
      if created_event.present? && created_event.occurred_at > new_ready_for_pickup_at
        created_event.update_attributes!(occurred_at: new_ready_for_pickup_at)
      end
    end
  end

  def can_change_lr_number?
    (!outsourced? || (outsourced_service_provider.present? && !outsourced_service_provider.shipx_customer?))
  end

  def change_lr_number(new_number)
    Lr.transaction do
      lr = outsourced_lr.presence || self
      create_general_event({description: "Lr Number modified from #{lr.number} to #{new_number}"})
      lr.update_attributes!(number: new_number)
      if lr.is_a?(Lr)
        synch_lr = lr.try(:last_mile_child_lr).presence || lr.secondary_transport_order.presence
        if synch_lr.is_a?(Lr) && synch_lr.present?
          synch_lr.update_attributes!(invoice_number: "Lr# #{new_number}")
          synch_lr.consignment_invoice.first.update_attributes!(invoice_number: "Lr# #{new_number}") if synch_lr.consignment_invoice.present?
        end
      end
      true
    end
  end 

  def save_with_update_invoice(date=nil, slot=nil)
    Lr.shipx_transaction do
      save_with_update_invoice!(date, slot)
    end
  end

  def save_with_update_invoice!(date=nil,slot=nil)
    Lr.transaction do
      save!
      if self.internal? && self.consignment_invoice.blank?
        self.consignment_invoice.create!(lr_id: self.id ,invoice_date: self.ready_for_pickup_at.presence||Time.current, invoice_number:  self.number)
      end
      update_invoice_number! if consignment_invoice.present?
      date = Date.parse(date) if date.present? && date.is_a?(String)
      self.update_delivery_slot!({appointment_slot_date: date.to_date, appointment_slot_id: slot.to_i}) if date.present? && slot.present?
    end
  end

  def for_api_create_and_add_to_manifest!(manifest, dispatch_date=nil)
    return false if manifest.blank?
    Lr.transaction do
      unless self.belongs_to_generic_trip
        if consignor_address.blank?
          raise ShipxException.new("Origin should be selected", self) if manifest.try(:lane).try(:consider_pickup_points_only_consignor?).present?        
        elsif consignor_city.blank?
          f = consignor_address
          self.assign_attributes({consignor_address_line1: f.address_line1, consignor_address_line2: f.address_line2, consignor_address_line3: f.address_line3,
                                consignor_city: f.city, consignor_state: f.state, consignor_pin: f.pin, consignor_company_id: f.company_id, consignor_company_name: f.company.name})
        end

        if consignee_address.blank?
          raise ShipxException.new("Destination should be selected", self) if manifest.try(:lane).try(:consider_drop_points_only_consignee?).present?        
        elsif consignee_city.blank?
          f = consignee_address
          self.assign_attributes({consignee_address_line1: f.address_line1, consignee_address_line2: f.address_line2, consignee_address_line3: f.address_line3,
                                consignee_city: f.city, consignee_state: f.state, consignee_pin: f.pin, consignee_company_id: f.company_id, consignee_company_name: f.company.name})
        end
      end
      self.save
      return { message: self.errors.full_messages } if self.errors.full_messages.present? and self.save == false
      if self.save
        self.transport_order_extension.update_attributes!(ops_reference: GENERIC_TRIP) if manifest.is_generic_trip?
        manifest.add_lrs!([self.id], consignor_address_id)
        
        if manifest.dispatched? && dispatch_date.present?
          dispatch_attributes = self.send(:get_dispatch_attributes, Time.zone.parse(dispatch_date))
          dispatch_attributes[:description] = "Dispatched while adding to manifest (#{manifest.number})"
          self.dispatch!(dispatch_attributes, create_event=true, manifest_id=self.id, force_dispatch=false)
          manifest.update_manifest_lr_status(dispatch_attributes[:occurred_at], self.id)
        end
        true
      end
    end
  end

  def create_and_add_to_manifest!(manifest, dispatch_date=nil)
    return false if manifest.blank?
    Lr.transaction do
      unless self.belongs_to_generic_trip
        if consignor_address.blank?
          raise ShipxException.new("Origin should be selected", self) if manifest.try(:lane).try(:consider_pickup_points_only_consignor?).present?        
        elsif consignor_city.blank?
          f = consignor_address
          self.assign_attributes({consignor_address_line1: f.address_line1, consignor_address_line2: f.address_line2, consignor_address_line3: f.address_line3,
                                consignor_city: f.city, consignor_state: f.state, consignor_pin: f.pin, consignor_company_id: f.company_id, consignor_company_name: f.company.name})
        end

        if consignee_address.blank?
          raise ShipxException.new("Destination should be selected", self) if manifest.try(:lane).try(:consider_drop_points_only_consignee?).present?        
        elsif consignee_city.blank?
          f = consignee_address
          self.assign_attributes({consignee_address_line1: f.address_line1, consignee_address_line2: f.address_line2, consignee_address_line3: f.address_line3,
                                consignee_city: f.city, consignee_state: f.state, consignee_pin: f.pin, consignee_company_id: f.company_id, consignee_company_name: f.company.name})
        end
      end
      self.save!
      self.transport_order_extension.update_attributes!(ops_reference: GENERIC_TRIP) if manifest.is_generic_trip?
      manifest.add_lrs!([self.id], consignor_address_id)

      if manifest.dispatched? && dispatch_date.present?
        dispatch_attributes = self.send(:get_dispatch_attributes, Time.zone.parse(dispatch_date))
        dispatch_attributes[:description] = "Dispatched while adding to manifest (#{manifest.number})"
        self.dispatch!(dispatch_attributes, create_event=true, manifest_id=self.id, force_dispatch=false)
        manifest.update_manifest_lr_status(dispatch_attributes[:occurred_at], self.id)
      end
      true
    end
  end

  def for_api_create_and_add_to_manifest!(manifest, dispatch_date=nil)
    return false if manifest.blank?
    Lr.transaction do
      unless self.belongs_to_generic_trip
        if consignor_address.blank?
          raise ShipxException.new("Origin should be selected", self) if manifest.try(:lane).try(:consider_pickup_points_only_consignor?).present?        
        elsif consignor_city.blank?
          f = consignor_address
          self.assign_attributes({consignor_address_line1: f.address_line1, consignor_address_line2: f.address_line2, consignor_address_line3: f.address_line3,
                                consignor_city: f.city, consignor_state: f.state, consignor_pin: f.pin, consignor_company_id: f.company_id, consignor_company_name: f.company.name})
        end

        if consignee_address.blank?
          raise ShipxException.new("Destination should be selected", self) if manifest.try(:lane).try(:consider_drop_points_only_consignee?).present?        
        elsif consignee_city.blank?
          f = consignee_address
          self.assign_attributes({consignee_address_line1: f.address_line1, consignee_address_line2: f.address_line2, consignee_address_line3: f.address_line3,
                                consignee_city: f.city, consignee_state: f.state, consignee_pin: f.pin, consignee_company_id: f.company_id, consignee_company_name: f.company.name})
        end
      end
      self.save
      return { message: self.errors.full_messages } if self.errors.full_messages.present? and self.save == false
      if self.save
        self.transport_order_extension.update_attributes!(ops_reference: GENERIC_TRIP) if manifest.is_generic_trip?
        manifest.add_lrs!([self.id], consignor_address_id)
        
        if manifest.dispatched? && dispatch_date.present?
          dispatch_attributes = self.send(:get_dispatch_attributes, Time.zone.parse(dispatch_date))
          dispatch_attributes[:description] = "Dispatched while adding to manifest (#{manifest.number})"
          self.dispatch!(dispatch_attributes, create_event=true, manifest_id=self.id, force_dispatch=false)
          manifest.update_manifest_lr_status(dispatch_attributes[:occurred_at], self.id)
        end
        true
      end
    end
  end

  def pickup_attempt_reason_code
    CategoryCode.find_by_id(transport_order_extension.try(:pickup_attempt_reason_code_id)).try(:name)
  end

  def delivery_map_location
    d_event = events.where(event_type: Event::DELIVERED).last

    if d_event.present?
      act_dl = case 
        when d_event.lat.present? && d_event.lng.present? then {position: [d_event.lat, d_event.lng]}
        when d_event.event_location_facility.present? then {position: d_event.event_location_facility.coordinate.try(:latlng)}
        else {address: d_event.event_location}
      end.merge({title: "Delivered Location", icon: 'http://maps.google.com/mapfiles/ms/icons/red-dot.png'})

      expect_dl = case 
        when consignee_address.present? then {position: consignee_address.coordinate.try(:latlng)}
        else {address: consignee_address_text}
      end.merge({title: "Consignee Location", icon: 'http://maps.google.com/mapfiles/ms/icons/green-dot.png'})
      [act_dl, expect_dl]
    else
      {}
    end
  end

  def create_delete_analytics_job
    return unless Rails.application.config.analytics_enabled && shipx_customer.try(:analytics_enabled?)
    return unless self.id == analytics_lr.id
    AnalyticsJob.create(entity_id: self.id, entity_type: 'TransportOrder', shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::DELETE_OPEN, true_entity_type: 'Lr')
  end

  def send_later_analytics_jobs_for_related_models_for_lr
    #sidekiq
    if SidekiqWorker.is_worker_active?(TriggerAnalyticsLrWorker)
      Rails.logger.info("lr---TriggerAnalyticsWorker---")
      TriggerAnalyticsLrWorker.perform_in(20.seconds, self.id)
      Rails.logger.info("lr---trigger_analytics_jobs_for_related_models_for_lr---")
    else
      self.send_later(:trigger_analytics_jobs_for_related_models_for_lr)
    end
  end 

  def trigger_analytics_jobs_for_related_models_for_lr
    consignment_invoice.map(&:trigger_analytics_job)
    pod&.trigger_analytics_job
    internal_consignment_pods.map(&:pod).map(&:trigger_analytics_job)
    deps_incidents.map(&:trigger_analytics_job)
  end


  def trigger_analytics_job_for_analytics_lr
    return unless Rails.application.config.analytics_enabled && analytics_lr.try(:needs_analytics_trigger?)
    analytics_lr.try(:trigger_analytics_job)
  end

  def analytics_lr
    @analytics_lr ||= requestable.respond_to?(:analytics_lr) ? requestable.analytics_lr : self
  end

  def needs_analytics_trigger?
    Rails.application.config.analytics_enabled && !@analytics_job_triggered && shipx_customer.try(:analytics_enabled?)
  end

  def trigger_analytics_job
    return unless needs_analytics_trigger?
    analytics_jobs.create!(shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::OPEN, true_entity_type: :Lr)
    @analytics_job_triggered = true
  end

  def trigger_analytics_job_for_pod_propagatable_documents
    related_lrs = [self]
    related_lrs += self.pod_propagatable_documents if self.pod_propagatable_documents.present?
    related_lrs.select{|lr| lr.respond_to?(:trigger_analytics_job_for_analytics_lr)}.map{|lr| lr.trigger_analytics_job_for_analytics_lr }
  end

  def is_master_to_pay?
    return @is_master_to_pay if @is_master_to_pay.present?
    @is_master_to_pay = primary_lr_value_of(:to_pay?)
  end

##########################

  def shipx_customer_id
    shipx_customer.id
  end

  def shipx_customer_name
    shipx_customer.name
  end
  
  def pickup_attempt_count
    transport_order_extension.try(:pickup_attempt_count).to_i
  end

  def delivery_attempt_count
    transport_order_extension.try(:delivery_attempt_count).to_i 
  end

  def last_event_type
    last_event.try(:event_type)
  end

  def current_location_facility_name
  #  current_location_facility.try(:name)
    Facility.find_by_id(current_location_facility_id).try(:name) if current_location_facility_id.present?
  end

  def current_location_facility_code
    Facility.find_by_id(current_location_facility_id).try(:code) if current_location_facility_id.present?
  end  

  def pickup_branch_code
    serving_facility_at_origin.try(:code)
  end

  def pickup_branch_facility_id
    serving_facility_at_origin.try(:id)
  end

  def pickup_branch_facility_name
    serving_facility_at_origin.try(:name)
  end

  def pickup_branch
    serving_facility_at_origin
  end

  def delivery_branch
    serving_facility_at_destination
  end

  def delivery_branch_code
    serving_facility_at_destination.try(:code)
  end

  def delivery_branch_facility_id
    serving_facility_at_destination.try(:id)
  end

  def delivery_branch_facility_name
    serving_facility_at_destination.try(:name)
  end

  def delivery_challan
    # used in analytics
    challan.presence || last_delivery_lane_manifest.try(:challan)
  end

  def delivery_challan_id
    delivery_challan.try(:id)
  end

  def analytics_attached_vehicle_order_id
    attached_vehicle_order_id.presence || manifests.map(&:trip_order).compact.map(&:attached_vehicle_order_id).compact.first unless automatic_charge_computation_required?
  end

  def a_delivery_vehicle_number
    #a_ 
    delivery_challan.try(:vehicle).try(:registration_number)
  end

  def delivery_vehicle_type
    delivery_challan.try(:truck_category).try(:name)
  end

  def delivery_vehicle_number
    delivery_challan.try(:vehicle).try(:registration_number)
  end

  def delivery_driver_name
    delivery_challan.try(:driver_name)
  end

  def delivery_driver_mobile_number
    delivery_challan.try(:driver_mobile_number)
  end
 
  def delivery_trip_number 
    last_delivery_lane_manifest.try(:number)
  end

  def delivery_trip_reference
    last_delivery_lane_manifest.try(:reference_number)
  end

  def active_manifest_number
    self.active_manifest.try(:number)
  end

  def active_manifest_type
    self.active_manifest.try(:lane_type)
  end

  def delivery_ba_name
    delivery_ba.try(:name)
  end

  def delivery_recorded_by_name
    events.select{ |ev| ev.event_type == "DELIVERED"}.last.try(:creator).try(:name)
  end
  
  def reached_delivery_location_at
    vehicle_arrived_at_destination_at.presence || secondary_transport_order.try(:vehicle_arrived_at_destination_at)
  end 

  def outsourced_or_self_lr
    outsourced_lr.present? ? outsourced_lr : self
  end

  def lr_issued_service_provider_id
    outsourced_or_self_lr.service_provider_id
  end

  def lr_issued_service_provider_name
    outsourced_or_self_lr.service_provider_name
  end 

  def ops_lr
    outsourced_lr.present? && outsourced_lr.service_provider.shipx_customer? ? outsourced_lr : self
  end

  METHODS_AVAILABLE_ON_OPS_LR = [:current_location_facility_id, :current_location_facility_name, :current_location_facility_code, 
                                 :previous_location_facility_id, :previous_location_facility_name, :previous_location_faciility_code, 
                                 :serving_facility_at_origin_id, :serving_facility_at_origin_name, :serving_facility_at_destination_id, 
                                 :serving_facility_at_destination_name, :delivery_challan_id, :vehicle_number, :vehicle_type, 
                                 :delivery_driver_name, :delivery_driver_mobile_number, :delivery_trip_number, :delivery_trip_reference,
                                 :delivery_ba_name, :pickup_trip_id, :line_haul_1_trip_id, :line_haul_2_trip_id, :line_haul_3_trip_id, 
                                 :delivery_trip_id, :serving_facility_at_origin_code, :serving_facility_at_destination_code,
                                 :a_delivery_vehicle_number, :delivery_vehicle_type]

  METHODS_AVAILABLE_ON_OPS_LR.each{|s| define_method("ops_lr_#{s}") {ops_lr&.send(s) } }

  (1..5).each do |num|
    define_method("hub_#{num}_facility_code") {ops_lr&.analytics_hub_hops[num-1]&.dig(:facility)&.code }
    define_method("hub_#{num}_facility_name") {ops_lr&.analytics_hub_hops[num-1]&.dig(:facility)&.name}
    define_method("hub_#{num}_unloaded_datetime") {ops_lr&.analytics_hub_hops[num-1]&.dig(:unloaded_datetime)}
    define_method("hub_#{num}_dispatched_datetime") {ops_lr&.analytics_hub_hops[num-1]&.dig(:dispatched_datetime)}
    define_method("hub_#{num}_vehicle_reached_for_loading_datetime") {ops_lr&.analytics_hub_hops[num-1]&.dig(:vehicle_reached_for_loading_datetime)}
    define_method("hub_#{num}_vehicle_reached_for_unloading_datetime") {ops_lr&.analytics_hub_hops[num-1]&.dig(:vehicle_reached_for_unloading_datetime)}
  end

  MASTER_LR_METHODS = [:serving_facility_at_origin_id, :serving_facility_at_origin_name, :serving_facility_at_origin_code,
                       :serving_facility_at_destination_id, :serving_facility_at_destination_name, :serving_facility_at_destination_code ]

  MASTER_LR_METHODS.each{|s| define_method("master_lr_#{s}") { master_lr&.send(s) }}

  def analytics_hub_hops
    return @analytics_hub_hops unless @analytics_hub_hops.nil?
    @analytics_hub_hops = []
    return @analytics_hub_hops if !manifest_lrs.present? || manifest_lrs.reject(&:delivery?).blank?
    (0...manifest_lrs.size).each do |num|
      manifest_lr = manifest_lrs[num]
      next_manifest_lr = manifest_lrs[num+1]
      veh_reach_at_for_unloading = manifest_lr.sub_manifest&.exit_planned_stop.try(:act_arrival_time)

      if @analytics_hub_hops.empty? && manifest_lr&.pickup? && !next_manifest_lr&.pickup?
        # First Hub. Get facility and unloaded datetime from last pick up. Dispatch time from next manifest lr (first line haul). Also possible that there 
        # is no pick up trip. Then next block will take care of it. 
        hash = {facility: manifest_lr&.unloaded_at_facility,
                unloaded_datetime: manifest_lr&.unloaded_at,
                dispatched_datetime: next_manifest_lr&.dispatched_at,
                vehicle_reached_for_loading_datetime: next_manifest_lr&.sub_manifest&.entry_planned_stop.try(:act_arrival_time),
                vehicle_reached_for_unloading_datetime: veh_reach_at_for_unloading}
        @analytics_hub_hops.push(hash)
      elsif @analytics_hub_hops&.size < 4 && manifest_lr&.line_haul? && !next_manifest_lr&.delivery?
        # Intermediatery hubs. Maximum hubs excluding pick up  hub (if any) is 4. Fill all hubs that you want to fill except last delivery hub. 
        # If there are more than 4 hubs, we will ignore them to keep one slot empty for delivery hub. So, there might be possibly big gap. Coded as designed.
        hash = {facility: manifest_lr&.unloaded_at_facility,
                unloaded_datetime: manifest_lr&.unloaded_at,
                dispatched_datetime: next_manifest_lr&.dispatched_at,
                vehicle_reached_for_loading_datetime: next_manifest_lr&.sub_manifest&.entry_planned_stop.try(:act_arrival_time),
                vehicle_reached_for_unloading_datetime: veh_reach_at_for_unloading}
        @analytics_hub_hops.push(hash)
      elsif manifest_lr&.line_haul? && next_manifest_lr.blank? && manifest_lr.unloaded_at_facility_id == self.serving_facility_at_destination_id
        # Last Hub: This should be delivery hub. Delivery trip yet to be created. Unload facility and Unload time will be from last line haul. dispatch should be nil
        hash = {facility: manifest_lr&.unloaded_at_facility,
                unloaded_datetime: manifest_lr&.unloaded_at,
                dispatched_datetime: nil,
                vehicle_reached_for_loading_datetime: nil,
                vehicle_reached_for_unloading_datetime: veh_reach_at_for_unloading}
        @analytics_hub_hops.push(hash)
      elsif manifest_lr&.line_haul? && next_manifest_lr&.delivery?
        # Last Hub: This should be delivery hub. Unload facility and Unload time will be from last line haul. Dispatched time from last delivery trip. 
        # If there are more than one delivery trip, we will ignore dispatch time for all other delivery trips considering only final one when delivery happened.
        hash = {facility: manifest_lr&.unloaded_at_facility,
                unloaded_datetime: manifest_lr&.unloaded_at,
                dispatched_datetime: manifest_lrs&.last.dispatched_at,
                vehicle_reached_for_loading_datetime: manifest_lrs&.last&.sub_manifest.try(:entry_planned_stop).try(:act_arrival_time),
                vehicle_reached_for_unloading_datetime: veh_reach_at_for_unloading}
        @analytics_hub_hops.push(hash)
      end
    end
    return @analytics_hub_hops
  end

  def outsourced_lr_service_provider_id
    outsourced_lr.try(:service_provider_id)
  end

  def outsourced_lr_service_provider_name
    outsourced_lr.try(:service_provider_name)
  end

  def outsourced_service_option
    outsourced_lr.try(:provided_service_name)
  end

  def previous_location_facility_id
    last_known_transit_point_id
  end

  def previous_location_facility_name
    last_known_transit_point&.name
  end

  def previous_location_facility_code
    last_known_transit_point&.code
  end

  def delivery_status
    return nil unless delivered?
    if shortage? && damaged?
      "shortage_and_damaged"
    elsif shortage?
      "shortage"
    elsif damaged?
      "damaged"
    else 
      "success"
    end
  end

  def delivery_delay_responsible
    return nil unless delivered?
    ["YES", "Y", "TRUE", "T"].include?(reason_for_delay_code&.reference_1&.to_s&.upcase) ? "External" : "Internal"
  end

  def eway_bill_details
    @eway_bill_details ||= consignment_invoice.
                            select{|ci| ci.eway_bill_number.present?}.
                            map{|ci| "#{ci.eway_bill_number}/#{ci.eway_bill_expiry_date.try(:strftime, "%Y-%m-%d")}"}.
                            uniq.join(", ")
  end

  def eway_bill_consolidated_status
    _statuses = consignment_invoice.map(&:eway_bill_status)
    _consolidated_status = case
                           when _statuses.include?(EwayApi::EWAY_REQ_VALIDATION_ERROR)     then EwayApi::EWAY_REQ_VALIDATION_ERROR
                           when _statuses.include?(EwayApi::EWAY_REQ_VERIFICATION_PENDING) then EwayApi::EWAY_REQ_VERIFICATION_PENDING
                           when _statuses.include?(EwayApi::EWAY_REQ_VERIFIED)             then EwayApi::EWAY_REQ_VERIFIED
                           when _statuses.include?(EwayApi::EWAY_CLOSED)                   then EwayApi::EWAY_CLOSED
                           else EwayApi::EWAY_NOT_REQ
                           end
    humanize_eway_status(_consolidated_status)
  end

  def humanize_eway_status(_status)
    _status.to_s.gsub(/^required_/,"").try(:humanize)
  end

  def eway_bill
    consignment_invoice.map{ |c| c.eway_bill_number if c.eway_bill_number.present? }.compact.join(',')
  end

  def consolidate_eway_bill
    consignment_invoice.map{ |c| c.consolidate_eway_bill_number if c.consolidate_eway_bill_number.present? }.compact.join(',')
  end 
  
  def eway_bill_expiry_date
    consignment_invoice.map{ |c| c.eway_bill_expiry_date if c.eway_bill_expiry_date.present? }.compact.join(',')
  end
    
  def origin_coordinate_lat
    origin_coordinate.try(:lat)
  end

  def origin_coordinate_lng
    origin_coordinate.try(:lng)
  end

  def actual_pickup_lat
    events.where(event_type: 'PICKED').last.try(:lat)
  end

  def actual_pickup_lng
    events.where(event_type: 'PICKED').last.try(:lng)
  end

  def eta_based_on
    outsourced_from_lr.try(:eta_based_on).presence ||
	    shipper.try(:eta_based_on).presence ||
	    service_provider.try(:eta_based_on).presence ||
	    Rails.application.config.default_eta_based_on
  end

  def eta_base_date
    date = nil
    if custom_eta_base_date.present?
      date = custom_eta_base_date
    elsif eta_based_on == "Actual Pickup Date"
      date = loading_finished_at.presence || dispatch_date
    elsif eta_based_on.blank? || eta_based_on == "Dispatch Date"
      date = dispatch_date
    end
    date = get_date_from_pickup_calendar(date) if date.present?
    date.presence || pickup_expected_at
  end

  def outsourced_original_eta
    outsourced_lr.try(:original_eta)
  end

  # find last event descriptionbased on occured_at
  def last_event_description
    last_event.try(:description)
  end

  # find last event sorted by id
  def latest_event_description
    events.last.try(:description)
  end
 
#  def delivered_units
#    contents.map(&:units_delivered).compact.inject(0, :+)
#  end

#  def damaged_units
#    contents.map(&:units_damaged).compact.inject(0, :+)
#  end

  def delivery_recorded_through
    transport_order_extension.try(:delivered_through)
  end

  def epod_status
    epod_attachment.present? ? "RECEIVED" : "NOT RECEIVED"
  end
  
  def epod_received_at
    epod_received_event_occurred_at
  end

  def physical_pod_status
    pod_received_event_occurred_at.present? ? "RECEIVED" : "NOT_RECEIVED"
  end

  def physical_pod_received_at
    pod_received_event_occurred_at
  end

  def pod_location_facility_code
    pod_events.last.try(:event_location_facility).try(:id)
  end

  def pod_location_facility_name
    pod_events.last.try(:event_location_facility).try(:name)
  end

  def cod_payment_mode
    cod_payment_details.present? && cod_payment_details[:payment_mode].presence || nil
  end

  def cod_ref1
    cod_payment_details.present? && cod_payment_details[:ref1].presence || nil
  end

  def cod_ref1_name
    cod_payment_details.present? && cod_payment_details[:ref1_name].presence || nil
  end

  def cod_ref2
    cod_payment_details.present? && cod_payment_details[:ref2].presence || nil
  end
  
  def cod_ref2_name
    cod_payment_details.present? && cod_payment_details[:ref2_name].presence || nil
  end

  def on_hold(hold_type)
    consignment_holds.detect { |h| h.hold_type.eql?(HOLD_DEF[hold_type]) }.present?
  end

  def on_permit_hold
    on_hold('permit')
  end

  def on_material_hold
    on_hold('material')
  end

  def on_discrepancy_hold
    on_hold('discrepancy')
  end

  def on_consignee_hold
    on_hold('consignee')
  end

  def current_holds
    consignment_holds.map(&:hold_type).join(',')
  end

  def expected_delivery_location_lat
    serving_facility_at_destination.try(:lat)
  end

  def expected_delivery_location_lng
    serving_facility_at_destination.try(:lng)
  end

  def delivery_lat_val
    events.where(:event_type => "DELIVERED" ).last.try(:lat)
  end

  def delivery_lng_val
    events.where(:event_type => "DELIVERED").last.try(:lng)
  end

  def distance_btwn_expected_and_actual_locations
    if expected_delivery_location_lng.present? && expected_delivery_location_lat.present?  && delivery_lat_val.present? && delivery_lng_val.present? 
      expected_loc = ShipX::GeoVector.new({:lat => expected_delivery_location_lat, 
                                              :lng => expected_delivery_location_lng})
      actual_loc = ShipX::GeoVector.new({:lat => delivery_lat_val, :lng => delivery_lng_val})
      distance = ShipX::GeoArc.new(expected_loc, actual_loc).length.to_f.round(4)
    else 
      return nil
    end
  end 

  def products_desc
    lr_contents.map{ |lrc| lrc.try(:product).try(:display_name) }.uniq.join(",")
  end

  def inventory_references
    lr_contents.map{ |lrc| lrc&.inventory_reference}.compact.uniq.join(",")
  end

  def pickup_trip_id
    manifests.detect{ |m| m.pickup? }.try(:challan).try(:id)
  end

  def line_haul_1_trip_id
    manifests.detect{ |m| !m.pickup? && !m.delivery? }.try(:challan).try(:id)
  end

  def line_haul_2_trip_id
    manifests.select{ |m| !m.pickup? && !m.delivery? }.second.try(:challan).try(:id)
  end

  def line_haul_3_trip_id
    manifests.select{ |m| !m.pickup? && !m.delivery? }.third.try(:challan).try(:id)
  end

  def delivery_trip_id
    manifests.select{ |m| m.delivery? }.last.try(:challan).try(:id)
  end
#########################

  def first_step_service_lane_is_valid?
    return true unless (created? || pickup_recorded?) && confirmed? && original_shipper.try(:shipment_should_have_service_lane?)
    master_lr.service_lane_id.present? || active_pickup_manifest.try(:is_out_for_pickup?)
  end

  def first_step_customer_charge_is_valid?
    return true unless (created? || pickup_recorded?) && confirmed? && original_shipper.try(:shipment_should_have_customer_rate?)
    foc? || master_lr.first_step_rated? || master_lr.attached_vehicle_with_contract? || master_lr.chargeable_list.first.try(:first_step_rated?)
    # master_lr.contract_id.present? || master_lr.attached_vehicle_id.present? || master_lr.challan.try(:attached_vehicle_id).present? || 
    # manifests.detect{|m| m.first_step_trip_order_check_for(self)}.present?
  end

  def first_step_vendor_charge_is_valid?
    return true unless (created? || pickup_recorded?) && confirmed? && original_shipper.try(:shipment_should_have_vendor_rate?)
    _challan = challan.is_a?(VehicleOrder) ? challan.secondary_transport_orders.last : challan.presence
    _challan = _challan.presence || (self.outsourced_from_lr_id.present? ? self : nil)
    if _challan.present?
      return true if _challan.service_provider.try(:shipx_customer?) #MLL Network senorio
      _challan.foc? || _challan.first_step_rated? || _challan.attached_vehicle.try(:contract_id).present?
    else
      manifests.first.present? && manifests.first.first_step_vendor_charge_is_valid?(nil)
    end
  end

  def attached_vehicle_with_contract?
    return true if attached_vehicle_order_id.present?
    return false if !is_full_load? || manifests.exists? || challan.try(:attached_vehicle_id).blank?
    vehicle = challan.attached_vehicle.try(:vehicle)
    provided_vehicle = vehicle.active_attached_vehicle_for(service_provider_id, shipper_id, challan.try(:attached_vehicle_order_date)).first if vehicle.present?
    provided_vehicle.try(:contract_id).present?
  end

  def first_step_common_errors(skip_eway_check=false)
    _errors = []
    _errors << 'Buy side Charge is Blank' unless first_step_vendor_charge_is_valid?
    _errors << 'Invoice# is Blank' unless can_print_lr?
    _errors << 'Invoice Value Blank' unless check_consignment_invoice_data
    _errors << 'Service Lane is Blank' unless first_step_service_lane_is_valid?
    _errors << 'Sell side Charge is Blank' unless first_step_customer_charge_is_valid?
    _errors << 'Eway Bill validation is incomplete' if !skip_eway_check && pending_eway_bill_validation?
    _errors << 'Lr Contains expired EWay Bills' if eway_process_required? && includes_expired_eway_bills?
    _errors
  end

  def pending_eway_bill_validation?
    master_lr.consignment_invoice.detect{ |ci| ci.pending_eway_bill_validation? }.present?
  end

  def first_step_lr_errors(skip_eway_check=false)
    _errors = first_step_common_errors(skip_eway_check)
    _errors << 'Buy side Charge is Blank' unless first_step_vendor_charge_is_valid?
    _errors << "Vehicle is on Hold." if vehicle_is_on_hold?
    _errors << "Challan is on Hold." if challan&.holds.present?
    _errors
  end

  def vehicle_is_on_hold?
    return false unless challan.present?
    return false unless challan.vehicle.present?
    challan.vehicle.subscribed_vehicle_for(challan.try(:shipper)).try(:holds).present?
  end

  def move_inprogress_attachments(inprogress_id, description=nil)
    Lr.transaction do
      attachment_inprogress = AttachmentInprogress.find_by_id(inprogress_id)
      _is_verified          = self.try(:number) == attachment_inprogress.try(:barcode).try(:to_s)
      _verified_by          = _is_verified ? Attachment::VERIFIED_BY_SYSTEM : nil

      attachment_inprogress.attachments.map{|a| a.attachable_id = self.id;     a.attachable_type= self.class.superclass.name;
                                                a.is_verified = _is_verified;  a.verified_by = _verified_by; a.save! }

      event_type = attachment_inprogress.attachments.detect(&:pod_event_type).try(:pod_event_type).presence || Event::POD_COPY_RECEIVED
      user_facility = User.find_by_id(attachment_inprogress.creator_id).try(:facility)
      unless description.present?
        description = case event_type
                      when Event::EPOD_COPY_RECEIVED
                        'EPOD Copy Received'
                      when Event::POD_COPY_RECEIVED
                        'POD Copy Received'
                      else
                        ''
                      end
      end
      record_pod_event!(user_facility, attachment_inprogress.creator_id, Time.now, description, event_type, true)
    end
  end

  def generate_pdf_and_send_email(email_ids, current_company, current_user, base_template=nil, print_format_name=nil)
    consignment = self.outsourced_lr.is_a?(Lr) ? self.outsourced_lr : self
    consignment.generate_barcode
    print_template_name = base_template.presence || consignment.print_template(current_company)
    email_subject = "#{TranstechHelper.email_prefix(self)} LR Number #{consignment.number}"
    file_name ="#{consignment.number}.pdf"
    attachments = Hash.new
    companies = [consignment.original_shipper_id, consignment.shipper_id, consignment.service_provider_id].compact
    attachments[file_name] = PdfHelper.generate_pdf(print_template_name, consignment.print_xml, companies, consignment.provided_service_name, Date.current, print_format_name)
    email_content = PdfHelper.generate_email_body(email_template, print_xml, companies)
    NotificationMailer.mail_with_attachments(self, email_ids, email_subject, email_content, attachments).deliver
    create_general_event({description: "LR emailed to: #{email_ids.join(', ')}", reported_by: current_user.name, creator_id: current_user.id })
  end

  def chargeable_list
    trip_orders = manifests.map(&:trip_order).compact

    if trip_orders.present? && trip_orders.count >= 1
      [trip_orders.map(&:attached_vehicle_order).compact.first.presence || trip_orders.first]
    elsif attached_vehicle_order.present?
      [attached_vehicle_order]
    elsif automatic_charge_computation_required?
      [self]
    else
      []
    end
  end

  def access_to_edit_payment_mode
    chargeable_list.empty? || chargeable_list.first == self
  end

  def geoarc_distance
    @geoarc_distance ||= arc.try(:length)
  end

  def facility_pair_distance
    return nil unless facility_pair.try(:origin_coordinate_id).present?
    facility_pair.map_distance
  end

  def google_api_distance
    return @google_api_distance if @google_api_distance.present?
    @google_api_distance = google_computed_distance || compute_google_api_distance
  end

  def distance_ran
    challan.try(:distance_ran)
  end

  def google_computed_distance
    transport_order_extension.try(:google_computed_distance)
  end

  def compute_google_api_distance
    return google_computed_distance if @google_api_distance_computed
    google_distance_for_lr = nil
    _origin                = origin_coordinate.try(&:latlng)
    _destination           = destination_coordinate.try(&:latlng)

    if _origin == _destination
      _origin      = consignor_address_text
      _destination = consignee_address_text
    elsif _origin.nil? || (requestable.is_a?(Lr) && requestable.consignor_company.is_consumer?)
      _origin      = consignor_address_text
    elsif _destination.nil? || (requestable.is_a?(Lr) && requestable.consignee_company.is_consumer?)
      _destination = consignee_address_text
    end

    return nil unless _origin.present? && _destination.present?
    return 0 if _origin == _destination

    Lr.transaction do
      @google_api_distance_computed = true
      distance_details = MultiDirectionCoder.directions(_origin, _destination, [], shipx_customer_id)
      google_distance_for_lr = distance_details.presence && distance_details[:total_trip_distances]
      if google_distance_for_lr.present? && transport_order_extension.present?
        transport_order_extension.update_attributes!(google_computed_distance: google_distance_for_lr)
      elsif google_distance_for_lr.present?
        self.create_transport_order_extension!(google_computed_distance: google_distance_for_lr)
      end
    end
    google_distance_for_lr
  end

  def received_by_consignee?
    received_by_consignee_event_occurred_at.present?
  end

  def is_reference_type1_valid?(_type)
    list = self.reference_type1_list.flatten.uniq.compact
    list.shift
    list.include?(_type)
  end

  def is_reference_type2_valid?(_type)
    list = self.reference_type2_list.flatten.uniq.compact
    list.shift
    list.include?(_type)
  end

  def delivery_ref1
    transport_order_extension.try(:delivery_ref1)
  end
  
  def get_truck_category_list
    service_provider_id = self.service_provider_id
    consignor_company_id = self.consignor_company_id
    consignee_company_id = self.consignee_company_id
    payment_mode = self.payment_mode
    shipper_id = if self.payment_mode == Lr::PREPAID || self.payment_mode == Lr::TO_BILL
                   self.consignor_company_id
                 elsif self.payment_mode == Lr::TO_PAY
                   self.consignee_company_id
                 else
                   self.consignor_company_id || self.consignee_company_id
                 end
    shipper = Company.find(shipper_id) if shipper_id.present?
    @truck_list = if shipper.respond_to?(:subscribed_truck_categories)
                    shipper.subscribed_truck_categories
                  elsif shipper.respond_to?(:serviced_truck_categories)
                    shipper.serviced_truck_categories
                  end
    is_service_provider_list_enable = true
    if self.shipper_id.present?             
      @shipper_subscribed_truck_list = self.shipper.truck_categories
      if @truck_list.present? && @shipper_subscribed_truck_list.present?
        shipper_truck_ids = @shipper_subscribed_truck_list.pluck(:truck_category_id)
        common_truck_id = shipper_truck_ids & @truck_list.pluck(:truck_category_id)
        if common_truck_id.blank?
          is_service_provider_list_enable = false 
        else
          @truck_list = @truck_list.where(truck_category_id: common_truck_id)
        end
      else
         @truck_list = @shipper_subscribed_truck_list
      end
    end

    if is_service_provider_list_enable == false
     @truck_list = []
    else 
     @truck_list = @truck_list.presence || service_provider.serviced_truck_categories
    end
    @truck_list.sort_by(&:max_weight).map { |s| [s.name, s.truck_category_id] }.unshift(["Select", nil])
  end

  def delivery_ref1_type
    transport_order_extension.try(:delivery_ref1_type)
  end

  def delivery_ref2
    transport_order_extension.try(:delivery_ref2)
  end

  def delivery_ref2_type
    transport_order_extension.try(:delivery_ref2_type)
  end

  def delivery_ref1_was
    transport_order_extension.try(:delivery_ref1_was)
  end

  def delivery_ref1_type_was
    transport_order_extension.try(:delivery_ref1_type_was)
  end

  def delivery_ref2_was
    transport_order_extension.try(:delivery_ref2_was)
  end

  def delivery_ref2_type_was
    transport_order_extension.try(:delivery_ref2_type_was)
  end

  def update_volume
    self.volume, self.volume_measure = get_volume_from_lr_contents
     #self.save!
  end

  def create_bulk_package_items(attrs)
    return false if attrs.blank?
    return false if attrs[:start].blank? && attrs.select{|k,v| k.to_s.include?("lr_content") && v[:start].present? }.blank?
    PackageItem.shipx_transaction do
      rem_lr_contents_unit_wise = display_lr_contents.map{|lc| (lc.no_of_packages - lc.package_items.size).times.map{|i|lc}}.flatten
      lr = rem_lr_contents_unit_wise.first.try(:lr)
      if attrs[:start].present? && attrs[:end].present?
        _start = attrs[:start].split(/[^\d]/).select(&:present?).last.to_i
        _end   = attrs[:end].split(/[^\d]/).select(&:present?).last.to_i
        (_start.._end).to_a.each_with_index do |label, index|
          label = attrs[:start].gsub(_start.to_s, label.to_s)
          lc = rem_lr_contents_unit_wise[index]
          lr.package_items.new(label: label, lr_content_id: lc.id, shipper_id: lr.shipper_id, service_provider_id: lr.service_provider_id) if lc.present?
        end
      else
        attrs.select{|k,v| k.include?("lr_content") && v[:start].present? && v[:end].present?}.each do |name, range|
          lr_contents_unit_wise = rem_lr_contents_unit_wise.select{|lc| lc.id == name.match(/\d+/)[0].to_i}
          _start = range[:start].split(/[^\d]/).select(&:present?).last.to_i
          _end   = range[:end].split(/[^\d]/).select(&:present?).last.to_i
          (_start.._end).to_a.each_with_index do |label, index|
            label = range[:start].gsub(_start.to_s, label.to_s)
            lc = lr_contents_unit_wise[index]
            lr.package_items.new(label: label, lr_content_id: lc.id, shipper_id: lr.shipper_id, service_provider_id: lr.service_provider_id) if lc.present?
          end
        end
      end
      lr.save!
    end
  end

  def payment_entity_detail
    "Lr: #{number.presence || id}"
  end
  
  def service_order_display_string
    payment_entity_detail
  end

  def fetch_latlng_from(_facility)
    return [] unless _facility.present?
    _facility.coordinate.try(:latlng)
  end

  def calculate_deviation_in_delivery_location
    d_event = events.where(event_type: Event::DELIVERED).last

    return nil unless d_event.present?
    act_delivery_latlng = (d_event.lat.present? && d_event.lng.present?) ? [d_event.lat, d_event.lng]
                                                                         : fetch_latlng_from(d_event.event_location_facility)
    org_delivery_latlng = fetch_latlng_from(consignee_address)

    distance_deviation  = arc_distance_between(act_delivery_latlng, org_delivery_latlng) 
  end

  def arc_distance_between(src, dest)
    return nil if src.blank? || dest.blank?
    geo_vector_1  = ShipX::GeoVector.new({:lat => src.first, :lng => src.last})
    geo_vector_2 = ShipX::GeoVector.new({:lat => dest.first, :lng => dest.last})
    ShipX::GeoArc.new(geo_vector_1, geo_vector_2).length
  end

  def compute_and_update_delivery_distance_deviation
    _distance = calculate_deviation_in_delivery_location
    return unless _distance.present?
    self.transport_order_extension.update_attributes(delivery_deviation_distance: _distance)
  end

  def delivery_deviation_distance
    transport_order_extension&.delivery_deviation_distance
  end

  def pickup_deviation_distance
    transport_order_extension&.pickup_deviation_distance
  end

  def delivery_by_package_scan?
    @delivery_by_package_scan ||= active_delivery_manifest.try(:delivery_by_package_scan?)
  end

  def update_packages_delivered!(attrs)
     return false if attrs.blank?
     return false unless delivery_by_package_scan? || outsourced_lr.try(:delivery_by_package_scan?)
    Lr.transaction do
      attrs = attrs.group_by{|_rec| _rec["is_damaged"]}
      package_items.where(label: attrs["true"].map{|_rec| _rec["label"]}).update_all(is_damaged: true, is_delivered: true) if attrs["true"].present?
      package_items.where(label: attrs["false"].map{|_rec| _rec["label"]}).update_all(is_delivered: true) if attrs["false"].present?
      contents.each do |_lc|
        damaged_units = _lc.package_items.select(&:is_damaged?).size
        delivered_units = _lc.package_items.select(&:is_delivered?).size
        _lc.update_attributes!(units_damaged: damaged_units, units_delivered: delivered_units, units_short: _lc.units - delivered_units)
      end
      true
    end
  end

  def no_of_delivered_packages
    number_of_damaged_and_short_packages[SHORT].to_i + display_package_items.select(&:is_delivered?).size
  end

  def publish_original_eta
    publish_eta_date(original_eta)
  end

  def publish_current_eta
    publish_eta_date(current_eta)
  end

  def publish_eta?
    return true if eta_based_on == "Ready For Pickup Date" && ready_for_pickup_at.present?
    return true if eta_based_on == "Actual Pickup Date" && (loading_finished_at.present? || dispatch_date.present?)
    return true if eta_based_on == "Dispatch Date" && dispatch_date.present?
    return false
  end

  def belongs_to_generic_trip?
    self.transport_order_extension.try(:ops_reference) == GENERIC_TRIP
  end

  def is_org_dest_city_state_validate?(attrs)
    return true unless self.belongs_to_generic_trip
    is_org_valid  = attrs[:consignor_location_desc] == attrs[:lr][:consignor_city] + ', ' +attrs[:lr][:consignor_state]
    is_dest_valid = attrs[:consignee_location_desc] == attrs[:lr][:consignee_city] + ', ' +attrs[:lr][:consignee_state]

    return false if attrs[:consignor_location_desc].present? && !is_org_valid
    return false if attrs[:consignee_location_desc].present? && !is_dest_valid
    true
  end

  def indent_reference_number
    quote.try(:invoice_number)
  end

  def rto_request_event
    @rto_request_event ||= events.detect { |e| e.event_type == Event::REQUEST_RTO }
  end

  def rto_requested_at
    rto_request_event.present? ? rto_request_event.created_at : nil
  end

  def split_recorded_event
    @split_recorded_event ||= events.detect { |e| e.event_type == Event::SPLIT }
  end

  def split_recorded_at
    split_recorded_event.present? ? split_recorded_event.created_at : nil
  end

  def rto_recorded_event
    @rto_recorded_event ||= events.detect { |e| e.event_type == Event::RTO }
  end

  def rto_recorded_at
    rto_recorded_event.present? ? rto_recorded_event.created_at : nil
  end

  def dispatch_event
    @dispatch_event ||= events.detect { |e| e.event_type == Event::DISPATCHED }
  end

  def dispatch_event_created_at
    dispatch_event.present? ? dispatch_event.created_at : nil
  end

  def dispatch_recorded_by
    dispatch_event.present? ? dispatch_event.recorded_by : nil
  end

  def pickup_event
    @pickup_event ||= events.detect{ |e| e.event_type == Event::PICKED }
  end

  def pickup_date
    loading_finished_at.presence || nil
  end

  def pickup_event_created_at
    pickup_event.present? ? pickup_event.created_at : nil
  end

  def pickup_recorded_by
    pickup_event.present? ? pickup_event.recorded_by : nil
  end

  def created_at_in_24hr_format
    TranstechHelper.notify_date_24hr_Clock(created_at)
  end

  def consignment_value_in_float
    consignment_value.try(:to_f)
  end

  def total_charge_in_float
    total_charge.try(:to_f)
  end

  def pickup_attempt_reason_text
    return "" unless transport_order_extension&.pickup_attempt_count.to_i > 0

    transport_order_extension&.pickup_attempt_reason_code_id.present? &&
    CategoryCode.find_by_id(self.transport_order_extension.try(:pickup_attempt_reason_code_id)).try(:name).presence ||
    pickup_attempt_reason_text_from_event
  end

  def pickup_attempt_reason_text_from_event
    desc = events.where(event_type: Event::PICKUP_ATTEMPT).last&.description.to_s
    desc.gsub(/ - .*$/, "").presence || desc.gsub(/^ - /, '').presence || desc
  end

  def delivery_attempt_reason_text
    return "" unless transport_order_extension&.delivery_attempt_count.to_i > 0

    transport_order_extension&.delivery_attempt_reason_code_id.present? &&
    CategoryCode.find_by_id(self.transport_order_extension.try(:delivery_attempt_reason_code_id)).try(:name).presence ||
    delivery_attempt_reason_text_from_event
  end

  def delivery_attempt_reason_text_from_event
    desc = events.where(event_type: Event::DELIVERY_ATTEMPT_FAILED).last&.description.to_s
    desc.gsub(/ - .*$/, "").presence || desc.gsub(/^ - /, '').presence || desc
  end

  def create_pod_record(is_pod_copy_received, current_user_id, event_occured_at_time=nil)
    user_facility = User.find(current_user_id).try(:facility)
    
    status = is_pod_copy_received.to_s == "true" ? Pod::RECEIVED : Pod::INITIAL
    received_date = status == Pod::RECEIVED ? (event_occured_at_time.presence || Time.now) : nil
    created_at = event_occured_at_time.presence || Time.now
    
    company_id = fetch_pod_customer
    company_id = self.outsourced_from_lr.shipper.id if outsourced_from_lr_id.present?
    pod_branch_id = outsourced? ? outsourced_lr.delivery_branch.id : self.delivery_branch.id
    
    if status == Pod::RECEIVED && !self.pod.present?
      self.create_pod(status: status, customer_id: company_id, expected_branch_id: pod_branch_id, pod_branch_id: user_facility.id, current_branch_id: user_facility.id, creator_id: current_user_id, received_at_branch_date: received_date, created_at: created_at, clean_pod: true) 
      # create_pod_events(self.pod, current_user_id, user_facility, status, user_facility.id, self.pod.created_at) 
    elsif status == Pod::INITIAL
      self.create_pod(status: status, customer_id: company_id,  creator_id: current_user_id,expected_branch_id: pod_branch_id,pod_branch_id: pod_branch_id,created_at: created_at, clean_pod: nil) 
    end
  end

  def create_pod_events(pod, user_id, user_facility, status, event_location=nil, event_occured_at_time=nil)
    emr = EventMasterRecord.find_by_entity_type_and_name("POD", status)
    description = pod.fetch_description_pod(status)

    pod.events.create!(:creator_id => user_id,
                          :event_master_record_id => emr.try(:id),
                          :occurred_at => event_occured_at_time.presence || Time.now,
                          :location_type => 'event_facility',
                          :event_location_facility_id => event_location.presence || user_facility.try(:id),
                          :event_location => event_location.present? ? Facility.find(event_location).try(:name) : user_facility.try(:name),
                          :description => description)
  end

  def force_add_event(user, manifest, exit_facility_id=nil)
      if exit_facility_id.present?
        _exit_facility = Facility.find_by_id(exit_facility_id)
        _description = "LR #{number} is force added to Trip #{manifest.number}(unload at #{_exit_facility&.code.presence || _exit_facility&.name})."
      else
         _description = "LR #{number} is force added to Trip #{manifest.number}."
      end
      attrs = {
               creator_id: user.try(:id),
               occurred_at: Time.now,
               event_location_facility_id: current_location_facility_id.presence || user_facility.try(:id),
               event_location: current_location_facility.try(:full_name).presence || user_facility.try(:full_name),
               description: _description
              }
      create_general_event(attrs)
  end

  def fetch_pod_customer
    return shipper_id unless to_pay? || is_prepaid_lr?
    return consignor_company_id.presence || shipper_id if is_prepaid_lr?
    consignee_company_id.presence || shipper_id
  end

  def update_pod_record_status(current_user_id, emr, event_location=nil, event_occured_at_time=nil)   
    emr = EventMasterRecord.find_by_id(emr) unless emr.is_a?(EventMasterRecord)

    return unless [Event::POD_DISPATCH_TO_COMMERCIAL, Event::POD_COPY_RECEIVED_FOR_INVOICING, Event::POD_COPY_RECEIVED].include?(emr.name)
    return unless can_record_pod?

    user_facility = User.find(current_user_id).try(:facility) 
    status = emr == Event::POD_COPY_RECEIVED ? Pod::RECEIVED : Pod::INITIAL
    create_pod_record(status, current_user_id, event_occured_at_time) if self.pod.blank?
    
    pod = Pod.find(self.pod.id) if self.pod.present?
    if pod.present?
       attrs={}
       if emr.name == Event::POD_DISPATCH_TO_COMMERCIAL 
        attrs["status"] = Pod::IN_TRANSIT
        attrs["dispatched_date"] = pod.dispatched_date.presence || event_occured_at_time.presence || Time.now
        attrs["current_branch_id"] = nil
       elsif emr.name == Event::POD_COPY_RECEIVED_FOR_INVOICING
        attrs["status"] = Pod::RECEIVED_BY_COMMERCIAL
        attrs["received_by_commercial_date"] = pod.received_by_commercial_date.presence || event_occured_at_time.presence || Time.now
        attrs["current_branch_id"] = event_location.presence || user_facility.id
       elsif emr.name == Event::POD_COPY_RECEIVED 
        attrs["status"] = Pod::RECEIVED
        curr_pod_branch_id = pod.not_received? ? nil : pod.pod_branch_id
        attrs["pod_branch_id"]   = curr_pod_branch_id || event_location.presence || user_facility.id
        attrs["current_branch_id"] = event_location.presence || user_facility.id
        attrs["received_at_branch_date"]  = pod.received_at_branch_date.presence || event_occured_at_time.presence || Time.now
        attrs["clean_pod"] = true
       end
       self.pod.update_attributes!(attrs)
       create_pod_events(self.pod,current_user_id,user_facility,attrs["status"],event_location,event_occured_at_time) 
       self.pod.trigger_analytics_job
    end
  end

def validate_pod_status(emr_id)
   emr = EventMasterRecord.find(emr_id) if emr_id.present?

   return false if emr.nil?
   return true if self.pod.blank?

   return false if self.pod.status == Pod::IN_TRANSIT && emr.name == Event::POD_COPY_RECEIVED
   return false if self.pod.status == Pod::RECEIVED_BY_COMMERCIAL && (emr.name == Event::POD_COPY_RECEIVED || emr.name == Event::POD_DISPATCH_TO_COMMERCIAL)
   return false if self.pod.status == Pod::CLOSED && (emr.name == Event::POD_COPY_RECEIVED || emr.name == Event::POD_DISPATCH_TO_COMMERCIAL  || emr.name == Event::POD_COPY_RECEIVED_FOR_INVOICING)
   true
end

def cannot_receive_pod?
  return true if self.pod.present? && (self.pod.status == Pod::IN_TRANSIT || self.pod.status == Pod::RECEIVED_BY_COMMERCIAL || self.pod.status == Pod::CLOSED)
end

  def po_number
    self.try(:request).try(:number)
  end

  def po_order_date_time
    self.try(:request).try(:created_at)
  end

  def eway_bill_process_requirement
    self.shipper.try(:eway_bill_process_requirement)
  end

  def eway_process_required?
    shipper.try(:eway_process_required?)
  end

  def trigger_eway_bill_validation
    master_lr.consignment_invoice.select(&:pending_eway_bill_validation?).map(&:verify_eway_eligibility_and_trigger)
  end

  def trigger_eway_part_b_process
    if vendor_requires_ewb_ownership_transfer?
      consignment_invoice.select(&:eway_bill_verified?).map{|ci| ci.transfer_eway_ownership }
    else
      consignment_invoice.select(&:eway_bill_verified?).map{|ci| ci.create_eway_record_for_part_b_process }
    end
  end

  def vendor_requires_ewb_ownership_transfer?
    return latest_proc_challan&.service_provider&.requires_ewb_transfer?
  end

  def close_consignment_invoices
    consignment_invoice.where("eway_bill_status <> ?", EwayApi::EWAY_NOT_REQ).
                        reject(&:closed_for_eway_bill_processing?).
                        map{|ci| ci.update_attributes!(eway_bill_status: EwayApi::EWAY_CLOSED) }
  end

  def mark_eway_apis_as_do_not_process
    eway_apis.reject(&:processed?).reject(&:do_not_process?).map(&:mark_as_do_not_process)
  end

  def weight_and_volume_by_product_category
    content_by_category_hash = self.lr_contents.group_by(&:product_category_name)
    weight_volume_hash = content_by_category_hash.inject({}) { |h, (k, v)| h[k] = v.map { |lc| lc.weight_in_kgs_from_content.to_f}.sum, v.map { |lc| lc.volume_in_cft_from_content.to_f}.sum; h }
   end

  def put_on_eway_verification_hold(remarks="Pending Eway Bill validation")
    self.add_hold_status!({'hold_type'=>ConsignmentHold::EWAY_VALIDATION_HOLD, 'remarks'=>"#{remarks}- Auto added by system"})
  end

  def arrival_time_at_current_facility
    return @arrival_time_at_current_facility if @arrival_time_at_current_facility_fetched
    return nil unless current_location_facility_id.present?
    @arrival_time_at_current_facility_fetched = true
    @arrival_time_at_current_facility = events.where(event_type: Event::UNLOADED).select{ |e| e.event_location_facility_id == current_location_facility_id || e.event_location == current_location_facility.try(:full_name) }.sort_by(&:occurred_at).first.try(:occurred_at)
  end

  def contains_verified_eway?
    consignment_invoice.select(&:eway_bill_verified?).present?
  end

  def contains_non_verified_eway_bills?
    consignment_invoice.reject(&:eway_bill_verified?).present?
  end

  def can_edit_invoice_wrt_dispatch?
    return false if closed?
    return true unless dispatched?
    !eway_process_required? || contains_non_verified_eway_bills?
  end

  def is_eway_bill_process_exempted?
    consignment_invoice.map(&:exempt_eway_bill_process).all?
  end

  def exempt_eway_bill_process(attrs)
    _reason = CategoryCode.find_by_id(attrs["reason_code"]).try(:name)
    _notes = "Eway Bill Process exempted - #{_reason}"
    _notes += ": #{attrs['exempt_notes']}" if attrs["exempt_notes"].present?
    Lr.transaction do
      self.consignment_invoice.map{|ci| ci.update_attributes!(skip_ewb_hold_removal: false, exempt_eway_bill_process: true ) }
      create_general_event({description: "#{_notes}"})
    end
  end

  def can_override_eway_bill_process?
    !delivered? && eway_process_required? && !is_eway_bill_process_exempted? && contains_non_verified_eway_bills?
  end

  def can_remove_eway_hold?
    ci_statuses = self.consignment_invoice.pluck(:eway_bill_status).uniq
    self.consignment_holds.map(&:hold_type).include?(ConsignmentHold::EWAY_VALIDATION_HOLD) &&
      ci_statuses.reject{|st| [EwayApi::EWAY_REQ_VERIFIED, EwayApi::EWAY_NOT_REQ].include?(st) }.blank?
  end

  def update_shipper(attrs, event_description)
    TransportOrder.shipx_transaction do
      self.update_attributes!(attrs[:lr])
      self.create_or_update_transport_order_extension!(attrs["toe"]) if  attrs["toe"].present?
      self.create_general_event({description: event_description})
      consignment_invoice.map{|ci| ci.update_attributes!(eway_bill_status: nil) } unless self.dispatched? || self.delivered?
      # Updating eway status on shipper change - before save in ci updates the correct status accordingly - Subash
    end
  end

  def delivery_feedback_required?
    delivered? && service_provider.try(:customer_delivery_feedback_required?)
  end

  def delivery_checklist
    return @delivery_checklist if @delivery_checklist_fetched
    @delivery_checklist_fetched = true
    @delivery_checklist = CheckListHeader.active_checklist_for("Delivery Feedback", user=nil, facility_id=nil, company_id=service_provider_id)
  end

  def delivery_feedback_response
    return @delivery_feedback_response if @delivery_feedback_fetched
    @delivery_feedback_fetched = true
    @delivery_feedback_response = CheckListResponseHeader.last_checklist_response_for("Delivery Feedback", self)
  end

  def delivery_feedback_recorded?
    delivery_feedback_response.present?
  end

  def delivery_feedback_created_time
    delivery_feedback_response.try(:created_at)
  end

  def create_delivery_feedback_event(user)
     self.events.create!(:creator_id => user.try(:id),
                            :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::DELIVERY_FEEDBACK).try(:id),
                            :occurred_at => Time.now,
                            :reported_by => user.try(:name).presence || consignee_name,
                            :event_location_facility_id => nil,
                            :description => "Delivery Feedback collected."
                            )
  end

  def build_deps_incident(deps_incidents_attrs, package_labels, user, units=nil, deps_images={})
    begin
     Lr.shipx_transaction do
      _deps = self.deps_incidents.create!(deps_incidents_attrs)
      if units.to_i > 0
        package_count = 0
        (1..units.to_i).to_a.each do |i|
          package_count += 1
          label = ("DEPS" + "%09d%03d" % [_deps.id, package_count])
          _deps_details = _deps.deps_incident_details.create!(package_label: label, is_new_label_generated: true)
        end
      else
        package_labels.each{|pac| _deps.deps_incident_details.create!(package_label: pac) unless _deps.deps_incident_details.map(&:package_label).include? pac} if package_labels.present?
      end
      if deps_images.present?
        deps_atts = {}
        deps_images.each{|l| deps_atts = deps_atts.merge(JSON.parse(l))}
        deps_atts.each{|k,v| 
          _deps.attachments.build(:document => self.parse_image_data(v), :document_type => Attachment::DEPS_DOCUMENT_TYPE).save!
        }
      end
      if self.can_record_hold_for_deps?
        self.consignment_holds.new(hold_type: ConsignmentHold::HOLD_ON_DISCREPANCY).save!
      end
      create_deps_general_event(_deps, user)
     end
    rescue => e
       errors.clear
       errors.add(:base, e.message)
       false
     end
  end 

  def parse_image_data(base64_image)
    referer, filename, org_content_type, attr_name, = base64_image[0..3]
    base64_image = base64_image[4..-1].join(',')
    in_content_type, encoding, string = base64_image.split(/[:;,]/)[1..3]
    ref = referer.gsub!('update', 'record')
    @referer = ref.presence || referer
    @tempfile = Tempfile.new(filename)
    @tempfile.binmode
    @tempfile.write Base64.decode64(string)
    @tempfile.rewind
    # for security we want the actual content type, not just what was passed in
    # content_type = `file --mime -b #{@tempfile.path}`.split(";")[0]
    content_type = MIME::Types.type_for("#{filename}").first.content_type
    headers      = "Content-Disposition: form-data; name=\"#{attr_name}\"; filename=\"#{filename}\"\r\nContent-Type: #{org_content_type}\r\n"

    # we will also add the extension ourselves based on the above
    # if it's not gif/jpeg/png, it will fail the validation in the upload model
    extension = content_type.match(/gif|jpeg|png/).to_s
    ActionDispatch::Http::UploadedFile.new({
      headers: headers,
      tempfile: @tempfile,
      content_type: content_type || org_content_type,
      filename: filename
    })
  end

  def create_deps_general_event(_deps, user)
     attrs = {
              creator_id: user.try(:id),
              occurred_at: Time.now,
              event_location_facility_id: user.facility.try(:id),
              event_location: user.facility.try(:full_name),
              description: "DEPS - ##{_deps.id} - #{_deps.incident_type} Incident recorded."
                }
      create_general_event(attrs)
  end

  def close_deps_general_event(_deps, user)
         attrs = {
              creator_id: user.try(:id),
              occurred_at: Time.now,
              event_location_facility_id: user.facility.try(:id),
              event_location: user.facility.try(:full_name),
              description: "DEPS ##{_deps.id} #{_deps.incident_type} Incident is Closed. (#{_deps.reason_for_deps_closing})"
                } 
      create_general_event(attrs)
  end

  def origin_data_for_lane_matching_for_delivery
    delivery_branch_data_for_lane_matching
  end

  def destination_data_for_lane_matching_for_pickup
    pickup_branch_data_for_lane_matching
  end

  def distance_for_pickup
    geoarc_distance_for_pickup
  end

  def distance_for_drop
    geoarc_distance_for_drop
  end

  def distance_ran_for_pickup
    nil
  end
  
  def distance_ran_for_drop
    nil
  end

  def geoarc_distance_for_pickup
    pickup_arc.try(:length).to_f
  end

  def geoarc_distance_for_drop
    delivery_arc.try(:length).to_f
  end

  def google_api_distance_for_pickup
    return @google_api_distance_for_pickup if @google_api_distance_for_pickup_fetched
    @google_api_distance_for_pickup_fetched = true

    _origin                = origin_coordinate.try(:latlng)
    _destination           = serving_facility_at_origin.try(:coordinate).try(:latlng)

    if _origin == _destination
      _origin      = consignor_address_text
    elsif _origin.nil? || (requestable.is_a?(Lr) && requestable.consignor_company.is_consumer?)
      _origin      = consignor_address_text
    end

    return nil unless _origin.present? && _destination.present?
    return 0 if _origin == _destination

    distance_details       = MultiDirectionCoder.directions(_origin, _destination, [], shipx_customer_id)
    @google_api_distance_for_pickup = distance_details.presence && distance_details[:total_trip_distances]
  end

  def google_api_distance_for_drop
    return @google_api_distance_for_drop if @google_api_distance_for_drop_fetched
    @google_api_distance_for_drop_fetched = true

    _origin                = serving_facility_at_destination.try(:coordinate).try(:latlng)
    _destination           = destination_coordinate.try(&:latlng)

    if _origin == _destination
      _destination = consignee_address_text
    elsif _destination.nil? || (requestable.is_a?(Lr) && requestable.consignee_company.is_consumer?)
      _destination = consignee_address_text
    end

    return nil unless _origin.present? && _destination.present?
    return 0 if _origin == _destination

    distance_details       = MultiDirectionCoder.directions(_origin, _destination, [], shipx_customer_id)
    @google_api_distance_for_drop = distance_details.presence && distance_details[:total_trip_distances]
  end

  def facility_pair_distance_for_pickup
    return nil unless pickup_facility_pair.try(:origin_coordinate_id).present?
    pickup_facility_pair.map_distance
  end

  def facility_pair_distance_for_drop
    return nil unless drop_facility_pair.try(:origin_coordinate_id).present?
    drop_facility_pair.map_distance
  end

  def distance_with_planned_stops
    dist = 0
    if requestable.is_a?(Manifest)
      planned_stops = requestable.try(:planned_stops)
      planned_stops.each{ |ps| dist += ps.distance_to_next_stop.to_f } if planned_stops.present?
    else
      dist = arc.try(:distance)
    end
    dist
  end

  def vo_challan
    challan.is_a?(VehicleOrder) ? challan.challan : nil
  end

  def can_eta_be_auto_recomputed?
    !closed? && shipper.try(:auto_recompute_eta?) && provided_service.auto_recompute_eta?
  end

  def create_serving_facility_changed_event
    return nil unless serving_facility_changed_manually || (!service_lane_id_was.nil? && service_lane_id_previously_changed?)
    
    if self.serving_facility_at_origin_id_previously_changed? && self.serving_facility_at_destination_id_previously_changed?
     
     old_origin_id = self.serving_facility_at_origin_id_previous_change.first
     old_origin_branch = Facility.where(id: old_origin_id).last
     #new code 
     old_destination_id = self.serving_facility_at_destination_id_previous_change.first   
     #old code previous_change was added
     #old_origin_id = self.serving_facility_at_origin_id_change.first
     old_destination_branch = Facility.where(id: old_destination_id).last
    _description = "Pickup branch changed from (#{old_origin_branch.try(:name)}) to (#{serving_facility_at_origin.try(:name)}) and Delivery branch changed from (#{old_destination_branch.try(:name)}) to (#{serving_facility_at_destination.try(:name)})."
    elsif self.serving_facility_at_origin_id_previously_changed?
     old_origin_id = self.serving_facility_at_origin_id_previous_change.first
     old_origin_branch = Facility.where(id: old_origin_id).last
    _description = "Pickup branch changed from (#{old_origin_branch.try(:full_name)}) to (#{serving_facility_at_origin.try(:full_name)})."
    else
     old_destination_id = self.serving_facility_at_destination_id_previous_change&.first
     old_destination_branch = Facility.where(id: old_destination_id).last
    _description = "Delivery branch changed from (#{old_destination_branch.try(:full_name)}) to (#{serving_facility_at_destination.try(:name)})."
    end
    create_general_event({description: "#{_description}"})
  end

  def create_update_location_eway_api(location_txt)
    last_location = EwayApi.get_last_known_location_for(self)
    return if last_location.present? && last_location.upcase == location_txt.upcase
    consignment_invoice.map{|ci| ci.create_update_location_eway_api_record(location_txt) }
  end

  def remove_lr_contents_with_zero_units
    if self.lr_contents.size > 1 && self.lr_contents.map(&:units).detect { |u| u.to_f > 0 }.present?
      self.lr_contents = self.lr_contents.reject { |lc| lc.units.to_f <= 0 }
    end
  end

  def procured_truck_category
    sec_tro_or_last_manifest_challan.try(:truck_category)
  end

  def sec_tro_or_last_manifest_challan
    return nil if is_partial_load?
    sec_tro = challan.presence || last_delivery_lane_manifest.try(:challan).presence || last_manifest_challan.presence || self
    sec_tro.is_a?(VehicleOrder) && sec_tro.secondary_transport_orders.last.presence || sec_tro
  end

  def procured_truck_category_name
    procured_truck_category.try(:name)
  end

  def indent_number
    quote.try(:number)
  end

  def indent_created_at
    quote.try(:created_at)
  end 
  
  def consignee_address_hash
    hash = Hash.new()
    hash[:address_line1] = self.consignee_address_line1
    hash[:address_line2] = self.consignee_address_line2
    hash[:address_line3] = self.consignee_address_line3
    hash[:city] = self.consignee_city
    hash[:state] = self.consignee_state
    hash[:pin] = self.consignee_pin
    return hash
  end

  def consignor_address_hash
    hash = Hash.new()
    hash[:address_line1] = self.consignor_address_line1
    hash[:address_line2] = self.consignor_address_line2
    hash[:address_line3] = self.consignor_address_line3
    hash[:city] = self.consignor_city
    hash[:state] = self.consignor_state
    hash[:pin] = self.consignor_pin
    return hash
  end

  def process_lat_lng_consumer_address
    toe = transport_order_extension
    force_update_lat_lng = true if toe&.consignor_lat_lng.present? || toe&.consignee_lat_lng.present?
    if Rails.application.config.geocode_lr_consumer_address || force_update_lat_lng
      if SidekiqWorker.is_worker_active?(UpdateLatLngConsumerAddressWorker)
        Rails.logger.info("LR---process_lat_lng_consumer_address---UpdateLatLngConsumerAddressWorker---")
        UpdateLatLngConsumerAddressWorker.perform_async(self.id, force_update_lat_lng)
      else
        Rails.logger.info("LR---process_lat_lng_consumer_address---DelayedJob---")
        send_later(:update_lat_lng_consumer_address, force_update_lat_lng)
      end
    end
  end

  def update_lat_lng_consumer_address(force_update_lat_lng=false)
    if Rails.application.config.geocode_lr_consumer_address || force_update_lat_lng
      Lr.transaction do
        toe = transport_order_extension
        toe.consignor_lat_lng = consignor_address_id.present? ? nil : consignor_geocode_latlng
        toe.consignee_lat_lng = consignee_address_id.present? ? nil : consignee_geocode_latlng
        toe.save! if toe.changes.present?
      end
    end
  end

  def consignor_geocode_latlng
    gc = ShipX::GeoVector.new(consignor_address_hash.merge(:lat => nil, :lng => nil), shipx_customer_id)
    gc = gc.present? && gc.lat.present? ? gc.lat.to_s + ',' + gc.lng.to_s : nil
  end

  def consignee_geocode_latlng
   gc = ShipX::GeoVector.new(consignee_address_hash.merge(:lat => nil, :lng => nil), shipx_customer_id)
   gc = gc.present? && gc.lat.present? ? gc.lat.to_s + ',' + gc.lng.to_s : nil
  end

  def can_edit_units?
    lr = outsourced_lr.present? ? outsourced_lr : self
    display_package_items.blank? || !lr.respond_to?(:active_manifest_lrs) || lr.active_manifest_lrs.blank?
  end

  def pickup_branch_pickup_calendar
    @pickup_branch_pickup_calendar ||= serving_facility_at_origin.try(:pickup_calendar_for, provided_service_option_id).try(:pickup_calendar)
  end

  def delivery_branch_delivery_calendar
    @delivery_branch_delivery_calendar ||= serving_facility_at_destination.try(:delivery_calendar_for, provided_service_option_id).try(:delivery_calendar)
  end 

  def serviced_state_pickup_calendar
    return @serviced_state_pickup_calendar if @serviced_state_pickup_calendar.present?
    pickup_state = serving_facility_at_origin.try(:state).presence || consignor_state
    serviced_state = service_provider.serviced_states.joins(:state).where("states.name = ?", pickup_state).last if pickup_state.present?
    @serviced_state_pickup_calendar = serviced_state.pickup_calendar(provided_service_option_id) if serviced_state.present?
    @serviced_state_pickup_calendar
  end

  def serviced_state_delivery_calendar
    return @serviced_state_delivery_calendar if @serviced_state_delivery_calendar.present?
    delivery_state = serving_facility_at_destination.try(:state).presence || consignee_state
    serviced_state = service_provider.serviced_states.joins(:state).where("states.name = ?", delivery_state).last if delivery_state.present?
    @serviced_state_delivery_calendar = serviced_state.delivery_calendar(provided_service_option_id) if serviced_state.present?
    @serviced_state_delivery_calendar
  end

  def delivery_verification_code
    primary_lr_value_of(:transport_order_extension).try(:delivery_verification_code)
  end

  def includes_expired_eway_bills?
    consignment_invoice.detect{|_ci| _ci.is_ewb_expired? }.present?
  end

  def refresh_ewb_ownership_if_required
    return unless eway_process_required?
    _lr = outsourced? ? outsourced_lr : self
    return unless _lr.respond_to?(:procurement_challans) && (_lr.procurement_challans.blank? || _lr.procurement_challans.compact.uniq.detect{|_pc| _pc.service_provider&.requires_ewb_transfer? }.present?)
    consignment_invoice.map{|_ci| _ci.refresh_ewb_ownership }
  end

  def latest_proc_challan
    _lr = self.outsourced? ? outsourced_lr : self
    proc_ch_sp = _lr.is_a?(Lr) ?  _lr.procurement_challans.last : nil
  end

  def ewbs_with_owner_mismatch
    consignment_invoice.reject{|ci| ci.eway_bill_status == EwayApi::EWAY_NOT_REQ }.select{|_ci| _ci.ewb_owner_id.nil? || _ci.ewb_owner_id != service_provider_id }
  end

  def is_in_direct_delivery_sub_manifest
    manifest_lrs.last.try(:manifest).try(:line_haul_or_feeder?) && manifest_lrs.last.try(:sub_manifest).try(:marked_as_direct_delvery?)
  end

  def get_facility_for_task(facility_type = nil, company = nil)
    return unless facility_type.present?
    case facility_type
    when 'Pickup Branch'            then serving_facility_at_origin
    when 'Delivery Branch'          then serving_facility_at_destination
    when 'Corporate Office'         then service_provider&.primary_facility
    when 'Pickup Area Office'       then serving_facility_at_origin&.area_office
    when 'Delivery Area Office'     then serving_facility_at_destination&.area_office
    when 'Pickup Regional Office'   then serving_facility_at_origin&.regional_office
    when 'Delivery Regional Office' then serving_facility_at_destination&.regional_office
    when 'Pickup Parent Branch'     then serving_facility_at_origin.parent_facility
    when 'Delivery Parent Branch'   then serving_facility_at_destination.parent_facility
    when 'Bill Processing'          then contract&.bill_processing_facility
    when 'Bill From/ Bill To'       then contract&.invoice_from.presence || contract&.invoice_to.presence || self.invoice_from_facility.presence || self.invoice_to_facility
    when 'POD Branch'               then pod&.pod_branch
    else
      company&.primary_facility
    end
  end

  def credit_ledger_name
    return unless credit_ledger.present?
    credit_ledger.ledger_name.presence || "ledger #{credit_ledger.id}"
  end

  def credit_or_debit_notes
    ssos = supplementary_service_orders.select{|sso| sso.is_credit_debit_service?}
    notes = ssos.map{|sso| sso.customer_supplementary_service_order_bill.present? ? sso.customer_supplementary_service_order_bill : sso.vendor_supplementary_service_order_bill}.compact.map{|sobill| sobill.invoice}.sort_by(&:created_at)
  end 

  def contents_additional_reference_keys
    display_lr_contents&.first&.additional_ref_with_config&.keys&.sort_by(&:downcase).presence || []
  end

  def package_label_print_formats
    #added '::' this to load
    @package_label_print_formats ||= ::TemplateHelper.template_format_names('labels_print', [original_shipper_id, shipper_id, service_provider_id].compact, select_option = false)
  end

  def lr_print_formats(current_company = nil)
    #added '::' this to load
    ::TemplateHelper.template_format_names(print_template(current_company), [original_shipper_id, shipper_id, service_provider_id].compact, select_option = false)
  end

  def get_transit_time_for_inquiry(service_lanes)
    main_slne     = service_lanes.first
    main_ls       = self.try(:fetch_lane_service, main_slne)
    pickup_ls     = fetch_lane_service(service_lanes[1])   if service_lanes[1].present?
    delivery_ls   = fetch_lane_service(service_lanes.last) if service_lanes.last.present?
    transit_times = [ main_ls, pickup_ls, delivery_ls ].compact.map { |ls|  ls.transit_time_for(truck_category_id, self) }
  end

  def consignee_pin_region_name(company_id)
    return " " unless consignee_pin.present?

    oda_nsl_regions = Region.where('company_id = ? AND  region_type = ? AND region_sub_type IN (?)', company_id, Region::PIN, [Region::PINCODE_REGION_ODA, Region::PINCODE_REGION_NSL])
    .order('id DESC')
    .joins(:region_details).where('region_details.pincode = ?',consignee_pin)
    .select('regions.id, regions.name, regions.region_sub_type')
    
    oda_nsl_region = oda_nsl_regions.first if oda_nsl_regions.present?
    oda_nsl_region.present? ? oda_nsl_region.region_sub_type&.upcase + " : " + oda_nsl_region.name : " "

  end

  def pod_verification_attempts
    pod_verification_attempts_at_operational_level = TranstechHelper.operational_parameter_for(self.service_provider_id, :pod_verification_attempts)
    attempts = self.manifests.present? && self.manifests.last.delivery? ? self.manifests.last.pod_verification_tries : pod_verification_attempts_at_operational_level
    attempts
  end

  def validate_challan_on_lr_import
    if from_challan_id.present?
      challan = Challan.where(id: from_challan_id).first
      errors.add(:base, "From challan id is invalid") unless challan.present?
    end
  end

  def invoice_number_validation_by_consignor_address?
    ["Consignor Facility", "Consignor Facility Financial year"].include?(shipper&.lr_invoice_number_uniqueness_by)
  end

  def invoice_number_validation_by_financial_year?
    ["Shipper Financial year", "Consignor Facility Financial year"].include?(shipper&.lr_invoice_number_uniqueness_by)
  end

  private

  def update_consignor_consumer_address_on_challan
    return if challan.blank? || challan == last_mile_child_lr 
    challan.update_attributes!(consignor_address_id: nil,
                               consignor_address_line1: consignor_address_line1,
                               consignor_address_line2: consignor_address_line2,
                               consignor_address_line3: consignor_address_line3,
                               consignor_state: consignor_state,
                               consignor_city: consignor_city,
                               consignor_pin: consignor_pin)
    challan.compute_rate_offline
  end

  def update_consignee_consumer_address_on_challan
    return unless challan.present?
    challan.update_attributes!(consignee_address_id: nil,
                               consignee_address_line1: consignee_address_line1,
                               consignee_address_line2: consignee_address_line2,
                               consignee_address_line3: consignee_address_line3,
                               consignee_state: consignee_state,
                               consignee_city: consignee_city,
                               consignee_pin: consignee_pin)
    challan.compute_rate_offline
  end

  def empty_distance_on_address_change
    _toes = [transport_order_extension, challan.try(:transport_order_extension)].compact.uniq
    _toes.each do |_toe|
      _toe.update_attributes!(google_computed_distance: nil)
    end
  end

  def compute_rate_and_save_for_prepaid_lr
    return if @compute_rate_and_save_for_prepaid_lr_already_invoked
    return if !is_prepaid_lr? || is_draft?
    return if is_rate_copied_from_response?
    self.base_charge, rules_and_contents_map = rate
    line_item_array = build_charge_line_items(build_from_rating_rule=false, self.base_charge, rules_and_contents_map)
    set_total_charge(line_item_array)
    @do_not_add_can_be_create_attributes_modified_event = true
    @compute_rate_and_save_for_prepaid_lr_already_invoked = true
    generate_invoice
  end

  def set_recompute_rate_required_flag
    return if !is_prepaid_lr? || is_draft?
    @recompute_rate_required = true
  end

  def validate_state_pin_combo
    return unless (changes.keys & ['consignor_state', 'consignor_pin', 'consignee_state', 'consignee_pin']).present?
    errors.add(:base, "Consignor Pincode State combination is Invalid") unless consignor_pin.blank? || TranstechHelper.valid_pin?(consignor_pin, consignor_state)
    errors.add(:base, "Consignee Pincode State combination is Invalid") unless consignee_pin.blank? || TranstechHelper.valid_pin?(consignee_pin, consignee_state)
  end

  def publish_eta_date(eta_date_value)
    publish_eta? ? eta_date_value : nil
  end

  def sanitize_vehicle_number
    self.vehicle_number = Vehicle.sanitize(vehicle_number) if vehicle_number.present?
  end

  def sanitize_phone_numbers
    if consignor_phone_changed?
      self.consignor_phone = TranstechHelper.normalize_phone(read_attribute(:consignor_phone), false, consigonor_country_code).presence || read_attribute(:consignor_phone).presence
    end

    if consignee_phone_changed?
      self.consignee_phone = TranstechHelper.normalize_phone(read_attribute(:consignee_phone), false, consignee_country_code).presence || read_attribute(:consignee_phone).presence
    end
  end

  def validate_cod_amount
    errors.add(:base, "Please enter valid COD Amount") if is_cod? && cod_amount.to_f < 1
    errors.add(:base, "COD Amount is applicable for only COD shipment") if new_record? && !is_cod? && consignment_invoice.map{|ci| ci.cod_amount.to_f}.sum > 0
  end

  def validate_vehicle_type
    return unless truck_category_id.present? && changes[:truck_category_id].present?
    truck_categories = shipper.try(:truck_categories).presence || service_provider.try(:truck_categories)
    errors.add(:truck_category_id, "is not subscribed by the shipper") unless truck_categories.blank? || truck_categories.map(&:truck_category_id).include?(self.truck_category_id)

  end

  def validate_weight_numericality
    return unless changes[:weight].present?
    errors.add(:weight, "entered is invalid. Please enter a numerical value") unless self.weight.is_a?(Numeric) 
    errors.add(:weight, "must be entered") if self.weight.to_f <= 0 && !self.read_attribute(:is_secondary)
  end

  def get_time_number
    t = Time.now
    num = t.strftime('%H') + t.strftime('%M') + t.strftime('%S')
    return num
  end

  def consignor_is_consumer?
    consignor_company_id.blank? || Company.is_consumer?(consignor_company_id)
  end

  def create_vehicle_arrived_event?(in_vehicle_arrived_time)
    in_vehicle_arrived_time.present? || self.changes['vehicle_arrived_at_destination_at'].present?
  end

  def consignee_is_consumer?
    consignee_company_id.blank? || Company.is_consumer?(consignee_company_id)
  end

  def pickup_request_only?
    draft? && request&.pickup_request_only?
  end


  def validate_address_details
    errors.add(:base, 'Consignor pin must be valid') if (new_record? || consignor_pin_changed?) && !TranstechHelper.valid_pin?(consignor_pin) &&
                                                        !self.belongs_to_generic_trip

    validate_consignor_state = new_record? || consignor_state_changed?
    errors.add(:base, 'Consignor state must be valid') if validate_consignor_state && !valid_state?(consignor_state)
    errors.add(:base, 'Consignor city must be valid') if (new_record? || consignor_city_changed?) && !valid_city?(consignor_city, consignor_state)

    return if pickup_request_only?

    errors.add(:base, 'Consignee pin must be valid') if (pickup_request_only? && consignee_pin.blank?) || ((new_record? || consignee_pin_changed?) && !TranstechHelper.valid_pin?(consignee_pin) &&
                                                        !self.belongs_to_generic_trip)

    validate_consignee_state = new_record? || consignee_state_changed?
    errors.add(:base, 'Consignee state must be valid') if consignee_state.blank? || (validate_consignee_state && !valid_state?(consignee_state))
    errors.add(:base, 'Consignee city must be valid') if consignee_city.blank? || ((new_record? || consignee_city_changed?) && !valid_city?(consignee_city, consignee_state))

  end

  def validate_consignor_phone
   if consignor_phone_changed? && !read_attribute(:consignor_phone).blank?
     prefix = '+' if consigonor_country_code.blank?
     errors.add(:base, 'Consignor phone number must be valid') unless TranstechHelper.valid_for_country?([prefix, read_attribute(:consignor_phone)].join, consigonor_country_code)  
   end
  end

  def validate_consignee_phone
   if consignee_phone_changed? && !read_attribute(:consignee_phone).blank?
     prefix = '+' if consignee_country_code.blank?
     errors.add(:base, 'Consignee phone number must be valid') unless TranstechHelper.valid_for_country?([prefix, read_attribute(:consignee_phone)].join, consignee_country_code)  
   end
  end

  def validate_billable_weight
    return unless weight.present? && weight_measure.present? && volumetric_weight_input.present? && volumetric_weight_input > 0 && volumetric_weight_input_measure.present?
    errors.add(:base, 'Billable weight must be greater than weight') if self.volumetric_weight_input.to_f.round(3) < TranstechHelper.convert_weight(weight_measure, weight, volumetric_weight_input_measure).to_f.round(3)
  end


  def get_first_hold_for(hold_types)
    consignment_holds.sort_by { |hold| hold_types.include?(hold.hold_type) ? hold_types.index(hold.hold_type).to_i : 99999 }.first
  end

  def validate_for_import(v_number)
    err = valid? ? [] : errors.full_messages

    if full_load? && !Vehicle.valid_vehicle_number?(v_number)
      err << ("Vehicle number is invalid or blank")
    elsif full_load?
      v = v_number.present? ? Vehicle.find_by_registration_number(v_number) : nil
      active_challan = v.first_active_challan if v.present?
      # if active_challan.present?
      if false
        r_able = active_challan.requestable
        if (r_able.is_a?(Manifest) && r_able.lane.present? && !r_able.lane.is_outsourced_delivery_lane? && !r_able.lane.is_pickup_lane? && !r_able.lane.is_delivery_lane?) || (r_able.is_a?(Lr) && !r_able.outsourced?)
          m_or_lr_number = r_able.try(&:number) || "-"
          r_origin_destination = "#{active_challan.request.origin_facility.try(&:name)} >> #{active_challan.request.destination_facility.try(&:name)}" if active_challan.request.present?
          err << ("Vehicle already in use for an active LR/Trip number '#{m_or_lr_number}' - (#{r_origin_destination})")
        end
      end
    end

    raise ShipxException.new(err.join(", "), self) if err.present?
  end

  def get_dispatch_attributes(dispatch_date_and_time=nil)
    dispatch_attributes = Hash.new
    dispatch_attributes[:occurred_at] = dispatch_date_and_time.presence || Time.now
    dispatch_attributes[:event_master_record_id] = EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::DISPATCHED).try(&:id)
    dispatch_attributes[:event_location_facility_id] = serving_facility_at_origin_id
    dispatch_attributes[:description] = "Dispatched through import."
    dispatch_attributes[:creator_id] = (creator.try(:id) || service_provider.primary_user.try(:id))
    if seal_number_required?
      validate_seal_number(attr_seal_number, attr_seal_number2)
      dispatch_attributes[:seal_number] = attr_seal_number
      dispatch_attributes[:seal_number2] = attr_seal_number2
      description = attr_seal_number.present? ? "Seal# #{attr_seal_number}." : ""
      description = description +','+"Seal2# #{attr_seal_number2}." if attr_seal_number2.present?
      dispatch_attributes[:description] = description.present? ? "#{description} ( #{dispatch_attributes[:description]} )" : dispatch_attributes[:description]
    end
    dispatch_attributes
  end

  def validate_seal_number(attr_seal_number=nil, attr_seal_number2=nil)
    if [attr_seal_number, attr_seal_number2].compact.present?
      seal_number_ranges = service_provider.seal_ranges
      if seal_number_ranges.present?
        raise ShipxException.new("Seal Number not in Range", self) if attr_seal_number.present? && !seal_number_ranges.detect{ |range| range.validate_number(attr_seal_number)}
        raise ShipxException.new("Seal2 Number not in Range", self) if attr_seal_number2.present? && !seal_number_ranges.detect{ |range| range.validate_number(attr_seal_number2)}
      end
    end
  end

  def set_last_event_at_if_required
    evnts = all_events(nil, false)
    time = evnts.sort_by(&:created_at).last.try(:created_at)
    if time.present? && (last_event_at.blank? || last_event_at < time)
      self.lock!
      populate_transport_order_extensions!(evnts.sort_by(&:occurred_at).last)
      self.last_event_at = time
      trigger_analytics_job_for_analytics_lr
    end
  end

  def set_last_event_at_create
    self.last_event_at = Time.now
    self.build_or_fetch_transport_order_extension({last_event_type: TransportOrder::CREATED, last_event_description: events.last.try(:description)}) if events.present?
  end

  def last_mile_parent_lr
    # if outsourced_from_lr_id is requestable will be counted as outsourced parent
    return requestable if outsourced_from_lr_id.blank? && requestable.present? && requestable.is_a?(Lr) && requestable.is_on_outsourced_delivery_manifest?
  end

  def last_mile_child_lr
    secondary_transport_order.presence if is_on_outsourced_delivery_manifest?
  end

  def force_recompute_eta?
    force_recompute_eta.present?
  end

  def last_tracking_event
    return @last_tracking_event if @last_tracking_event.present?
    chained_ids = [id, outsourced_from_lr_id]
    if outsourced_lr.present?
      chained_ids << outsourced_lr.id
    elsif full_load?
      chained_ids << vo_challan.try(:id) if challan.is_a?(VehicleOrder)
      chained_ids << challan.try(:id)
    end

    chained_ids += [child_lr_ids, outsourced_lr.try(:child_lr_ids)].flatten.compact if outsourced_lr.is_a?(Lr) && state == Lr::REQUEST_RTO

    lr_ids_for_manifest = [id, outsourced_lr.try(:id)].compact
    lr_ids_for_manifest += [child_lr_ids, outsourced_lr.try(:child_lr_ids)].flatten.compact if outsourced_lr.is_a?(Lr) && state == Lr::REQUEST_RTO
    @last_tracking_event = [Event.where(eventable_type: 'TransportOrder').where(eventable_id: chained_ids.compact).where(event_type: EXTERNAL_TRACKING_EVENT_TYPES + [Event::DISPATCHED]). order('occurred_at ASC, id ASC').last,
     Manifest.tracking_events_for(lr_ids_for_manifest, external_tracking=true).order('occurred_at').last,
     ManifestLr.where(lr_id: lr_ids_for_manifest).where(status:  [ManifestLr::STATUS_UNLOADED_WITH_ERROR, ManifestLr::STATUS_UNLOADED]).order(:unloaded_at).last.try(:unload_event)
    ].compact&.sort_by{|e| e.occurred_at.presence || e.created_at}.last.presence || nil
    return @last_tracking_event
  end

  def last_tracking_status
    event = last_tracking_event
    return current_location unless event.present?

    case event.event_type
    when Event::OUT_FOR_DELIVERY
      "Out for Delivery from #{event.event_location_facility.try(:name).presence || event.event_location} on #{TranstechHelper.notify_date(event.occurred_at)}"
    when Event::DISPATCHED
      "Dispatched from #{event.event_location_facility.try(:name).presence || event.event_location} on #{TranstechHelper.notify_date(event.occurred_at)}"
    when Event::VEHICLE_LEFT
      "Vehicle Left from #{event.event_location_facility.try(:name).presence || event.event_location} on #{TranstechHelper.notify_date(event.occurred_at)}"
    when Event::VEHICLE_REACHED
      "Vehicle Reached #{event.event_location_facility.try(:name).presence || event.event_location} on #{TranstechHelper.notify_date(event.occurred_at)}"
    when Event::GENERAL
      if event.event_location_facility_id == current_location_facility_id
      "Reached #{event.event_location_facility.try(:name).presence || event.event_location} on #{TranstechHelper.notify_date(event.occurred_at)}"
      else
      "Vehicle Reached #{event.event_location_facility.try(:name).presence || event.event_location} on #{TranstechHelper.notify_date(event.occurred_at)}"
      end
    when Event::REACHED_DESTINATION
      "Reached destination on #{TranstechHelper.notify_date(event.occurred_at)}"
    when Event::IN_TRANSIT
      "Intransit: #{event.event_location_facility.try(:name).presence || event.event_location} on #{TranstechHelper.notify_date(event.occurred_at)}"
    when Event::DELIVERED_WITH_EXCEPTION
      "Delivered with exception at #{TranstechHelper.notify_date(event.occurred_at)} (#{event.try(:description)})"
    else
      "#{event.event_location_facility.try(:name).presence || event.event_location.presence || event.event_type.try(:humanize) } on #{TranstechHelper.notify_date(event.occurred_at)}"
    end
  end


=begin
#  def get_new_status_from(source)
#    source_status = source.try(:state)
#    current_status = self.state
#    if source_status.present? && current_status.present? && SYNCH_STATUS.include?(source_status)
#      source_index = STATUS_SEQUENCE_ARRAY.index(source_status)
#      current_index = STATUS_SEQUENCE_ARRAY.index(current_status)
#      current_status = source_status if source_index.present? && current_index.present? && source_index > current_index
#    end
#    current_status
#  end
=end

  def eligible_event_types
    case true
    when dispatched?
      temp = [Event::GENERAL, Event::DELIVERY_ATTEMPT_FAILED, Event::VEHICLE_LEFT, Event::VEHICLE_REACHED, Event::IN_TRANSIT, Event::NO_TRACE, Event::REACHED_DESTINATION, Event::OPERATIONAL]
      temp << Event::TEMPERATURE if temperature_controlled?
      #temp << Event::REQUEST_RTO if (parent_lr_id.blank? || parent_lr.split?) && (outsourced_lr.blank? || !outsourced_lr.service_provider.try(:shipx_customer?))
      temp
    when delivered? || rto?
      temp = [Event::GENERAL, Event::POD_COPY_RECEIVED, Event::POD_COPY_RECEIVED_FOR_INVOICING, Event::POD_DISPATCH_TO_COMMERCIAL, Event::DELIVERY_FEEDBACK, Event::VEHICLE_LEFT, Event::VEHICLE_REACHED, Event::REACHED_DESTINATION, Event::RECEIVED_BY_CONSIGNEE, Event::OPERATIONAL]
      temp << Event::TEMPERATURE if temperature_controlled?
      temp << Event::READY_FOR_INVOICE if pending_charge_updates?
      temp << Event::EPOD_COPY_VERIFIED if epod_received?
      temp
    when !closed?
      temp = [Event::GENERAL, Event::SCHEDULE_PICKUP, Event::OPERATIONAL]
      temp << Event::TEMPERATURE if temperature_controlled?
      #temp << Event::REQUEST_RTO if (parent_lr_id.blank? || parent_lr.split?) && (outsourced_lr.blank? || !outsourced_lr.service_provider.try(:shipx_customer?))
      temp
    else
      [Event::GENERAL, Event::OPERATIONAL]
    end
  end

  def in_delivery_manifest?
    manifest_lrs.detect { |mlr| !mlr.unloaded? && (mlr.manifest.delivery? || mlr.manifest.try(:lane).try(:is_service_lane?)) && mlr.manifest.dispatched? }.present?
  end

  def outsourced_delivery_allowed?
    outsourced_service_provider.present? &&
      !ShipxCustomer.shipx_customer?(outsourced_service_provider.id)
  end

  def non_outsourced_delivery_allowed?
    dispatched? && is_full_load || (secondary_transport_order.present? && !has_non_dispatched_manifest?) ||
      (!is_drop_to_door.nil? && !is_drop_to_door) || in_delivery_manifest? || parent_deliverable? || pickup_recorded? ||
      (current_location_facility_id.present? && (current_location_facility_id == consignee_address_id || current_location_facility_id == consignee_address.try(:inventory_facility_id)))
  end

  def parent_deliverable?
    requestable.present? && requestable.is_a?(Lr) && requestable.can_be_delivered?
  end

  def barcode_base_name
    "LR_Barcode_#{id}_#{number}"
  end

  def barcode_base_name_for_label(label)
    "Package_Barcode_#{label}"
  end
  
  def barcode_base_name_for_master_package(master_package_label)
    "Master_Package_Barcode_#{master_package_label}"
  end

  def modify_pickup_branch_for_service_lane
    if service_lane.present? && modify_pickup_branch_for_service_lane?
      old_branch_id = serving_facility_at_origin_id
      new_branch_id = service_lane_pickup_branch_id
      self.serving_facility_at_origin_id = new_branch_id if new_branch_id.present?
      if current_location_facility_id.present? && current_location_facility_id != consignor_address_id && current_location_facility_id == old_branch_id && created?
          self.current_location_facility_id = self.serving_facility_at_origin_id
      end
    end
  end

  def service_lane_pickup_branch_id
    return nil unless service_lane.present?
    service_lane.pickup_branch_id_from_stops(self, service_lane_stop_ids)
  end

  def original_creator
    request.present? ? request.creator : creator
  end

  def reset_serving_facilities_on_update
    recompute_pickup_branch = consignor_address_key_attributes_changed? && pickup_branch_not_determined_from_service_lane?
    recompute_delivery_branch = consignee_address_key_attributes_changed? && delivery_branch_not_determined_from_service_lane?
    if recompute_pickup_branch || recompute_delivery_branch
      user = original_creator.presence
      _pickup_branch, _delivery_branch = service_provider.serving_facilities(consignor_address, consignee_address,
                                              origin_coordinate, destination_coordinate,
                                              possible_serving_facilities=nil, only_ship_from=false, only_ship_to=true,
                                              deliver_from_pickup_for_same_state=true, user , shipper, consignor_pin, consignee_pin)
      
      self.serving_facility_at_origin_id = _pickup_branch if recompute_pickup_branch
      self.serving_facility_at_destination_id = _delivery_branch if recompute_delivery_branch && !outsourced?

      # somewhat weird logic. continuing for backward compatibility
      self.serving_facility_at_destination_id = service_provider.delivery_branch_for_facility(consignee_address, false).presence || serving_facility_at_origin_id if outsourced?
      if self.serving_facility_at_origin_id_changed? || self.serving_facility_at_destination_id_changed?
         self.extn_attrs = nil
         @extn_attr_hash = nil
      end
    end
  end

  def pickup_branch_not_determined_from_service_lane?
    return true if serving_facility_at_origin_id.blank? || service_lane_id.blank?
    consignor_address_was = Facility.find_by_id(consignor_address_id_was) if consignor_address_id_was.present?
    (consignor_address_id_was.present? && serving_facility_at_origin_id == service_provider.pickup_branch_for_facility(consignor_address_was)) ||
      serving_facility_at_origin_id == original_creator.try(:pickup_branch_id_for, service_provider) ||
      pickup_branch_originally_determined_by_region? || consignor_address_was.blank?
  end

  def pickup_branch_originally_determined_by_region?
    region = serving_facility_at_origin.try(:pickup_region)
    region.present? && region.matches?(city: consignor_city_was, state: consignor_state_was, pin: consignor_pin_was)
  end

  def delivery_branch_not_determined_from_service_lane?
    return true if serving_facility_at_destination_id.blank? || service_lane_id.blank?
    consignee_address_was = Facility.find_by_id(consignee_address_id_was) if consignee_address_id_was.present?
    (consignee_address_was.present? && serving_facility_at_destination_id == service_provider.delivery_branch_for_facility(consignee_address_was)) ||
      delivery_branch_originally_determined_by_region? || consignee_address_was.blank?
  end

  def delivery_branch_originally_determined_by_region?
    region = serving_facility_at_destination.try(:delivery_region)
    region.present? && region.matches?(city: consignee_city_was, state: consignee_state_was, pin: consignee_pin_was)
  end

  def modify_pickup_branch_for_service_lane?
    serving_facility_at_origin_id.blank? ||
      (serving_facility_at_origin_id != service_provider.pickup_branch_for_facility(consignor_address) &&
        serving_facility_at_origin_id != original_creator.try(:pickup_branch_id_for, service_provider) &&
       !pickup_branch_determined_by_region?)
  end

  def pickup_branch_determined_by_region?
    region = serving_facility_at_origin.try(:pickup_region)
    region.present? && region.matches?(city: consignor_city, state: consignor_state, pin: consignor_pin)
  end

  def modify_delivery_branch_for_service_lane
    if outsourced?
      self.serving_facility_at_destination_id = serving_facility_at_origin_id
    elsif service_lane.present? && modify_delivery_branch_for_service_lane?
      new_branch_id = service_lane_delivery_branch_id
      self.serving_facility_at_destination_id = new_branch_id if new_branch_id.present?
    end
  end

  def service_lane_delivery_branch_id
    return nil unless service_lane.present?
    service_lane.delivery_branch_id_from_stops(self, service_lane_stop_ids) 
  end

  def modify_delivery_branch_for_service_lane?
    serving_facility_at_destination_id.blank? ||
      (serving_facility_at_destination_id != service_provider.delivery_branch_for_facility(consignee_address) &&
        !delivery_branch_determined_by_region?)
  end

  def delivery_branch_determined_by_region?
    region = serving_facility_at_origin.try(:delivery_region)
    region.present? && region.matches?(city: consignee_city, state: consignee_state, pin: consignee_pin)
  end

  def set_number_of_pieces
    return if display_lr_contents.blank?
    types  = display_lr_contents.map { |c| c.unit_type }.uniq
    pieces = display_lr_contents.map { |c| c.units }.inject(0) { |sum, units| sum = sum + units }
    type   = types.size == 1 ? types.first.to_s      : 'Items'
    type   = pieces     == 1 ? type.singularize : type
    self.number_of_pieces = pieces.to_s + " " + type
  end

  def set_is_full_load_flag_and_service_name
    if self.provided_service_option_id_changed? && self.provided_service_option.present?
      self.service_id = self.provided_service_option.service_id
    end

    if self.service_id_changed? || self.is_full_load.blank?
      if self.service.present?
        self.is_full_load = self.service.is_full_load
      else
        self.is_full_load = false
      end
    end
    if self.service_id_changed? || self.service_name.blank?
      if self.service.present?
        self.service_name = self.service.name.to_s[0..19]
        if !self.service.is_full_load
          self.truck_category_id = nil
        end
      elsif self.is_full_load == true
        self.service_id  = Service.ftl_service.try(:id)
        self.service_name = Service.ftl_service_name.to_s[0..19]
#        ftl_service_name = Service.ftl_service_name
#        self.service_name = ftl_service_name.present? ? ftl_service_name : FTL_SERVICE
      else
        self.service_id  = Service.partial_load_service.try(:id)
        self.service_name = Service.partial_load_service_name.to_s[0..19]
        self.truck_category_id = nil
      end
    end
    if !new_record? && (provided_service_option.blank? || (service_id_changed? && service_id != provided_service_option.service_id))
      self.provided_service_option_id = self.service_provider.normal_provided_service_option(service).try(:id) if service_id.present?
    end
  end

  def find_or_create_vehicle(number)
    number = Vehicle.sanitize(number)
    if number.present?
      v = Vehicle.find_by_registration_number(number)
      subscribed_vehicle = v.subscribed_vehicles.where(company_id: shipper_id).last if v.present?
      raise ShipxException.new("Vehicle #{v.registration_number} is on Hold.", self) if subscribed_vehicle.present? && subscribed_vehicle.holds.present?
      v ? v : Vehicle.create(:registration_number => number, truck_category_id: truck_category_id)
    end
  end

  def set_pickup_vehicle
    v = find_or_create_vehicle(vehicle_number)
    self.vehicle = v if v
  end

  def set_delivery_vehicle
    v = find_or_create_vehicle(delivery_vehicle_number)
    self.delivered_by_vehicle = v if v
  end

  def set_shipper_id
    return if shipper_id.present?

    primary_service_provider = ServiceProvider.find_by_id(primary_service_provider_id) if primary_service_provider_id.present? && primary_service_provider_id.to_s != service_provider_id.to_s

    if primary_service_provider.present?
      self.shipper_id = primary_service_provider.id

      #hack DTDC shipment from KRISHNA facility will have consignor as DTDC. consignment location will continue to be KRISHNA location
      if service_provider_id == consignor_company_id
        self.consignor_company_id = primary_service_provider.id
        self.consignor_company_name = primary_service_provider.name
      end
    else
      primary_customer_ids = service_provider.try(:primary_customer_ids) || []
      consignor_is_primary = consignor_company_id.present? && primary_customer_ids.include?(consignor_company_id)
      consignee_is_primary = consignor_company_id.present? && primary_customer_ids.include?(consignee_company_id)
      hub_comapny_ids      = service_provider.try(:hub_company_ids) || []
      consignor_is_hub = consignor_company_id.present? && hub_comapny_ids.include?(consignor_company_id)
      consignee_is_hub = consignee_company_id.present? && hub_comapny_ids.include?(consignee_company_id)
      user = get_current_user

      self.shipper_id = case
                        when consignor_is_primary && consignee_is_primary
                          shipper_id_by_user(user).presence || shipper_id_by_payment_mode
                        when consignor_is_primary || consignee_is_consumer? || consignee_is_hub then consignor_company_id
                        when consignee_is_primary || consignor_is_consumer? || consignor_is_hub then consignee_company_id
                        else shipper_id_by_payment_mode
                        end

      self.shipper_id = consignor_company_id || consignee_company_id if shipper_id.blank?

      if shipper_id.present? && shipper_id != service_provider_id && !primary_customer_ids.include?(shipper_id)
        potential_shipper_ids = primary_customer_ids & shipper.vendor_ids
        potential_shipper_id = potential_shipper_ids.detect { |c| user.present? && user.my_company_id?(c) }.presence || potential_shipper_ids.first
        self.shipper_id = potential_shipper_id if potential_shipper_id.present?
      end
    end
  end

  def shipper_id_by_user(user)
    return unless user.present?

    subscribed_to_consignor = user.my_company_id?(consignor_company_id)
    subscribed_to_consignee = user.my_company_id?(consignee_company_id)

    case
    when subscribed_to_consignor && !subscribed_to_consignee then consignor_company_id
    when subscribed_to_consignee && !subscribed_to_consignor then consignee_company_id
    else nil
    end
  end

  def get_current_user
    return unless Lr.respond_to?(:stamper_class) && Lr.stamper_class.respond_to?(:stamper)
    User.find_by_id(Lr.stamper_class.stamper) if Lr.stamper_class.stamper.present?
  end

  def shipper_id_by_payment_mode
    if TO_PAY == payment_mode
      consignee_company_id
    else
      consignor_company_id
    end
  end

  def set_consignor_consignee_to_consumer_if_empty
    if consignor_company_id.blank? || consignee_company_id.blank?
      consumer = Company.consumer_company
    end
    self.consignor_company_id = consumer.id if consignor_company_id.blank?
    self.consignee_company_id = consumer.id if consignee_company_id.blank?
    self.consignor_company_name = 'CONSUMER' if consignor_company_name.blank?
    self.consignee_company_name = 'CONSUMER' if consignee_company_name.blank?
    true
  end

  def set_serving_facilities_if_empty
    if serving_facility_at_origin_id.blank? || (serving_facility_at_destination_id.blank? && !outsourced?)

      user = original_creator.presence || get_current_user
      _pickup_branch, _delivery_branch = service_provider.serving_facilities(consignor_address, consignee_address,
                                              origin_coordinate, destination_coordinate,
                                              possible_serving_facilities=nil, only_ship_from=false, only_ship_to=true,
                                              deliver_from_pickup_for_same_state=true, user , shipper, consignor_pin, consignee_pin)

      self.serving_facility_at_origin_id = _pickup_branch if serving_facility_at_origin_id.blank?
      self.serving_facility_at_destination_id = _delivery_branch if serving_facility_at_destination_id.blank? && !outsourced? 
    end
    # somewhat weird logic. continuing for backward compatibility
    self.serving_facility_at_destination_id = service_provider.delivery_branch_for_facility(consignee_address, false).presence || serving_facility_at_origin_id if outsourced?
  end

  def generate_and_set_lr_number
    if read_attribute(:number).blank? && self.generate_lr_number?
      self.number = custom_lr_number_from_extension.presence || lr_number_from_range || default_lr_number
      @generated_lr_number = true
    end
  end

  def custom_lr_number_from_extension
    extension_lr_number = ExtensionManager.call_extension(:generate_custom_consignment_number, participants, lr: self)
    extension_lr_number = extension_lr_number.first if extension_lr_number.is_a?(Array)
    extension_lr_number
  end

  def lr_number_from_range
    unless outsourced?
      set_serving_facilities_if_empty
      lr_ranges = lr_ranges_for(:generation)
      NumericRange.next(lr_ranges).presence if lr_ranges.present?
    end
  end

  def lr_ranges_for(purpose=:validation)
    lr_ranges = nil
    if internal?
      lr_ranges = service_provider.lr_ranges_for(purpose, [consignor_address, serving_facility_at_origin], provided_service.try(:id), [service_provider])
      lr_ranges = lr_ranges.select{|r| r.customer_id == service_provider_id}
    elsif service_provider.lr_range_inherit_from_company_id.present?
      company = service_provider.lr_range_inherit_from_company
      _lr = outsourced_from_lr.presence
      if _lr.present? && company.id == _lr.service_provider.id
        lr_ranges = company.lr_ranges_for(purpose, [_lr.consignor_address, _lr.serving_facility_at_origin], company.provided_services.find_by_service_id(_lr.service_id).try(:id), [_lr.shipper], _lr.consignment_type)
      else
        lr_ranges = company.lr_ranges_for(purpose, [consignor_address, serving_facility_at_origin], company.provided_services.find_by_service_id(service_id).try(:id), [shipper], consignment_type)
      end
    else
      lr_ranges = service_provider.lr_ranges_for(purpose, [consignor_address, serving_facility_at_origin], provided_service.try(:id), [shipper], consignment_type)
    end
    lr_ranges
  end

  def default_lr_number
    #return NumericRange.system_lr_number.presence || "#{ShipxConfig::DEFAULT_LR_PREFIX}#{TransportOrder.last.try(:id).to_i + 1}T#{get_time_number}"
    return NumericRange.system_lr_number.presence || "#{ShipxConfig::DEFAULT_LR_PREFIX}#{rand(999999).to_s + Time.current.to_i.to_s}"
  end

  def set_ready_for_pickup_at_if_required
    if outsourced_from_lr.present? && (ready_for_pickup_at.blank? || ready_for_pickup_at != outsourced_from_lr.pickup_expected_at)
      self.ready_for_pickup_at = outsourced_from_lr.pickup_expected_at.presence || Time.current
      self.pickup_expected_at = nil
    elsif ready_for_pickup_at.blank?
      self.ready_for_pickup_at = Time.current
    end
  end

  def set_serving_facilities_if_quote_is_pickup_request
    if (serving_facility_at_destination_id.blank? && !outsourced?)

      user = original_creator.presence || get_current_user
      _pickup_branch, _delivery_branch = service_provider.serving_facilities(consignor_address, consignee_address,
                                              origin_coordinate, destination_coordinate,
                                              possible_serving_facilities=nil, only_ship_from=false, only_ship_to=true,
                                              deliver_from_pickup_for_same_state=true, user , shipper, consignor_pin, consignee_pin)

      self.serving_facility_at_origin_id = _pickup_branch if serving_facility_at_origin_id.blank?
      self.serving_facility_at_destination_id = _delivery_branch if serving_facility_at_destination_id.blank? && !outsourced?
    end
  end

  # called from before_save
  def set_expected_pickup_and_eta
    Rails.logger.info("inside set_expected_pickup_and_eta")
    Rails.logger.info("#{self.id} inside set_expected_pickup_and_eta")
    # 1. default ready_for_pickup_at
    set_ready_for_pickup_at_if_required

    # 2. should ready_for_pickup_at be reset
    reset_ready_for_pickup = !new_record? &&
      consignment_holds.detect { |h| h.hold_type.eql?(ConsignmentHold::HOLD_ON_PERMITS) || h.hold_type.eql?(ConsignmentHold::HOLD_ON_MATERIAL) }.try(:marked_for_destruction?) &&
      self.ready_for_pickup_at < ((events.last.event_type == 'RELEASED_FROM_HOLD') ? events.last.occurred_at : Time.current)

    # 3. set ready_for_pickup_at and expected pickup time
    if new_record? ||
        self.ready_for_pickup_at_changed? ||
        self.pickup_expected_at.blank? ||
        reset_ready_for_pickup
      self.pickup_expected_at = compute_expected_pickup(reset_ready_for_pickup)
    end

    # 4. compute ETAs:
    # ETA should be calculated only for a saved (i.e. non-new) Lr and which is not on
    # permit or material hold. Events which require a recalculation are:
    # a) permit or material hold is removed and neither hold is present now
    # b) expected pickup has been updated
    # c) service lane has been reassigned
    permit_hold = consignment_holds.detect { |h| h.hold_type.eql?(ConsignmentHold::HOLD_ON_PERMITS) }
    material_hold = consignment_holds.detect { |h| h.hold_type.eql?(ConsignmentHold::HOLD_ON_MATERIAL) }
    if !new_record? &&
        (permit_hold.blank? || permit_hold.try(:marked_for_destruction?)) &&
        (material_hold.blank? || material_hold.try(:marked_for_destruction?)) &&
        (permit_hold.try(:marked_for_destruction?) || material_hold.try(:marked_for_destruction?) || pickup_expected_at_changed? ||
         service_lane_id_changed? || force_recompute_eta? || loading_finished_at_changed? || dispatch_date_changed?)
      compute_and_set_etas
    elsif !new_record? &&
        ((permit_hold.present? && !permit_hold.try(:marked_for_destruction?)) ||
         (material_hold.present? && !material_hold.try(:marked_for_destruction?)))
      # 4. Reset ETAs if permit or material hold is added
      self.current_eta = self.original_eta = nil
    end
  end

  def compute_and_set_etas
    self.original_eta = compute_original_eta
    if original_eta.present? && (self.current_eta.blank? || self.current_eta < self.original_eta)
      self.current_eta = self.original_eta
    end
  end

  def compute_expected_pickup(reset_ready_for_pickup=false)
    ready_for_pickup_date = reset_ready_for_pickup ? ((events.last.event_type == 'RELEASED_FROM_HOLD') ? events.last.occurred_at : Time.current) : ready_for_pickup_at
    get_date_from_pickup_calendar(ready_for_pickup_date)
  end

  def get_date_from_pickup_calendar(date)
    pickup_calendar = pickup_branch_pickup_calendar.presence || serviced_state_pickup_calendar
    return date unless pickup_calendar.present?

    if pickup_calendar.open_on_day?(date)
      if pickup_calendar.within_regular_working_hours?(date)
        return date
      elsif pickup_calendar.before_opening_time?(date)
        return pickup_calendar.opening_time_on_date(date)
      end
    end

    loop do
      date = date + 1.day
      return pickup_calendar.opening_time_on_date(date) if pickup_calendar.open_on_day?(date)
    end
  end

  def compute_original_eta

    # Appointment slot end time to be returned if it appointment is taken
    if master_lr&.appointment_slot_date.present? &&  master_lr&.appointment_slot_id.present?
      end_time = master_lr.appointment_slot&.slot_to.presence || "23:59"
      return master_lr.appointment_slot_date + Time.zone.parse(end_time).seconds_since_midnight.seconds
    end

    # get main lane service from service lane. Exit if no lane or lane-service with outsourced from eta
    main_ls = fetch_lane_service(service_lane)
    return (outsourced_from_lr.present? ? outsourced_from_lr.original_eta : nil) if main_ls.blank?
    
    #get pickup/delivery lane services if applicable
    pick_ls = fetch_lane_service(transport_order_extension.pickup_service_lane) if service_lane&.recompute_transit_time_for_pick_branch?
    delivery_ls = fetch_lane_service(transport_order_extension.delivery_service_lane) if service_lane&.recompute_transit_time_for_delivery_branch?

    # truck-category. the transit times could be different by truck type
    tc_id = non_hub_and_spoke_delivery_manifest.try(:truck_category_id).presence || truck_category_id

    # transit_times in format [transit_days1, transit_hours1], [transit_days2, transit_hours2],...]
    transit_times = [ main_ls, pick_ls, delivery_ls ].compact.map { |ls| ls.transit_time_for(tc_id, self) }

    # find delivery calendar 
    calendar = provided_service_option&.calendar
    provided_service_option_cal = calendar&.company_id.present? ? calendar : nil

    delivery_calendar = delivery_branch_delivery_calendar.presence ||
      serviced_state_delivery_calendar.presence || provided_service_option_cal


    calculate_eta(eta_base_date, transit_times, delivery_calendar)
  end

  def non_hub_and_spoke_delivery_manifest
    return if service.try(:is_hub_and_spoke?) || manifests.size != 1
    manifests.first if manifests.first.delivery? && !manifests.first.pickup? && !manifests.first.line_haul?
  end

  def fetch_lane_service(lane)
     lane.presence &&
       lane.lane_services.preload(:lane_truck_types).detect { |ls| ls.provided_service_option_id == provided_service_option&.transit_provided_service_option_id }
  end

  def calculate_eta(start_time, transit_times, delivery_calendar)
    Rails.logger.info("inside calculate_eta")
    Rails.logger.info("#{self.id} calculate_eta")
    Rails.logger.info("#{start_time} start_time")
    # transit_times in format [transit_days1, transit_hours1], [transit_days2, transit_hours2],...]

    is_in_hours = transit_times.map(&:last).detect{ |th| th.to_i > 0 } #if one of the time is in hours, we will convert all to hours

    if is_in_hours
      transit_days = 0
      transit_hours = transit_times.map{ |td, th| ( td.to_i * 24 ) + th.to_i }.sum
    else
      transit_days = transit_times.map(&:first).map(&:to_i).sum
      transit_hours = 0

      # calulating total no of days & time (hrs + minutes + seconds)
      if transit_days&.zero?
        total_eta_date_with_time = calculate_eta_by_using_google_api(start_time)
        Rails.logger.info("#{self.id} total_eta_date_with_time #{total_eta_date_with_time}")
        transit_days = total_eta_date_with_time[0]
        transit_hours = total_eta_date_with_time[1]
      end
    end

    if delivery_calendar.blank? || delivery_calendar.not_working?
      start_time + (transit_days&.zero? ? transit_hours.hours :  transit_days&.days + transit_hours&.hours)
    else
      if transit_days&.zero?
        atime = start_time + transit_hours&.hours
        atime = delivery_calendar.opening_time_on_date(atime + 1.day) while !delivery_calendar.open_on_day?(atime)
        atime
      else
        Rails.logger.info("#{self.id} after calculated start_time #{start_time}")
        Rails.logger.info("#{self.id} after calculated transit_days #{transit_days.days}")
        Rails.logger.info("#{self.id} after calculated transit_hours #{transit_hours.hours}")
        atime = start_time + transit_days&.days + transit_hours&.hours
        atime = atime + 1.day while !delivery_calendar.open_on_day?(atime)
        delivery_calendar.closing_time_on_date(atime)
      end
    end
  end

  def calculate_eta_by_using_google_api(start_time)
    Rails.logger.info("inside calculate_eta_by_using_google_api")
    tc_id = truck_category_id || manifests&.first&.truck_category_id || manifests&.first&.challan&.truck_category_id
    company = shipx_customer
    current_time = start_time.present? && start_time.is_a?(String) ? Time.zone.parse(start_time) : start_time
    current_time = current_time.in_time_zone if current_time.present?
    destination = destination_coordinate
    company = service_provider if company.blank?
    Rails.logger.info("Lr: #{self.inspect} origin_coordinate #{origin_coordinate} ")
    Rails.logger.info("Lr: #{self.inspect} current_time #{current_time} ")
    Rails.logger.info("Lr: #{self.inspect} destination #{destination} ")
    Rails.logger.info("Lr: #{self.inspect} tc_id #{tc_id} ")
    new_eta = company.eta_from_intransit(origin_coordinate, current_time, destination, tc_id)
    Rails.logger.info("#{new_eta} new_eta #{self.id}")
    new_eta = new_eta&.to_date.present? && current_time&.to_date.present? ? (new_eta - current_time).to_i : 1

    total_days = (new_eta / 1.day).to_i # counting total days
    leftover_seconds = new_eta % 1.day

    hours = (leftover_seconds / 1.hour).to_i
    minutes = (leftover_seconds % 1.hour / 1.minute).to_i
    seconds = (leftover_seconds % 1.minute).to_i

    # merge minutes & deconds into fractional hours
    total_hours = hours + (minutes / 60.0) + (seconds / 3600.0) # counting total hours + minutes + seconds

    Rails.logger.info("#{total_days} total_days #{self.id}")
    Rails.logger.info("#{total_hours} total_hours #{self.id}")
    [total_days, total_hours]
  end

  def delivered_at_should_be_valid
    if  ((state == DELIVERED && (changes[:delivered_at].present? || changes[:vehicle_arrived_at_destination_at].present?)) || (state_changed? && changes[:state].last == DELIVERED)) && (delivered_at.present? || vehicle_arrived_at_destination_at.present?)
      delivery_date = self.delivered_at.to_date
      if delivery_date > Date.current
        errors.add(:base, 'Delivery time cannot be in future')
       elsif dispatch_date.present? && !skip_dispatch_date_validation? && (dispatch_date > self.delivered_at)
        errors.add(:base, "Delivery time cannot be earlier than #{TranstechHelper.notify_date(dispatch_date)}")
      elsif vehicle_arrived_at_destination_at.present? && vehicle_arrived_at_destination_at > delivered_at
        errors.add(:base, 'Reached Destination Time cannot be greater than Delivered Time')
      elsif vehicle_arrived_at_destination_at.present? && dispatch_date.present? && !skip_dispatch_date_validation? && (dispatch_date > self.vehicle_arrived_at_destination_at)
        errors.add(:base, "Reached Destination time cannot be earlier than #{TranstechHelper.notify_date(dispatch_date)}")
      elsif earliest_delivery_date > delivery_date
        errors.add(:base, "Delivery time cannot be earlier than #{TranstechHelper.notify_date_without_time(earliest_delivery_date)}")
      end
    end
  end

  def set_current_location_facility_id

    return if current_location_facility_id.present?
    #TODO: We may need some logic here later to determine when to default serving facility
    if serving_facility_at_origin_id.present? && is_pickup_from_door.to_s.present? && !is_pickup_from_door
      self.current_location_facility_id = serving_facility_at_origin_id
    elsif is_booking? && serving_facility_at_origin.present? && !is_full_load &&
              request_id.blank? && (read_attribute(:number).present? || generate_lr_number?)
      self.current_location_facility_id = serving_facility_at_origin_id
    elsif consignor_address_id.present?
      self.current_location_facility_id = consignor_address_id
    elsif requestable.present? && requestable.respond_to?(:current_location_facility_id) && requestable.current_location_facility_id.present?
      self.current_location_facility_id = requestable.current_location_facility_id
    elsif serving_facility_at_origin_id.present?
      self.current_location_facility_id = serving_facility_at_origin_id
    end

    
  end

  def reset_current_location_facility_id
    set_current_location_facility_id if !new_record? && created? && consignor_address_id_changed?
  end


  def uniqueness_of_barcoded_items
    if barcoded_items.present?
      duplicates = barcoded_items.map { |b| b.barcode.to_s }.duplicates
      if duplicates.present?
        errors.add(:base, "Barcode #{duplicates.to_sentence} found more than once, please remove the duplicates.")
      end
    end
  end

## Commenting out consolidate/deconsolidate related code ##
  # def self.consolidated_weight_and_measure(lrs)
  #   weight_measure = (Request::ROAD_WEIGHT_MEASURES & lrs.map(&:weight_measure)).first
  #   weight = lrs.inject(0) { |sum, lr| sum+= lr.send("weight_in_#{weight_measure.downcase}"); sum}
  #   return weight, weight_measure
  # end

  def inventory_update_reqd_at(facility,owner)
    owner.present? && facility.present? && facility.track_inventory? && facility.company.try(:adjust_lr_inventory_for, owner)
  end

  def inventory_update_reqd_at_source
    r = extn_attr "inventory_update_reqd_at_source" do 
      v = inventory_update_reqd_at(source_inventory_facility, source_inventory_owner) 
      [ v , true ]
    end
    r.is_a?(String) ? r == "true" : r
  end

  def inventory_update_reqd_at_target
    r = extn_attr "inventory_update_reqd_at_target" do 
      v = inventory_update_reqd_at(target_inventory_facility, target_inventory_owner)
      [ v, true ]
    end
    r.is_a?(String) ? r == "true" : r
  end

  def source_inventory_update!
    Lr.transaction do
      lr_contents.each do |line|
        next if line.product_id.blank? || line.units <= 0 # skip if product id is not known
        if line.require_location_level_pick?
          raise ShipxException.new("Pick information not entered for #{self.number}", self) if line.lr_pick_details.blank?

          line.lr_pick_details.each do |pick|
            inventory_upd_queue = InventoryUpdateQueue.new(:manufacturer_id => line.product.shipper_id,
                                 :product_id => line.product_id,
                                 :owner_id => source_inventory_owner.id,
                                 :facility_id => source_inventory_facility.id,
                                 :location => shipping_dock_location,
                                 :inventory_reference => pick.inventory_reference,
                                 :fifo_no => pick.fifo_no,
                                 :operation => Inventory::SHIPPING,
                                 :operation_date => self.dispatch_date||Time.current,
                                 :tran_quantity =>  pick.units,
                                 :operator => InventoryUpdateQueue::REMOVE,
                                 :manifest_id => self.last_manifest[0], # TODO: we need to determine if it is pick up manifest
                                 :consignment_id => self.id,
                                 :current_user_id => updater_id
                                )
            if SidekiqWorker.is_worker_active?(InventoryUpdateQueueUpdateWorker)
              Rails.logger.info("LR---source_inventory_update!---InventoryUpdateQueueUpdateWorker---")
              InventoryUpdateQueueUpdateWorker.perform_async(inventory_upd_queue.attributes, false, false)
            else
              Rails.logger.info("LR---source_inventory_update!---DelayedJob---")
              InventoryUpdateQueue.send_later(:update, inventory_upd_queue, false, false)
            end
          end
        else
          inventory_upd_queue = InventoryUpdateQueue.new(:manufacturer_id => line.product.shipper_id,
                                 :product_id => line.product_id,
                                 :owner_id => source_inventory_owner.id,
                                 :facility_id => source_inventory_facility.id,
                                 :location => Location::SYSTEM_LOCATION,
                                 :inventory_reference => '',
                                 :fifo_no => '',
                                 :additional_reference => line.inventory_reference, #in case of inv not tracked by loc, keep inv ref in addnl ref
                                 :operation => Inventory::SHIPPING,
                                 :operation_date => self.dispatch_date||Time.current,
                                 :tran_quantity =>  line.units,
                                 :operator => InventoryUpdateQueue::REMOVE,
                                 :manifest_id => self.last_manifest[0], # TODO: we need to determine if it is pick up manifest
                                 :consignment_id => self.id,
                                 :current_user_id => updater_id
                                )
          if SidekiqWorker.is_worker_active?(InventoryUpdateQueueUpdateWorker)
            Rails.logger.info("LR---source_inventory_update!---InventoryUpdateQueueUpdateWorker---")
            InventoryUpdateQueueUpdateWorker.perform_async(inventory_upd_queue.attributes, false, false)
          else
            Rails.logger.info("LR---source_inventory_update!---DelayedJob---")
            InventoryUpdateQueue.send_later(:update, inventory_upd_queue, false, false)
          end
        end
      end
    end
  end

=begin
  def target_intransit_inventory_add
    Lr.transaction do
      lr_contents.each do |line|
        next if line.product_id.blank? || line.units <= 0 # skip if product id is not known
        inventory_upd_queue = InventoryUpdateQueue.new(:manufacturer_id => line.product.shipper_id,
                                 :product_id => line.product_id,
                                 :owner_id => target_inventory_owner.id,
                                 :facility_id => target_inventory_facility.id,
                                 :location => Inventory::INTRANSIT_LOCATION,
                                 :operation => Inventory::SHIPPING,
                                 :manifest_id => self.last_manifest[0], # TODO: we need to determine if it is delivery manifest
                                 :consignment_id => self.id,
                                 :operation_date => self.loading_finished_at,
                                 :tran_quantity => line.units
                                )
        Inventory.send_later(:adjust, inventory_upd_queue)
        #Inventory.adjust(inventory_upd_queue)
      end
    end
  end

  def target_intransit_inventory_remove
    Lr.transaction do
      lr_contents.each do |line|
        next if line.product_id.blank? || line.units <= 0 # skip if product id is not known
        inventory_upd_queue = InventoryUpdateQueue.new(:manufacturer_id => line.product.shipper_id,
                                 :product_id => line.product_id,
                                 :owner_id => target_inventory_owner.id,
                                 :facility_id => target_inventory_facility.id,
                                 :location => Inventory::INTRANSIT_LOCATION,
                                 :operation => Inventory::RECEIVING,
                                 :manifest_id => self.last_manifest[0], # TODO: we need to determine if it is delivery manifest
                                 :consignment_id => self.id,
                                 :operation_date => self.delivered_at,
                                 :tran_quantity => -1 * line.units
                                )
        Inventory.send_later(:adjust, inventory_upd_queue)
        #Inventory.adjust(inventory_upd_queue)
      end
    end
  end
=end

  def target_inventory_update!
    Lr.transaction do
      _location = track_inventory_by_location_at_target? ? receiving_dock_location : Location::SYSTEM_LOCATION
      lr_contents.each do |line|
        _units = line.units_delivered || line.units
        _operation_date = self.delivered_at||Time.current
        if track_inventory_by_location_at_target?
          _inventory_reference = line.inventory_reference
          _additional_reference = nil
        else
          _inventory_reference = ''
          _additional_reference = line.inventory_reference
        end
        next if line.product_id.blank? || _units <= 0 # skip if product id is not known
        inventory_upd_queue = InventoryUpdateQueue.new(
                                 :manufacturer_id => line.product.shipper_id,
                                 :product_id => line.product_id,
                                 :owner_id => target_inventory_owner.id,
                                 :facility_id => target_inventory_facility.id,
                                 :location => _location,
                                 :inventory_reference => _inventory_reference,
                                 :fifo_no => Inventory.fifo_no_for(_operation_date),
                                 :additional_reference => _additional_reference,
                                 :operation => Inventory::RECEIVING,
                                 :operation_date => _operation_date,
                                 :tran_quantity => _units,
                                 :operator => InventoryUpdateQueue::ADD,
                                 :manifest_id => self.last_manifest[0], # TODO: we need to determine if it is delivery manifest
                                 :consignment_id => self.id,
                                 :current_user_id => updater_id
                                )
        if SidekiqWorker.is_worker_active?(InventoryUpdateQueueUpdateWorker)
          Rails.logger.info("LR---target_inventory_update!---InventoryUpdateQueueUpdateWorker---")
          InventoryUpdateQueueUpdateWorker.perform_async(inventory_upd_queue.attributes, false, false)
        else
          Rails.logger.info("LR---target_inventory_update!---DelayedJob---")
          InventoryUpdateQueue.send_later(:update, inventory_upd_queue, false, false)
        end
      end
    end
  end

  def pick_inventory_update!
    Lr.transaction do
      lr_contents.each do |line|
        next if line.product_id.blank? || line.units <= 0 # skip if product id is not known
          raise ShipxException.new("Pick information not entered for #{self.number}", self) if line.lr_pick_details.blank?

          line.lr_pick_details.each do |pick|
            inventory_upd_queue = InventoryUpdateQueue.new(:manufacturer_id => line.product.shipper_id,
                                 :product_id => line.product_id,
                                 :owner_id => source_inventory_owner.id,
                                 :facility_id => source_inventory_facility.id,
                                 :location => pick.location,
                                 :inventory_reference => pick.inventory_reference,
                                 :fifo_no => pick.fifo_no,
                                 :operation => Inventory::INVENTORY_PICK,
                                 :operation_date => Time.current,
                                 :tran_quantity =>  pick.units,
                                 :to_location => shipping_dock_location,
                                 :to_inventory_reference => pick.inventory_reference,
                                 :operator => InventoryUpdateQueue::MOVE,
                                 :consignment_id => self.id,
                                 :current_user_id => updater_id
                                )
            if SidekiqWorker.is_worker_active?(InventoryUpdateQueueUpdateWorker)
              Rails.logger.info("LR---pick_inventory_update!---InventoryUpdateQueueUpdateWorker---")
              InventoryUpdateQueueUpdateWorker.perform_async(inventory_upd_queue.attributes, false, false)
            else
              Rails.logger.info("LR---pick_inventory_update!---DelayedJob---")
              InventoryUpdateQueue.send_later(:update, inventory_upd_queue, false, false)
            end
        end
      end
    end
  end

  def undo_pick_inventory_update!
    Lr.transaction do
      lr_contents.each do |line|
        next if line.product_id.blank? || line.units <= 0 # skip if product id is not known
          raise ShipxException.new("Pick information not entered for #{self.number}", self) if line.lr_pick_details.blank?

          line.lr_pick_details.each do |pick|
            inventory_upd_queue = InventoryUpdateQueue.new(:manufacturer_id => line.product.shipper_id,
                                 :product_id => line.product_id,
                                 :owner_id => source_inventory_owner.id,
                                 :facility_id => source_inventory_facility.id,
                                 :location => shipping_dock_location,
                                 :inventory_reference => pick.inventory_reference,
                                 :fifo_no => pick.fifo_no,
                                 :operation => Inventory::INVENTORY_UNPICK,
                                 :operation_date => Time.current,
                                 :tran_quantity =>  pick.units,
                                 :to_location => pick.location,
                                 :to_inventory_reference => pick.inventory_reference,
                                 :operator => InventoryUpdateQueue::MOVE,
                                 :consignment_id => self.id,
                                 :current_user_id => updater_id
                                )
            if SidekiqWorker.is_worker_active?(InventoryUpdateQueueUpdateWorker)
              Rails.logger.info("LR---undo_pick_inventory_update!---InventoryUpdateQueueUpdateWorker---")
              InventoryUpdateQueueUpdateWorker.perform_async(inventory_upd_queue.attributes, false, false)
            else
              Rails.logger.info("LR---undo_pick_inventory_update!---DelayedJob---")
              InventoryUpdateQueue.send_later(:update, inventory_upd_queue, false, false)
            end
        end
      end
    end
  end

  def set_weight_if_empty
    #if self.consignment_contents.all? { |c| c.units.present? && c.unit_weight.present? }
    if weight.blank? || weight <= 0.0
      self.weight, self.weight_measure = invoice_weight_in_default_measure
      self.weight, self.weight_measure = content_weight_in_default_measure if weight.blank? || weight <= 0.0
      self.weight_updated_manually = false
    else
      self.weight_updated_manually = true
    end
    true
  end

  def content_weight_in_default_measure
    default = shipper.try(:default_weight_measure).presence || KGS
    return [send("contents_weight_in_#{default.downcase}".to_sym), default]
  end

  def invoice_weight_in_default_measure
    default = shipper.try(:default_weight_measure).presence || KGS

    return [send("invoice_weight_in_#{default.downcase}".to_sym), default]
  end

  def invoice_volumetric_weight_in_default_measure
    default = shipper.try(:default_weight_measure).presence || KGS
    return [send("invoice_volumetric_weight_in_#{default.downcase}".to_sym), default]
  end

  def content_volumetric_weight_in_default_measure
    default = shipper.try(:default_weight_measure).presence || KGS
    return [send("content_volumetric_weight_in_#{default.downcase}".to_sym), default]
  end

  def product_volumetric_weight_in_default_measure
    default = shipper.try(:default_weight_measure).presence || KGS
    return [send("product_volumetric_weight_in_#{default.downcase}".to_sym), default]
  end

  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    define_method("product_volumetric_weight_in_#{to_measure.downcase}") {
      lr_products_weights = contents.map do |c|
        TranstechHelper.convert_weight(c.weight_measure.presence || c.unit_weight_measure.presence || 'Kgs', c.product_volumetric_weight.to_f, to_measure) if c.product_volumetric_weight.present?
      end
      return nil unless lr_products_weights.all?
      lr_products_weights.present? ? lr_products_weights.sum.to_f : nil
    }
  end

  # Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
  #   define_method("contents_weight_in_#{to_measure.downcase}") {
  #     lr_contents.map do |c|
  #       TranstechHelper.convert_weight(c.weight_measure.presence || c.unit_weight_measure.presence || 'Kgs', c.weight_input.presence || (c.units.to_f * c.unit_weight.to_f), to_measure) if c.weight_input.present? || (c.units.present? && c.unit_weight.present?)
  #     end.compact.sum.to_f
  #   }
  # end

  # Dynamically define methods like contents_weight_in_kgs, contents_weight_in_ton, etc.
  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    define_method("contents_weight_in_#{to_measure.downcase}") do
      lr_contents
        .select { |c| c.weight_input.present? || (c.units.present? && c.unit_weight.present?) }
        .map do |c|
          from_measure = c.weight_measure.presence || c.unit_weight_measure.presence || "Kgs"
          raw_weight   = c.weight_input.presence || (c.units.to_f * c.unit_weight.to_f)
          TranstechHelper.convert_weight(from_measure, raw_weight, to_measure)
        end
        .compact
        .sum
        .to_f
    end
  end

  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    define_method("content_volumetric_weight_in_#{to_measure.downcase}") {
      lr_contents_weights = contents.map do |c|
        TranstechHelper.convert_weight(c.weight_measure.presence || c.unit_weight_measure.presence || 'Kgs', c.volumetric_weight_input.to_f, to_measure) if c.volumetric_weight_input.present?
      end.compact
      lr_contents_weights.present? ? lr_contents_weights.sum.to_f : nil
    }
  end

  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    define_method("invoice_weight_in_#{to_measure.downcase}") {
      consignment_invoice.map do |ci|
        TranstechHelper.convert_weight(ci.weight_measure, ci.weight.to_f, to_measure) if ci.weight_measure.present? && ci.weight.present?
      end.compact.sum.to_f
    }
  end

  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    define_method("invoice_volumetric_weight_in_#{to_measure.downcase}") {
      vol_wts = consignment_invoice.map do |ci|
        TranstechHelper.convert_weight(ci.weight_measure, ci.volumetric_weight.to_f, to_measure) if ci.weight_measure.present? && ci.volumetric_weight.present?
      end.compact
      vol_wts.present? ? vol_wts.sum.to_f : nil
    }
  end

  def set_volume_if_empty
    if volume.blank? || volume <= 0.0
      set_volume_updated_manually_flag(false)
      recompute_volume_if_required
    else
      set_volume_updated_manually_flag(true)
    end
    true
  end

  def validate_number_against_range
    unless @generated_lr_number
      lr_range_id = self.number_generated_from_lr_range_id
      if lr_range_id.present?
        lr_ranges = [service_provider.lr_ranges.find_by_id(lr_range_id.to_i)].compact
        errors.add(:base, "Could not find matching Lr number range for LR number #{read_attribute(:number)}") if lr_ranges.blank?
      else
        lr_ranges = lr_ranges_for(:validation)
      end
      if lr_ranges.present? && !lr_ranges.detect{ |range| range.validate_number(read_attribute(:number))}
        errors.add(:base, "Invalid LR number")
      end
    end
  end

  def check_for_lr_number
    errors.add(:number, '^LR number should be provided') if read_attribute(:number).blank?
  end

  def get_volume_from_lr_contents
    content_uom = lr_contents.detect(&:uom).try(:uom)
    volume, to_dim_measure = 0.0, TranstechHelper.dimension_uom_for_volume(content_uom) || "feet"
    self.lr_contents.each do |c|
      if c.units.present? && c.uom.present? && c.length.present? && c.width.present? && c.height.present?
        volume_in_uom = c.units * c.length.to_f * c.width.to_f * c.height.to_f
        volume += TranstechHelper.convert_volume(c.uom, volume_in_uom, to_dim_measure, shipx_customer&.use_acft)
      end
    end
    return [volume.to_f.round(3), TranstechHelper.volume_measure_for(to_dim_measure)]
  end

  def add_consignor_consignee_details
    unescape_address_lines
    self.consignor_company_name = consignor_company.name if consignor_company_name.blank? && consignor_company.present?
    add_consignor_address_from_facility if consignor_address_missing?
    self.consignee_company_name = consignee_company.name if consignee_company_name.blank? && consignee_company.present?
    add_consignee_address_from_facility if consignee_address_missing?
  end

  def unescape_address_lines
    [:consignor_address_line1, :consignor_address_line2, :consignor_city, :consignor_state].each do |elem|
      value = self.send(elem).try(:strip)
      self.send(elem.to_s + '=', CGI.unescapeHTML(value)) if value.present?
    end

    [:consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state].each do |elem|
      value = self.send(elem).try(:strip)
      self.send(elem.to_s + '=', CGI.unescapeHTML(value)) if value.present?
    end
  end

  def consignor_address_missing?
    [consignor_address_line1, consignor_address_line2, consignor_city, consignor_pin, consignor_state].detect(&:present?).blank?
  end

  def consignee_address_missing?
    [consignee_address_line1, consignee_address_line2, consignee_city, consignee_pin, consignee_state].detect(&:present?).blank?
  end

  def add_consignor_address_from_facility
    if consignor_address.present?
      auto_data = consignor_address.autocomplete_data
      self.consignor_address_line1 = auto_data[:address_line1]
      self.consignor_address_line2 = auto_data[:address_line2]
      self.consignor_address_line3 = auto_data[:address_line3]
      self.consignor_city = auto_data[:city]
      self.consignor_state = auto_data[:state]
      self.consignor_pin = auto_data[:pin]
      self.consignor_name = auto_data[:user_name] if consignor_name.blank?
      self.consignor_phone = auto_data[:user_phone] if consignor_phone.blank?
      self.consignor_email = auto_data[:user_email] if consignor_email.blank?
    end
  end
  def add_consignee_address_from_facility
    if consignee_address.present?
      auto_data = consignee_address.autocomplete_data
      self.consignee_address_line1 = auto_data[:address_line1]
      self.consignee_address_line2 = auto_data[:address_line2]
      self.consignee_address_line3 = auto_data[:address_line3]
      self.consignee_city = auto_data[:city]
      self.consignee_state = auto_data[:state]
      self.consignee_pin = auto_data[:pin]
      self.consignee_name = auto_data[:user_name] if consignee_name.blank?
      self.consignee_phone = auto_data[:user_phone] if consignee_phone.blank?
      self.consignee_email = auto_data[:user_email] if consignee_email.blank?
    end
  end

  def remove_facility_ids_if_adddress_changed
    remove_consignee_facility_id_if_address_changed
    remove_consignor_facility_id_if_address_changed
  end

  def remove_consignee_facility_id_if_address_changed
    if consignee_address_id.present? && consignee_address_attrs_changed?
      if consignee_address.blank? ||
         address_element_changed(consignee_address.city, consignee_city) ||
         address_element_changed(consignee_address.state, consignee_state) ||
         address_element_changed(consignee_address.pin, consignee_pin) ||
         address_element_changed(consignee_address.address_line1, consignee_address_line1) ||
         #address_element_changed(consignee_address.address_line3, consignee_address_line3) ||
         address_element_changed(consignee_address.address_line2, consignee_address_line2)

        self.consignee_address_id = nil
      end
    elsif (created? || pickup_recorded?) && consignee_address.present? && address_changed_between_lr_and_facility('consignee')
      add_consignee_address_from_facility
    end
  end

  def consignee_address_attrs_changed?
    (consignee_address_line1_changed? || consignee_address_line2_changed? || consignee_city_changed? || 
      consignee_state_changed? || consignee_pin_changed?)
  end

  def remove_consignor_facility_id_if_address_changed
    if consignor_address_id.present? && consignor_address_attrs_changed?
      if consignor_address.blank? ||
         address_element_changed(consignor_address.city, consignor_city) ||
         address_element_changed(consignor_address.state, consignor_state) ||
         address_element_changed(consignor_address.pin, consignor_pin) ||
         address_element_changed(consignor_address.address_line1, consignor_address_line1) ||
         #address_element_changed(consignor_address.address_line3, consignor_address_line3) ||
         address_element_changed(consignor_address.address_line2, consignor_address_line2)

        self.consignor_address_id = nil
      end
    elsif created? && consignor_address.present? && address_changed_between_lr_and_facility('consignor')
      add_consignor_address_from_facility
    end
  end

  def consignor_address_attrs_changed?
    (consignor_address_line1_changed? || consignor_address_line2_changed? || consignor_city_changed? || 
      consignor_state_changed? || consignor_pin_changed?)
  end

  def address_changed_between_lr_and_facility(type)
    if type == 'consignor'
      ((consignor_address_line1.to_s.strip != consignor_address.address_line1.to_s.strip) ||
       (consignor_address_line2.to_s.strip != consignor_address.address_line2.to_s.strip) ||
       (consignor_city.to_s.strip != consignor_address.city.to_s.strip) ||
       (consignor_state != consignor_address.state) ||
       (consignor_pin != consignor_address.pin))
    else
      ((consignee_address_line1.to_s.strip != consignee_address.address_line1.to_s.strip) ||
       (consignee_address_line2.to_s.strip != consignee_address.address_line2.to_s.strip) ||
       (consignee_city.to_s.strip != consignee_address.city.to_s.strip) ||
       (consignee_state != consignee_address.state) ||
       (consignee_pin != consignee_address.pin))
    end
  end

  def address_element_changed(from_facility, from_column)
    from_column.present? && (from_facility.blank? || from_facility.strip != from_column.strip)
  end

  def send_rating_failed_message
    recipients = rating_failed_message_recipient_facility_ids
    return unless recipients.present?

    message_subject = "Rating failed for Consignment#: #{number}"

    message_body = ""
    message_body << "Consignment#: #{number}\n"
    message_body << "From: #{consignor_company_name} - #{consignor_address_text}\n"
    message_body << "To: #{consignee_company_name} - #{consignee_address_text}\n"
    message_body << "Service Provider: #{service_provider.try(:name)}\n"
    message_body << "Service: #{provided_service_name}\n"

    message_detail= service_provider.message_details.build(
      :message_type => MessageDetail::FREIGHT_RATING_EXCEPTIONS,
      :subject   => message_subject,
      :body      => message_body,
      :sender    => User.shipx_admin)

    message_detail.recipients = recipients
    message_detail.save!
  end

  def rating_failed_message_recipient_facility_ids
    Array.new.tap do |recipients|
      if ShipxCustomer.shipx_customer?(service_provider_id)
        recipients.push(serving_facility_at_origin_id)
        recipients.push(service_provider.try(:primary_facility_id))
      end
      if ShipxCustomer.shipx_customer?(shipper_id)
        recipients.push(shipper.try(:primary_facility_id))
        recipients.push(consignee_address_id) if shipper_id == consignee_company_id
        recipients.push(consignor_address_id) if shipper_id == consignor_company_id
      end
    end.compact.uniq
  end

  def build_pick_details(attrs)
    self.shipping_dock_location = attrs[:shipping_dock_location]
    self.loading_supervisor_id = attrs[:loading_supervisor_id]
    record_pickup

    attrs[:lr_contents_attributes].each do |k, _content_attrs|
      _lr_content = lr_contents.select { |x| x.id == _content_attrs[:id].to_i }.try(:first)
      raise ShipxException.new("Invalid consignment line", self) if _lr_content.blank?
      next unless _content_attrs[:lr_pick_details_attributes]
      _content_attrs[:lr_pick_details_attributes].each do |k1, _pick_attrs|
        next if _pick_attrs[:inventory_id].blank?
        _lr_pick_detail = _lr_content.lr_pick_details.build
        _lr_pick_detail.inventory_id = _pick_attrs[:inventory_id]
        _lr_pick_detail.units = _pick_attrs[:units] if _pick_attrs[:units].present?
      end
    end
  end

  def validate_pick_details
    valid?

    if track_inventory_by_location_at_source?
      if shipping_dock_location.blank?
        errors.add(:shipping_dock_location, "^Shipping location is not specified")
      elsif !source_inventory_facility.valid_location?(shipping_dock_location)
        errors.add(:shipping_dock_location, "^Shipping location is invalid")
      end

      lr_contents.each do |c|
        if c.over_pick?
          errors.add(:base, "Cannot pick more than line quantity for #{c.product_name}") if c.over_pick?
        elsif !c.pick_complete?
          errors.add(:base, "Pick information is not complete for #{c.product_name}")
        end
      end

      lr_contents.map(&:lr_pick_details).flatten.group_by(&:inventory_id).each do |k, v|
        next unless k
        available_units = Inventory.find_by_id(k).try(:quantity).to_f
        selected_units = v.inject(0) { |sum, pick_dtl| sum += pick_dtl.units.to_f; sum }
        if selected_units > available_units
          errors.add(:base, "Only #{available_units} units available at #{v[0].location}. Trying to pick #{selected_units}")
        end
      end
    end
    errors.blank?
  end

  def product_ids_selected_if_inventory_tracking
    missing_products, static_uom_products = [], []
    Rails.logger.info("RUSHI123:: lr_contents::::#{lr_contents}")
    lr_contents.each do |content|
      if content.product.blank?
        missing_products << content.product_name.presence || '""'
      elsif content.product.unit_type != content.unit_type && !content.product.uom_can_be_overridden
        static_uom_products << content.product_name.presence || '""'
      end
    end
    if missing_products.present?
      errors.add(:base, "Invalid products selected: #{missing_products.join(', ')}")
    elsif static_uom_products.present?
      errors.add(:base, "Unit type cannot be modified for the products: #{static_uom_products.join(', ')}")
    end
  end

  def merge_attributes_delivery(attrs={})
    attrs ||= {}
    if has_delivery_content_attributes(attrs)
      attrs["lr_contents_attributes"].each do |key, content|
        units_short = content["units"].to_f - content["units_delivered"].to_f
        content.merge!("is_delivered" => true, "units_short" => units_short)
      end
    else
      _content_id = attrs["lr_contents_attributes"].try(:map) {|l, v| v["id"]}.try(:flatten).try(:compact).try(:first)
      _parent_lr = _content_id.present? ? LrContent.find_by_id(_content_id).try(:lr) : parent_lr
      if lr_contents.blank? && _parent_lr.present? && _parent_lr.request_rto? && _parent_lr.try(:has_delivery_content_attributes, attrs)
        parent_attrs = attrs.slice("lr_contents_attributes")
        _parent_lr.attributes = parent_attrs
        _parent_lr.save
      end
      attrs = attrs.reject{ |k, v| k.to_s == "lr_contents_attributes" }
      lr_contents.each do |content|
        content.units_delivered = content.units.to_f
        content.is_delivered = true
      end
    end
  attrs["transport_order_extension_attributes"]["id"] = self.transport_order_extension.try(:id) if attrs["transport_order_extension_attributes"].present?
  attrs.delete(:delivered_at) if attrs[:delivered_at].present? && self.delivered_at == Time.zone.parse(attrs[:delivered_at].to_s)
  attrs.delete(:vehicle_arrived_at_destination_at) if attrs[:vehicle_arrived_at_destination_at].present? && self.vehicle_arrived_at_destination_at == Time.zone.parse(attrs[:vehicle_arrived_at_destination_at].to_s)
    self.attributes = attrs
  end
  def has_delivery_content_attributes(attrs)
    contents = attrs.try(:[], "lr_contents_attributes")
    contents.present? && (contents.values.map { |c| c["id"].to_i } - lr_contents.map(&:id)).blank?
  end

  def validate_for_delivery(is_dispatched)
    current_user = get_current_user
    valid?
    if !is_self_pickup_or_delivery? && !is_dispatched && inventory_update_reqd_at_source
      errors.add(:base, "Dispatch is not recorded for consignment")
    end

    if track_inventory_by_location_at_target?
      if receiving_dock_location.blank?
        errors.add(:base, "Receiving location not specified")
      elsif !target_inventory_facility.valid_location?(receiving_dock_location)
        errors.add(:base, "Invalid receiving location")
      end
    end

    if is_cost_plus_model && pending_charge_updates.to_s.blank?   ## to_s to address false
      errors.add(:base, "Please confirm whether procurement charges entry is completed")
    end

    if on_hold?.present?
      errors.add(:base, "Consignment is on hold; cannot record delivery")
    end

    if !skip_late_delivery_reason && late_delivery? && !reason_for_delay.present?
      errors.add(:base, "Select the reason for delivery delay")
    end

    if is_delivery_by_package_scan && delivery_by_package_scan? && number_of_packages != no_of_delivered_packages
      errors.add(:base, "Please scan the packages")
    end

    if delivery_ref1_type.present? && !is_reference_type1_valid?(delivery_ref1_type)
      errors.add(:base, "Invalid reference type 1")
    end

    if (delivery_ref1.present? && delivery_ref1_type.blank?) ||
         (delivery_ref1.blank? && delivery_ref1_type.present?)
      errors.add(:base, "Either Delivery Ref1 type and value should be provided or both should be empty")
    end

    if (delivery_ref2.present? && delivery_ref2_type.blank?) ||
         (delivery_ref2.blank? && delivery_ref2_type.present?)
      errors.add(:base, "Either Delivery Ref2 type and value should be provided or both should be empty")
    end

    if delivery_ref2_type.present? && !is_reference_type2_valid?(delivery_ref2_type)
      errors.add(:base, "Invalid reference type 2")
    end

    if temperature_controlled? && temperature.nil?
      errors.add(:base, "Temperature should be entered")
    end

    if is_cod? && balance_cod_amount > 0
      errors.add(:base, "Please confirm COD Payment received")
    end

    if is_master_to_pay? && balance_to_pay_amount_to_be_completed.to_f > 0 && !self.is_secondary? &&
        (invoice.blank? || credit_ledger.blank?) && 
        !current_user&.can_deliver_to_pay_without_payment?(self)
        errors.add(:base, "Please confirm 'To Pay' Payment received")
    end

    if errors.present?
      logger.debug "Not Ready to deliver: " + errors.full_messages.join(",\n");
    end

    errors.blank?
  end

  def credit_ledger
    @credit_ledger ||= invoice&.credit_ledger
  end

  def procurement_challans_with_weighting
    # returns of format [challan, factor] where factor indicates how much of charge to be considered for cost plus
    Array.new.tap do |challans|
      procurement_request.transport_orders.each { |to| challans << [to, 1] if !to.canceled? && to.total_charge.to_f > 0 } if procurement_request

      to = find_secondary_transport_order_for(from_challan_id) if from_challan_id.present?
      challans << [to, 1] if to.present? && !to.canceled? && to.total_charge.to_f > 0

      manifests.each { |manifest| challans.push(*manifest.challans_with_weighting_for(self)) }
    end
  end

  def find_secondary_transport_order_for(_id)
    quote.procurement_requests.map { |pr| pr.challans.find_by_id(_id) }.flatten.compact.first if _id.present? && quote.present?
  end

  def set_last_known_transit_point_id
    old_current_location = changes['current_location_facility_id'].try(:first)
    self.last_known_transit_point_id = old_current_location if old_current_location.present? && ([consignor_address_id, serving_facility_at_origin_id].include?(old_current_location) ||
                                                                                                  transit_points.include?(old_current_location))
  end

  def normalize_invoice_number
    return unless self.read_attribute(:invoice_number).present?
    self.invoice_number = truncate_invoice_number(self.read_attribute(:invoice_number).split(/\s*,\s*/).map(&:strip).reject(&:blank?).join(', '))
  end

  def consignment_invoice_dates
    self.consignment_invoice.map(&:invoice_date).compact.join(', ')
  end

  def assign_invoice_number_for_lr
    return unless consignment_invoice.present?
    self.invoice_number = truncate_invoice_number(self.consignment_invoice.map(&:invoice_number).compact.join(', '))
  end


  def truncate_invoice_number(inv_number)
    return inv_number if inv_number.blank? || inv_number.size < 1000
    inv_number[0..990] + " ....."
  end

  def split_invoice_number(invoice_no)
    return [] unless invoice_no.present?
    _inv_array = invoice_no.split(", ")
    _inv_array.pop if _inv_array.last.ends_with?(".....")
    _inv_array
  end

  def invoice_number_should_be_unique_check
    return if self.canceled? || self.skip_duplicate_invoice_check.present? || self.read_attribute(:invoice_number).blank?
    change_attrs = ["invoice_number", "shipper_id"]
    change_attrs += ["consignor_address_id"] if invoice_number_validation_by_consignor_address?
    return unless self.new_record? || (self.changes.keys & change_attrs).present?

    new_invoice_numbers = []
    if new_record? || self.changes[:shipper_id].present? ||
        (invoice_number_validation_by_consignor_address? && self.changes[:consignor_address_id].present?)
      new_invoice_numbers = split_invoice_number(self.read_attribute(:invoice_number))
    elsif self.changes[:invoice_number].present?
      new_invoice_numbers = split_invoice_number(self.changes[:invoice_number].last) -
                              split_invoice_number(self.changes[:invoice_number].first)
    end

    base_query = Lr.where(shipper_id: shipper_id).uncanceled 
    base_query = base_query.where(consignor_address_id: consignor_address_id) if invoice_number_validation_by_consignor_address?
    base_query = base_query.where('ready_for_pickup_at > ?', 7.days.ago.beginning_of_day)

    new_invoice_numbers.each do |inv|
      inv = Regexp.escape(inv)
      if self.requestable.present?
        matching_consignments = base_query.where(invoice_number: inv)
      else
        matching_consignments = base_query.where("invoice_number RLIKE ?", "(^#{inv},)|(, #{inv},)|(, #{inv}$)|(^#{inv}$)")
      end
      matching_consignments = matching_consignments.where("id != ?", self.id) if !new_record?
      errors.add(:invoice_number, "Consignment #{matching_consignments.first.number} already exists for invoice number #{inv}") if matching_consignments.count.nonzero?
      errors.messages.delete(:"consignment_invoice.base") if errors.present? && errors.messages[:"consignment_invoice.base"] == errors.messages[:invoice_number]
      if errors.blank? && (invoice_number_validation_by_consignor_address? || invoice_number_validation_by_financial_year?) && consignment_invoice.present?
        message = consignment_invoice.map(&:validate_invoice_number).flatten.uniq.compact.join(', ')
        errors.add(:invoice_number, message) if message.present?
      end
    end
  end

  def secondary_transport_order_pod_attachments(additional_types=[])
    return [] unless secondary_transport_order.present?
    secondary_transport_order.respond_to?(:all_pod_attachments) ? secondary_transport_order.all_pod_attachments(additional_types) : secondary_transport_order.pod_attachments(additional_types)
  end
  
  def child_lrs_pod_attachments(additional_types=[])
    return [] unless child_lrs.present?
    child_lrs.map do |c_lr|
      c_lr.respond_to?(:all_pod_attachments) ? c_lr.all_pod_attachments(additional_types) : c_lr.pod_attachments(additional_types)
    end.compact.flatten.uniq
  end

  def invoice_number_size_validation
    if self.read_attribute(:invoice_number).present?
      errors.add(:invoice_number, "^Invoice Number size not more than 1000 letters") if self.read_attribute(:invoice_number).size > 1000
    end
  end

  def check_for_vehicle_inspection
    errors.add(:base, "^Vehicle inspection failed") if challan.try(:rejected_vehicle?)
  end

  def provided_service_option_for(sp)
    return unless sp.present? && provided_service_option.present?
    sp.provided_service_options.where(service_option_id: provided_service_option.service_option_id).first
  end

  def build_new_lastmile_delivery_request(user_id, from_facility_id, lastmile_service_provider_id, pickup_time=Time.current)
    self.build_procurement_request(:requester_id              => service_provider_id,
                                   :truck_category_id         => truck_category_id,
                                   :truck_size_id             => truck_category.try(:truck_size_id),
                                   :truck_type_id             => truck_category.try(:truck_type_id),
                                   :distance                  => distance,
                                   :weight                    => weight,
                                   :weight_measure            => weight_measure,
                                   :weight_updated_manually   => true,
                                   :is_full_load              => service.is_full_load,
                                   :consignor_company_id      => consignor_company_id,
                                   :consignee_company_id      => consignee_company_id,
                                   :ready_for_pickup_at       => pickup_time,
                                   :service_option_id         => provided_service_option.try(:service_option_id),
                                   :is_pickup_request         => true,
                                   :is_lastmile_request      => true,
                                   :pickup_request_transporter_id => lastmile_service_provider_id,
                                   :current_user              => User.find_by_id(user_id)
                                  ).tap do |pr|

      if from_facility_id.present?
        pr.origin_facility_id = from_facility_id
      else
        o_facility = (!delivered? && current_location_facility.presence) || consignor_address.presence
        pr.origin_facility_id = o_facility.try(:facility_for, service_provider_id, check_city=true).try(:id)
      end

      unless pr.origin_facility_id
        pr.pickup_area  = "#{consignor_address_line3} [#{consignor_pin}]"
        pr.origin_input = "#{consignor_city}, #{consignor_state}"
      end

      pr.destination_facility_id = consignee_address.try(:facility_for, service_provider_id, check_city=true).try(:id)

      unless pr.destination_facility_id
        pr.delivery_area     = "#{consignee_address_line3} [#{consignee_pin}]"
        pr.destination_input = "#{consignee_city}, #{consignee_state}"
      end
      pr.can_request_create_responses = false
    end
  end

  def on_dispatch_hold?
    consignment_holds.detect { |h| [ConsignmentHold::HOLD_ON_PERMITS, ConsignmentHold::HOLD_ON_MATERIAL].include?(h.hold_type) }.present?
  end

  ### Please add rub1.9 methods above this
  ### Please add ruby2 methods below this to avoid merge conflicts

  memoize :procurement_challans_with_weighting, :procurement_vendor_pickup_facility_id, :procurement_challans, :transit_points

end

# == Schema Information
#
# Table name: transport_orders
#
#  id                                   :integer          not null, primary key
#  number                               :string(50)
#  is_full_load                         :boolean
#  notes                                :text
#  response_id                          :integer
#  service_provider_pickup_contact_id   :integer
#  service_provider_delivery_contact_id :integer
#  vehicle_id                           :integer
#  driver1_id                           :integer
#  driver2_id                           :integer
#  loading_supervisor_id                :integer
#  pickup_reported_by                   :string(100)
#  vehicle_arrived_at                   :datetime
#  loading_finished_at                  :datetime
#  pickup_notes                         :text
#  pickup_location                      :string(100)
#  delivered_by_driver_id               :integer
#  delivered_by_vehicle_id              :integer
#  delivered_at_location                :string(100)
#  is_damaged                           :boolean
#  is_shortage                          :boolean
#  delivery_notes                       :text
#  delivered_to_contact_name            :string(100)
#  delivery_reported_by                 :string(100)
#  delivered_at                         :datetime
#  vehicle_arrived_at_destination_at    :datetime
#  creator_id                           :integer
#  updater_id                           :integer
#  created_at                           :datetime
#  updated_at                           :datetime
#  request_id                           :integer
#  state                                :string(20)
#  consignor_address_id                 :integer
#  consignee_address_id                 :integer
#  is_pickup_from_door                  :boolean
#  is_drop_to_door                      :boolean
#  weight                               :decimal(12, 3)
#  weight_measure                       :string(255)
#  payment_mode                         :string(255)
#  truck_category_id                    :integer
#  serving_facility_at_origin_id        :integer
#  serving_facility_at_destination_id   :integer
#  base_charge                          :decimal(12, 3)
#  gc_or_lr_charge                      :decimal(12, 3)
#  service_charge                       :decimal(12, 3)
#  total_charge                         :decimal(12, 3)
#  service_provider_id                  :integer
#  distance                             :decimal(12, 3)
#  consignor_company_id                 :integer
#  consignor_company_name               :string(150)
#  consignor_address_line1              :string(255)
#  consignor_address_line2              :string(255)
#  consignor_city                       :string(50)
#  consignor_state                      :string(50)
#  consignor_pin                        :string(8)
#  consignor_name                       :string(100)
#  consignor_email                      :string(50)
#  consignor_phone                      :string(20)
#  consignee_company_id                 :integer
#  consignee_company_name               :string(150)
#  consignee_address_line1              :string(255)
#  consignee_address_line2              :string(255)
#  consignee_city                       :string(50)
#  consignee_state                      :string(50)
#  consignee_pin                        :string(8)
#  consignee_name                       :string(100)
#  consignee_email                      :string(50)
#  consignee_phone                      :string(20)
#  shipper_id                           :integer
#  consignor_address_line3              :string(255)
#  consignee_address_line3              :string(255)
#  is_pickup_recorded                   :boolean
#  creator_shipper_facility_id          :integer
#  service_name                         :string(20)
#  provided_service_option_id           :integer
#  invoice_number                       :string(1000)
#  type                                 :string(20)
#  fleet_owner                          :string(50)
#  fleet_owner_contact                  :string(100)
#  number_of_stops                      :integer
#  dispatch_date                        :datetime
#  due_date                             :datetime
#  reason_for_canceling                 :integer
#  reason_for_canceling_additional_text :string(255)
#  ready_for_pickup_at                  :datetime
#  original_eta                         :datetime
#  service_id                           :integer
#  consignment_value                    :decimal(12, 3)
#  rating_rule_id                       :integer
#  contract_id                          :integer
#  is_rate_copied_from_response         :boolean
#  invoice_id                           :integer
#  lane_id                              :integer
#  current_location_facility_id         :integer
#  volume                               :decimal(12, 3)
#  weight_per_cft                       :decimal(12, 3)
#  mediator_id                          :integer
#  number_of_pieces                     :string(20)
#  lr_contents_count                    :integer          default(0)
#  is_secondary                         :boolean          default(FALSE)
#  current_eta                          :datetime
#  tracking_hash                        :string(21)
#  seal_number                          :string(20)
#  seal_broken                          :boolean
#  parent_lr_id                         :integer
#  receiving_dock_location              :string(255)
#  shipping_dock_location               :string(255)
#  from_challan_id                      :integer
#  weight_updated_manually              :boolean
#  pending_charge_updates               :boolean
#  service_lane_id                      :integer
#  last_known_transit_point_id          :integer
#  advance_hire_percentage              :decimal(12, 3)
#  consignee_country_code               :string(2)
#  consigonor_country_code              :string(2)
#  ref1                                 :string(255)
#  ref2                                 :string(255)
#  pickup_expected_at                   :datetime
#  reason_for_delay                     :integer
#  reason_for_delay_text                :string(255)
#  volumetric_weight_input              :decimal(12, 3)
#  volumetric_weight_input_measure      :string(255)
#  attached_vehicle_id                  :integer
#  distance_ran                         :decimal(12, 3)
#  odometer_start                       :decimal(12, 3)
#  odometer_end                         :decimal(12, 3)
#  extra_hours                          :decimal(12, 3)
#  outsourced_from_lr_id                :integer
#  print_count                          :integer          default(0)
#  package_print_count                  :integer          default(0)
#  reason_for_delay_code_id             :integer
#  last_event_at                        :datetime
#  attached_vehicle_order_id            :integer
#  volume_measure                       :string(10)
#  extn_attrs                           :binary(16777215)
#  archive                              :boolean          default(FALSE)
#  delivery_ref1                        :string(255)
#  delivery_ref2                        :string(255)
#  delivery_ref1_type                   :string(255)
#  delivery_ref2_type                   :string(255)
#
# Indexes
#
#  idx_transport_orders_on_sp_current_location               (service_provider_id,current_location_facility_id)
#  index_transport_orders_on_consignee_address_id            (consignee_address_id)
#  index_transport_orders_on_consignor_address_id            (consignor_address_id)
#  index_transport_orders_on_consignor_company_id            (consignor_company_id)
#  index_transport_orders_on_invoice_id                      (invoice_id)
#  index_transport_orders_on_invoice_number                  (invoice_number)
#  index_transport_orders_on_parent_lr_id                    (parent_lr_id)
#  index_transport_orders_on_request_id                      (request_id)
#  index_transport_orders_on_service_provider_id_and_number  (service_provider_id,number)
#  index_transport_orders_on_shipper_id_and_number           (shipper_id,number)
#  index_transport_orders_on_tracking_hash                   (tracking_hash)
#  index_transport_orders_on_vehicle_id                      (vehicle_id)
#
