require 'shipx/shipx'
require 'shipx/semaphore'
require 'memoist'
class TransportOrder < ActiveRecord::Base
  # extend ActiveSupport::Memoizable
  extend Memoist
  include ExtendedProperties
  include Semaphorizer
  include AdditionalCharges
  include ChargeCalculation
  include Notifiable
  include Xmlable
  # stampable
  has_many      :events,                    :as => :eventable,  :dependent => :destroy
  has_many      :attachments,               :as => :attachable, :dependent => :destroy, :class_name => '::Attachment'
  has_many      :charge_line_items,         :as => :chargeable, :dependent => :destroy
  has_many      :special_service_lines,     :as => :requestable,:dependent => :destroy
  has_many      :payments,                  :as => :payment_entity, :dependent => :destroy
  has_many      :supplementary_service_orders,   :as => :provided_for, :dependent => :destroy
  has_many      :message_details,           :as => :messageable
  has_many      :ct_tasks, class_name: "Ct::Task", :as => :trackable,  :dependent => :destroy
  has_many      :vehicle_weight_records
  has_many      :operational_reasons,       :as => :operationable,  :dependent => :destroy
  has_many      :provision_details,         :dependent => :destroy
  has_many      :revenue_provision_details
  has_many      :cost_provision_details
  belongs_to    :quote, :foreign_key => 'request_id', :class_name => 'Request'
  belongs_to    :service_provider
  belongs_to    :vehicle
  belongs_to    :driver1,                   :class_name => 'Driver'
  belongs_to    :driver2,                   :class_name => 'Driver'
  belongs_to    :truck_category
  belongs_to    :consignor_address,         :class_name => 'Facility'
  belongs_to    :consignee_address,         :class_name => 'Facility'
  belongs_to    :current_location_facility, :class_name => 'Facility'
  belongs_to    :serving_facility_at_origin,      :class_name => 'Facility'
  belongs_to    :serving_facility_at_destination, :class_name => 'Facility'
  belongs_to    :service_provider,          :class_name => 'Company'
  belongs_to    :shipper,                   :class_name => 'Company'
  belongs_to    :consignor_company,         :class_name => 'Company'
  belongs_to    :consignee_company,         :class_name => 'Company'
  belongs_to    :mediator,                  :class_name => 'Company'
  belongs_to    :service
  belongs_to    :provided_service_option
  has_one       :provided_service, through: :provided_service_option
  belongs_to    :rating_rule
  belongs_to    :contract
  has_one       :internal_order, :through => :contract
  delegate      :is_cost_plus_model, :to => :contract, :allow_nil => true
  belongs_to    :lane
  belongs_to    :invoice
  belongs_to    :service_lane,              :class_name => 'Lane'
  belongs_to    :outsourced_from_lr, class_name: 'Lr'
#  belongs_to    :mediator_shipx_customer_record, class_name: 'ShipxCustomer', foreign_key: :mediator_id, primary_key: :company_id
#  has_one       :mediator_as_sc, through: :mediator_shipx_customer_record, source: :company
#  belongs_to    :shipper_shipx_customer_record, class_name: 'ShipxCustomer', foreign_key: :shipper_id, primary_key: :company_id
#  has_one       :shipper_as_sc, through: :shipper_shipx_customer_record, source: :company
#  belongs_to    :service_provider_shipx_customer_record, class_name: 'ShipxCustomer', foreign_key: :service_provider_id, primary_key: :company_id
#  has_one       :service_provider_as_sc, through: :service_provider_shipx_customer_record, source: :company
  ## Update code fo Double provision
  has_one :current_provision_detail, -> { order(created_at: :desc) }, class_name: 'ProvisionDetail'
  # has_one :current_provision_detail, -> {where(status: ['submitted', 'revised']).order(created_at: :desc) }, class_name: 'ProvisionDetail'
  has_one    :active_revenue_provision_detail, -> { where({ status: ProvisionDetail::CREATED })}, class_name: 'RevenueProvisionDetail'
  has_one    :active_cost_provision_detail, -> { where({ status: ProvisionDetail::CREATED })}, class_name: 'CostProvisionDetail'
  has_one    :procurement_request,  :as => :requestable, :dependent => :destroy, :class_name => 'Quote'
  has_one    :booked_procurement_response, through: :procurement_request, source: :booked_responses, class_name: 'QuoteServiceProviderResponse'
  has_many   :secondary_transport_orders,   through: :procurement_request, source: :transport_orders, class_name: 'TransportOrder' 
  has_one    :transport_order_extension,  :dependent => :destroy
  has_many   :cost_contributers, class_name: 'TransportOrderCostRevenue', foreign_key: :revenue_contributer_id,  :dependent => :destroy
  has_many   :revenue_contributers, class_name: 'TransportOrderCostRevenue', foreign_key: :cost_contributer_id,  :dependent => :destroy
  has_many   :reconcile_details, class_name: 'ReconcileDetail', foreign_key: :reconcilable_id,  :dependent => :destroy
  has_many   :analytics_jobs,            as: :entity, :dependent => :destroy
  has_many   :revision_request_headers,  as: :entityable,  dependent: :destroy
  #this can be
  has_many   :manifests_from_challan, class_name: 'Manifest', foreign_key: :from_challan_id
  # New relationships
  belongs_to :creator_shipper_facility,        :class_name => 'Facility'
  belongs_to :serving_facility_at_origin,      :class_name => 'Facility'
  belongs_to :serving_facility_at_destination, :class_name => 'Facility'
  belongs_to :last_known_transit_point,         :class_name => 'Facility'
  has_many   :manifest_stops
  # in case this TransportOrder was carried by an attached vehicle
  # it would be invoiced as part of this AttachedVehicleOrder
  belongs_to :attached_vehicle_order
  belongs_to :attached_vehicle
  has_one    :cod_payment,          :dependent  => :destroy
  semaphore_on  [:service_provider_id, :number], name: :number, if: Proc.new { |x| x.number_changed? && x.read_attribute(:number).present? }

  before_validation     :set_state_and_is_secondary, on: :create
  before_validation     :empty_extn_attrs_if_required, on: :update
  validates_presence_of :driver2_id, :if => Proc.new { |r| r.driver2_mobile_number.present? }, :message => '^Driver2/Escort details must be provided'
  validate              :uniqueness_of_number, :if => Proc.new { |r| r.changed? && r.read_attribute(:number).present? && (r.changes['number'].present? || (r.changes["state"].try(:first) == CREATED && r.changes["state"].try(:last) != CANCELED)) }
  validate              :validate_cancellation, :if => Proc.new { |to| to.state_changed? && to.canceled? }
  before_create :set_tracking_hash
  before_create :copy_charges_from_response_if_present, if: Proc.new {|t| t.response_id.present? }
  after_create  :compute_rate_offline, :unless => Proc.new {|l| (l.is_a?(Lr) && (l.is_draft? || l.is_prepaid_lr?))}
  before_save   :update_charges_on_parent_lrs, :if => Proc.new { |t| t.request_id.present? && t.parent_lr_charges_update_required? }
  after_save    :generate_invoice_offline, if: Proc.new { |x| x.state_previously_changed? }
  after_save    :cancel_cost_revenue, if: Proc.new { |x| x.state_previously_changed? && x.canceled? }
  after_save    :manage_provision_offline, if: Proc.new { |l| l.state_previously_changed? || l.contract_id_previously_changed? || l.total_charge_previously_changed? || l.number_previously_changed? || l.dispatch_date_previously_changed? || l.delivered_at_previously_changed? || l.shipper_id_previously_changed? || l.service_provider_id_previously_changed?}
  # after_save    :generate_provision_offline, if: Proc.new { |l| l.state_changed? || l.contract_id_changed? || l.rating_rule_id_changed? }
  # after_save    :revise_provision_offline, if: Proc.new { |l| l.total_charge_changed? || l.number_changed? || l.dispatch_date_changed? || l.delivered_at_changed? || l.shipper_id_changed? || l.service_provider_id_changed?}
  # after_create  :assign_service_lane_offline
  after_commit :assign_service_lane_offline, on: :create
  before_save   :update_closed_flag, if: Proc.new { |l| CLOSED_STATUSES.include?(l.state) }
  after_create  :trigger_analytics_job_for_analytics_invoice_detail
  before_update :trigger_analytics_job_for_analytics_invoice_detail
  after_destroy :create_delete_analytics_job_for_invoice_detail
  after_save    :send_later_analytics_jobs_for_related_models_for_to, if: Proc.new { |t| t.number_changed? || t.state_changed? }
  before_create :set_foc_while_creating, if: Proc.new {|l| l.payment_mode == FOC }
  after_save    :set_driver_subscription, if: Proc.new { |t| t.driver1_id_previously_changed? || t.driver2_id_previously_changed? }
  before_update :empty_extn_attrs_if_required
  before_update :update_invoice_on_shipper_change
  #after_save    :trigger_ulip_validation
  after_update  :trigger_gps_tracking_on_challan_create_or_update
  after_save    :refresh_detention_days_offline, if: Proc.new{|l| l.state_previously_changed? && [DELIVERED].include?(l.state)}
  EXTN_ATTR_REFRESH_TRIGGERS = [:service_provider_id, :shipper_id, :state, :provided_service_option_id, :service_id,
                                :consignor_address_id, :consignor_city, :consignor_state, :consignor_pin, :consignor_phone, :serving_facility_at_origin_id,
                                :consignee_address_id, :consignee_city, :consignee_state, :consignee_pin, :consignee_phone, :serving_facility_at_destination_id,
                                :vehicle_id, :is_full_load, :driver1_id, :outsourced_from_lr_id, :service_lane_id,
                                :contract_id, :rating_rule_id, :invoice_id
                               ]


#  validates_uniqueness_of :tracking_hash
  accepts_nested_attributes_for     :charge_line_items, :allow_destroy => true
  accepts_nested_attributes_for     :special_service_lines, :allow_destroy => true
                                    #:reject_if => proc { |attrs| attrs['total_charge'] <= 0 }
  accepts_nested_attributes_for     :transport_order_extension
  accepts_nested_attributes_for     :cod_payment, :allow_destroy => true, :reject_if => proc { |attrs| attrs['payment_mode'].blank? }

  extend_properties_with :rating_extended_properties, default: {detention_days: 0, keep_lgd_ugd_as_rated: false, rating_category: nil}, participants: Proc.new{|_to| _to.try(:participants) }
  extend_properties_with :provision_extended_properties, default: {can_custom_manage_provision: false}, participants: :participants
  extend_properties_with :invoice_details_analytics_refs, default: Hash[ (1..20).map{|i| ["invoice_detail_analytics_ref#{i}".to_sym, nil]} ], participants: :participants
  attr_accessor :volumetric_weight, :driver_mobile_number, :driver2_mobile_number, :weight_per_cft_from_contract,
                :all_documents_for_quote_created, :original_weight, :skip_late_delivery_reason, :delivery_attempt_status,
                :temperature, :delivered_through, :delivery_lat, :delivery_lng, :skip_dispatch_date_validation, :is_closed,
                :is_delivery_by_package_scan, :driver_country_code, :driver2_country_code, :original_volume, :pickedup_through,
                :delivery_ref1, :delivery_ref2, :delivery_ref1_type, :delivery_ref2_type, :attr_seal_intact, :attr_seal_mismatch, :attr_actual_seal_number
  
  CREATED              = 'created'
  DISPATCHED           = 'dispatched'
  DELIVERED            = 'delivered'
  CANCELED             = 'canceled'
  PICKUP_RECORDED      = 'pickup_recorded'
  UNCLAIMED_GOODS      = 'unclaimed_goods'
  LOST_GOODS           = 'lost_goods'
  RTO                  = 'rto'
  REQUEST_RTO          = 'request_rto'
  SPLIT                = 'split'
  CONSOLIDATED         = 'Consolidated'
  CLOSED_STATUSES      = [DELIVERED, CANCELED, UNCLAIMED_GOODS, LOST_GOODS, RTO, REQUEST_RTO, SPLIT, CONSOLIDATED]
  EXCLUDE_STATUS_LIST_FOR_BULK_RECOMPUTE   = [CANCELED, UNCLAIMED_GOODS, LOST_GOODS, RTO, REQUEST_RTO, SPLIT, CONSOLIDATED]
  STATUS_SEQUENCE_ARRAY = [CREATED, PICKUP_RECORDED, DISPATCHED, DELIVERED, UNCLAIMED_GOODS, LOST_GOODS, RTO, REQUEST_RTO, CANCELED, SPLIT] 
  ORIGIN_STOP          = "O"
  DESTINATION_STOP     = "D"
  INTRANSIT_STOP       = "I"
  WAYPOINT_STOP        = "W"
  STOP_TYPE_DESC_HASH  = { ORIGIN_STOP => "Origin", DESTINATION_STOP => "Destination", INTRANSIT_STOP => "Intransit", WAYPOINT_STOP => "Waypoint" }
  DEFAULT_DELIVERED_THROUGH = 'Browser'
  DEFAULT_PICKEDUP_THROUGH = 'Browser'
  FOC                  = "foc"
  PREPAID              = Request::PREPAID
  TO_PAY               = Request::TO_PAY
  TO_BILL              = Request::TO_BILL
  PAYMENT_MODE                = [PREPAID, TO_PAY, TO_BILL, FOC]
  PAYMENT_MODE_DISPLAY = {PREPAID => "Prepaid", TO_PAY => "To Pay", TO_BILL => "To Bill", FOC => "FOC"}
  scope :uncanceled, -> { where.not(state: CANCELED) }

  include StateMethods
  define_state_methods  STATUS_SEQUENCE_ARRAY

  [:service_provider_id, :shipper_id, :consignor_company_id, :consignee_company_id, :mediator_id].each do |s|
    define_method("#{s}_to_s") { send(s).to_s }
  end

  [:serving_facility_at_origin_id, :serving_facility_at_destination_id].each do |s|
    define_method("#{s}_to_s") { send(s).to_s }
  end

  [:source_inventory_facility, :target_inventory_facility].each do |s|
    define_method("#{s}_id_to_s") { send(s).try(:id).to_s }
  end

  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("weight_in_#{uom}") {
      TranstechHelper.convert_weight(weight_measure, weight, to_measure)
    }

    define_method("volumetric_weight_in_#{uom}") { |in_wt_per_cft = nil| 
      TranstechHelper.convert_weight(Request::KGS, volumetric_weight(in_wt_per_cft).to_f, to_measure)
    }

    define_method("chargable_weight_in_#{uom}") { |in_wt_per_cft = nil|
        [send("weight_in_#{uom}"), send("volumetric_weight_in_#{uom}", in_wt_per_cft).to_f].max
    }

  end

  def move_to_archive
    self.archive = true
    save!
    self.xapian_archive
  end

  def restore_from_archive
    self.archive = false
    save!
  end

  Request::ROAD_VOLUME_MEASURES.each do |to_measure|
    uom = to_measure.downcase 
    define_method("volume_in_#{uom}") {
      v_measure = TranstechHelper.dimension_uom_for(volume_measure).presence || 'feet' #backward compatibility: we will assume it is cft if nil
      to_m = TranstechHelper.dimension_uom_for(to_measure).presence
      TranstechHelper.convert_volume(v_measure, volume, to_m, shipx_customer&.use_acft)
    }
  end

  def provided_service
    @provided_service ||= provided_service_option.try(:provided_service)
  end

  def is_like_ftl?
    @is_like_ftl ||= (is_full_load || chargable_weight_in_kgs >= PART_LOAD_CONSIGNMENT_WEIGHT_IN_KGS)
  end

  def current_location(show_vehicle=false)
    return "" if canceled? || delivered?

    if current_location_facility_id.present?
      current_location_facility.try(:full_name)
    else
      _vehicle = last_active_manifest_lr.try(:manifest).try(:pickup_vehicle_number) if show_vehicle.present? && self.is_a?(Lr)
      _vehicle.present? ? "In-transit (#{_vehicle})" : "In-transit"
    end
  end

  def readable_state
    if state == 'pickup_recorded'
      'Pickup Recorded'
    elsif state.present?
      state.humanize
    end
  end

  alias_method :readable_status, :readable_state

  def actual_weight
    method_name = "weight_in_#{actual_weight_measure.downcase}".to_sym
    self.respond_to?(method_name) ? self.send(method_name).round(3) : 0.0
  end

  def actual_weight_measure
    weight_measure.presence || 'kgs'
  end

  def actual_chargeable_weight_in_measure
    method_name = "actual_chargeable_weight_in_#{actual_chargeable_weight_measure.downcase}".to_sym
    self.respond_to?(method_name) ? self.send(method_name) : 0.0
  end

  def actual_chargeable_weight_measure
    weight_measure.presence || 'tonnes'
  end

  def delivery_ba_name
    return nil
  end

  def number_of_packages
    return nil
  end

  def number_of_package_labels
    nil
  end

  def actual_chargeable_weight
      method_name = "actual_chargeable_weight_in_#{actual_chargeable_weight_measure.downcase}".to_sym
          self.respond_to?(method_name) ? self.send(method_name) : chargable_weight
  end

  def original_company_group_id
    outsourced_from_lr.try(&:shipper).try(:company_group_id).presence || shipper.try(:company_group_id)
  end

  def company_group_id
    shipper.try(:company_group_id)
  end

  def shipper_name_with_code
    shipper.try(:name_with_code)
  end
  
  def shipper_driver_app_print_template
    shipper.try(:driver_app_label_print_template)
  end

  def service_provider_name
    extn_attr "service_provider_name" do 
      v = service_provider.name if service_provider 
      [ v , v.present? ]
    end
  end

  def service_provider_code
    extn_attr "service_provider_code" do 
      v = service_provider.code if service_provider
      [ v , v.present? ]
    end
  end

  def fetch_actual_distance
    facility_id = consignor_address&.id
    if facility_id.present?
      facility_coordinate_id = Facility.find(facility_id)&.coordinate&.try(:id)
      if facility_coordinate_id.present?
        facility_pair = FacilityPair.where("origin_coordinate_id = ? or destination_coordinate_id = ?", facility_coordinate_id, facility_coordinate_id)
        actual_distance = facility_pair.where(name: "#{consignor_city} to #{consignee_city}")&.first&.map_distance&.to_f
      end
    end
    actual_distance.present? ? actual_distance : 0.0
  end

  def fetch_google_distance
    origin_lat_long = consignor_address&.coordinate&.latlng
    desti_lat_long = consignee_address&.coordinate&.latlng
    google_distance = service_provider.google_api_distance(origin_lat_long, desti_lat_long)[0]
  end

  def shipper_name
    extn_attr "shipper_name" do 
      v = shipper.name if shipper
      [ v , v.present? ]
    end
  end

  def origin_facility_category_name
    extn_attr "origin_facility_category_name" do
      v = consignor_address.present? ? consignor_address.facility_category_name: nil
      [ v , v.present? ]
    end
  end

  def destination_facility_category_name
    extn_attr "destination_facility_category_name" do
      v = consignee_address.present? ? consignee_address.facility_category_name : nil
      [ v , v.present? ]
    end
  end

  def destination_facility_category_id
    extn_attr "destination_facility_category_id" do 
      v = consignee_address.present? ? consignee_address.facility_category_id : nil
      [ v , v.present? ] 
    end
  end

  def origin_facility_category_id
    extn_attr "origin_facility_category_id" do 
      v = consignor_address.present? ? consignor_address.facility_category_id : nil
      [ v , v.present? ] 
    end
  end

  def create_and_propagate(through_api=false)
    TransportOrder.shipx_transaction do
      create_and_propagate!(through_api)
    end
  end

  def create_and_propagate!(through_api=false)
    begin
      TransportOrder.transaction do
        requestable.lock!("FOR UPDATE NOWAIT") if requestable.present? # avoiding multiple challans for procurement request
        raise ShipxException.new("LR/Trip/Request/VO# #{requestable.number} is canceled status", self) if (requestable.is_a?(Lr)  && (requestable.canceled? || requestable.lost? || requestable.unclaimed?)) ||  (requestable.is_a?(Manifest)  && requestable.closed?) || (requestable.is_a?(Request) && requestable.is_closed_or_canceled?) || (requestable.is_a?(VehicleOrder) && requestable.canceled?)
        if !through_api && requestable.respond_to?(:secondary_transport_orders) &&
                              requestable.secondary_transport_orders.detect { |to| !to.canceled? }.present?
          raise ShipxException.new("Already created lr/challan for #{requestable.number}", self)
        end
        primary_lr = get_outsourced_from_lr
        if primary_lr.present?
          self.outsourced_from_lr_id = primary_lr.id
          self.ready_for_pickup_at = primary_lr.pickup_expected_at
        elsif requestable.is_a?(Lr)
          self.invoice_number = "Lr# #{requestable.number}"
          self.consignment_invoice.new(invoice_number: self.invoice_number,invoice_value:self.consignment_value,invoice_date:Time.now,added_by: "manual") if self.is_a?(Lr)
        elsif requestable.is_a?(Manifest) && self.is_a?(Lr)
          self.invoice_number = "Trip# #{requestable.number}"
        end

        save!
        flag = requestable.try(:truck_category_id) != self.try(:truck_category_id)
        create_general_event({description: "Truck Category was changed from #{self.requestable.try(:truck_category).try(:name)} to #{self.try(:truck_category).try(:name)}."}) if flag

        request.mark_as_consignments_created! if change_request_to_consignments_created?

        challan_vehicle = self.vehicle
        if self.is_a?(Challan) && requestable.present? && challan_vehicle.present?
          if requestable.is_a?(Lr)
            flag ? requestable.update_attributes!({:vehicle_id => challan_vehicle.id, :truck_category_id => self.truck_category_id, :driver1_id => self.driver1_id, :driver2_id => self.driver2_id, :draft_lr => requestable.draft?}) :
            requestable.update_attributes!({:vehicle_id => challan_vehicle.id,:driver1_id => self.driver1_id, :driver2_id => self.driver2_id, :draft_lr => requestable.draft?})
          elsif requestable.is_a?(Manifest) && challan_vehicle.registration_number.present?
            flag ? requestable.update_attributes!(vehicle_number: challan_vehicle.registration_number, :truck_category_id => self.truck_category_id) : requestable.update_attributes!(vehicle_number: challan_vehicle.registration_number)
          elsif requestable.is_a?(VehicleOrder)
            requestable.update_attributes!(vehicle_id: challan_vehicle.id)
          end

        end
        self.update_manage_by_facility
        create_or_update_transport_order_extension!(is_market_vehicle: true) if service_provider.is_broker?

        set_or_update_farthest_lat_lng if self.is_a?(Challan) && requestable.present? && requestable.is_a?(Manifest)
        if requestable.is_a?(Lr) && requestable.delivered?
          delivery_attrs = requestable.extract_delivery_attrs({ skip_dispatch_date_validation: "true" }) 
          if SidekiqWorker.is_worker_active?(RecordPodAndUpdateWorker)
            Rails.logger.info("TransportOrder---create_and_propagate!---RecordPodAndUpdateWorker---")
            RecordPodAndUpdateWorker.perform_async(self.id, requestable.id, requestable.class.name, delivery_attrs)
          else
            Rails.logger.info("TransportOrder---create_and_propagate!---DelayedJob---")
            self.send_later(:record_pod_and_update, delivery_attrs)
          end
        end      
      end
    rescue ActiveRecord::StatementInvalid => e
      if e.message.include?("Deadlock found when trying to get lock") || e.message.include?("deadlock detected") # PostgreSQL
        Rails.logger.error "Deadlock detected while computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
        raise e
      else
        Rails.logger.error "ActiveRecord::StatementInvalid (not a deadlock) while computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
        raise e
      end
    rescue StandardError => e
      # Catch any other general
      Rails.logger.error "Error computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
      raise e
    end      
  end

  def set_or_update_farthest_lat_lng
    return nil if (requestable.is_a?(Manifest) && requestable.lane.is_round_trip?)

    transport_order_extension.consignor_lat_lng = requestable.farthest_lr_consignor_lat_lng
    transport_order_extension.consignee_lat_lng = requestable.farthest_lr_consignee_lat_lng   
    save!
  end

  def set_volume_updated_manually_flag(value)
    if new_record?
      build_or_fetch_transport_order_extension(volume_updated_manually: value)
    else
      create_or_update_transport_order_extension!(volume_updated_manually: value)
    end
  end

  def get_outsourced_from_lr
    return unless self.is_a?(Lr) && requestable.is_a?(Lr)
    requestable if requestable.outsourced?
  end

  def is_oda_shipment?
    contract.present? && get_charge_line_items.map(&:description).include?("oda_charge")
  end

  def last_document_for_request?
    request.blank? || request.last_document_for_request?
  end

  def transaction_date
    ready_for_pickup_at || created_at || Time.current # safeguard
  end
  alias delivered_or_pickup_ready_date transaction_date

  def is_partial_load
    !is_full_load
  end
  alias is_partial_load? is_partial_load

  def number_of_trucks_required
    1
  end

  def distance
    return @d if @d.present?
    d = read_attribute(:distance)
    @d = d.to_f > 0.0 ? d : arc.try(:length).to_f
  end

  def geoarc_distance
    arc.try(:length)
  end

  def facility_pair_distance
    nil
  end

  def google_api_distance
    nil
  end

# iQuote related methods -- begin
  def chargable_weight
    weight_measure.present? ? send("chargable_weight_in_#{weight_measure.downcase}".to_sym) : 0.0
  end

  def charge
    base_charge.present? ? base_charge : 0.00
  end

  def charges
    return @charges if @charges.present?
    @charges = get_charge_line_items.inject({}) { |hash, cl| hash[cl.description] = hash[cl.description].to_f + cl.total_charge.to_f; hash }
  end

  def charge_notes
    return @charge_notes if @charge_notes.present?
    @charge_notes = get_charge_line_items.inject({}) { |hash, cl| hash[cl.description] = [hash[cl.description].presence, cl.display_sanitized_notes.presence].compact.join(', '); hash } 
  end

  def get_charge_line_item_ids
    get_charge_line_items.map(&:id)
  end

   @_charge_line_items_hash = nil
  def charge_for(charge_type)
    unless @_charge_line_items_hash 
      @_charge_line_items_hash = {} 
      charge_line_items.each do |cl| 
        @_charge_line_items_hash[cl.description] = [cl, @_charge_line_items_hash[cl.description]].flatten.compact.uniq
      end
    end
    line_items = @_charge_line_items_hash[charge_type].to_a.reject(&:destroyed?) if charge_type.present?
    line_items.sum(&:total_charge) if line_items.present?
  end

  # Suppl service order will override
  def actual_freight_charge
    freight_charge
  end

  # % Revenue Freight and % Revenue Total charges computed based on Sellside charges.
  def revenue_freight_charge
    case self
    when AttachedVehicleOrder
      revenue_contributers.map(&:freight_charge).map(&:to_f).sum
    when SuppServiceOrderBill
      self.freight_charge.to_f
    else
      return nil unless requestable_for_billing.present?
      requestable_for_billing.freight_charge.to_f
    end
  end

  def revenue_total_charge
    case self
    when AttachedVehicleOrder
      revenue_contributers.map(&:total_charge_minus_tax).map(&:to_f).sum
    when SuppServiceOrderBill
      self.total_charge_minus_tax.to_f
    else
      return nil unless requestable_for_billing.present?
      requestable_for_billing.total_charge_minus_tax.to_f
    end
  end

  def freight_charge
    charge_for(RatingRule::FREIGHT_CHARGE).to_f
  end

  def total_penalties
    @total_penalties ||= RatingRule.penalties.map { |penalty_type| charge_for(penalty_type).to_f }.sum
  end

  @_sum_tax_lines
  def service_tax
    @_sum_tax_lines ||= charge_line_items.map { |cl| cl.total_charge if cl.is_tax_line? }.compact.sum.to_f 
  end

  def other_charge
    total_charge.to_f - freight_charge.to_f - service_tax.to_f
  end

  def total_charge_minus_tax
    total_charge.to_f - service_tax.to_f
  end

  def valid_contract
    contract || service_provider.valid_contract_with(shipper, self)
  end

  def additional_charge_types
    return @additional_charge_types if @additional_charge_types.present?
    super_set = []
    if self.is_a?(AttachedVehicleOrder)
      super_set = RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_AVO)
    elsif self.is_a?(SuppServiceOrderBill)
      super_set = RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_SO)
    else
      super_set = RatingRule.charge_types_for_tag(RatingRule::RATING_TAG_LR)
    end
    subscribed = shipx_customer.try(:subscribed_charge_types_for, provided_service_option.try(:provided_service))
    super_set = super_set & subscribed if subscribed.present?
    super_set = remove_special_service_charges(super_set)
    @additional_charge_types = super_set.uniq
  end

  def remove_special_service_charges(selected_charge_types)
    special_service_charge_types = SpecialService.all.map(&:charge_type).uniq + [RatingRule::TO_PAY_CHARGE]
    applicable_special_charge_types = self.display_special_service_lines.map(&:special_service).compact.map(&:charge_type).compact
    applicable_special_charge_types += [RatingRule::TO_PAY_CHARGE] if self.is_a?(Lr) && !is_full_load && self.to_pay?
    removable_charge_types = special_service_charge_types.uniq - applicable_special_charge_types.uniq
    selected_charge_types - removable_charge_types
  end

#TODO: Delete
  def transport_order_charge_types(for_full_load=nil)
    for_full_load = is_full_load if for_full_load.blank?
    if self.is_a?(Lr)
      if for_full_load
        [HANDLING_CHARGE, LOADING_CHARGE,COD_CHARGE,POD_CHARGE,DEMURRAGE_CHARGE,HALTING_CHARGE,LATE_DELIVERY_CHARGE, UNLOADING_CHARGE, DOCUMENTATION_CHARGE, FUEL_SURCHARGE]
      else
        [HANDLING_CHARGE, LOADING_CHARGE,COD_CHARGE,POD_CHARGE,DEMURRAGE_CHARGE,HALTING_CHARGE,LATE_DELIVERY_CHARGE, UNLOADING_CHARGE, STATISTICAL_CHARGE, DOCUMENTATION_CHARGE, FUEL_SURCHARGE, VALUE_COLLECT_CHARGE, OUT_OF_DELIVERY_AREA_CHARGE, HOLIDAY_DELIVERY_CHARGE, HOLIDAY_PICKUP_CHARGE]
      end
    else
      [HANDLING_CHARGE, LOADING_CHARGE, UNLOADING_CHARGE,POD_CHARGE,DEMURRAGE_CHARGE,HALTING_CHARGE,LATE_DELIVERY_CHARGE, FUEL_SURCHARGE, LASHING_CHARGE, MAMOOL_CHARGE]
    end
  end

  def addnl_charge_types(for_full_load=nil)
    for_full_load = is_full_load if for_full_load.blank?
    _addnl_charge_types = Response.response_addnl_charge_types(for_full_load.presence || is_full_load.presence || is_like_ftl?)
    _addnl_charge_types += transport_order_charge_types(for_full_load)
    _addnl_charge_types << FOHV_CHARGE << PICKUP_CHARGE << ROV_CHARGE
    _addnl_charge_types << TO_PAY_CHARGE if self.is_a?(Lr) && !for_full_load && self.to_pay?
    _addnl_charge_types = [ROAD_LR_CHARGE] + _addnl_charge_types unless for_full_load
    _addnl_charge_types << HANDLING_CHARGE << MAMOOL_CHARGE << MISCELLANEOUS_CHARGE
    _addnl_charge_types << DELIVERY_CHARGE << ODA_CHARGE << DACC_CHARGE
    _addnl_charge_types << ADDITIONAL_KMS_CHARGE << ADDITIONAL_HOURS_CHARGE
    _addnl_charge_types << MANAGEMENT_FEE << TOLL_CHARGE << GREEN_TAX_CHARGE << ADDITIONAL_STOP_CHARGE
    _addnl_charge_types << HSD_CHARGE << FOOD_CHARGE << R_AND_M_CHARGE << ENROUTE_CHARGE << PARKING_CHARGE << DRIVER_CHARGE
    _addnl_charge_types << UNION_CHARGE << HEAD_LOAD_CHARGE << LOADING_CHARGE_EQUIPMENT << INSURANCE_CHARGE
    _addnl_charge_types = valid_special_service_charges(_addnl_charge_types)
    _addnl_charge_types += PENALTIES
    _addnl_charge_types.map { |h| h[:description]}.uniq
  end

#  def addnl_contract_charge_types(for_full_load=nil)
#    for_full_load = is_full_load if for_full_load.blank?
#    addnl_charge_types_from_contract = [LOADING_CHARGE, UNLOADING_CHARGE, ROAD_LR_CHARGE]
#    addnl_charge_types_from_contract << BROKERAGE_CHARGE << FOHV_CHARGE << PICKUP_CHARGE << ROV_CHARGE
#    addnl_charge_types_from_contract << TO_PAY_CHARGE if self.is_a?(Lr) && !for_full_load && self.to_pay?
#    addnl_charge_types_from_contract << HANDLING_CHARGE << MAMOOL_CHARGE << MISCELLANEOUS_CHARGE
#    addnl_charge_types_from_contract << DELIVERY_CHARGE << ODA_CHARGE << DACC_CHARGE << INSURANCE_CHARGE
#    addnl_charge_types_from_contract = valid_special_service_charges(addnl_charge_types_from_contract)
#    addnl_charge_types_from_contract += PENALTIES
#    addnl_charge_types_from_contract.uniq
#  end

  def valid_special_service_charges(addnl_charge_types)
    removeable_charge_types = SpecialService.all.map(&:charge_type).uniq - self.display_special_service_lines.map{|ssl| ssl.special_service.try(:charge_type)}
    addnl_charge_types.delete_if{|cl| removeable_charge_types.include?(cl[:description])}
  end
#End delete

  def return_or_build_charge_line_items
    line_items = get_charge_line_items
    line_items.present? ? line_items : build_charge_line_items_by_rate
  end

  def build_charge_line_items_by_rate
    if charge_line_items.blank?
      self.compute_rate_and_save
      self.reload
    end
    get_charge_line_items
  end

  def compute_rate_offline
    return unless confirmed? && automatic_charge_computation_required?
    return if attached_vehicle_order.present?
    return if is_rate_copied_from_response && contract_id.present? && charge_line_items.present?
    return if @compute_rate_offline_submitted

    #test case 1 
    
    #sidekiq
    if SidekiqWorker.is_worker_active?(ComputeRateAndSaveWorker)
      Rails.logger.info("transport_order.rb---ComputeRateAndSaveWorker---")
      ComputeRateAndSaveWorker.perform_in(1.minute, self.class.name, self.id)
    else
      Rails.logger.info("transport_order.rb---compute_rate_and_save---")
      self.send_later_at(1.minutes.since, :compute_rate_and_save)
    end
    @compute_rate_offline_submitted = true
  end

  def compute_rate_online
    return unless confirmed? && automatic_charge_computation_required?
    return if attached_vehicle_order.present?
    return if is_rate_copied_from_response && contract_id.present? && charge_line_items.present?
    return if @compute_rate_offline_submitted

    compute_rate_and_save
    @compute_rate_offline_submitted = true
  end

  # Delayed job methods should be public
  # def compute_rate_and_save
  #   return unless recompute_charges? && attached_vehicle_order.blank?
  #   return if foc?
  #   return unless confirmed?
  #   return if contract_id.present? && is_rate_copied_from_response? && market_vehicle?
    
  #   TransportOrder.transaction do
  #     self.lock!
  #     blank_out_contract
  #     if market_vehicle? || self.is_a?(Challan) && self.request.present?  && self.request.spot_authorization_required?
  #       spot_vehicle_charge_calculation
  #     else
  #       self.base_charge, rules_and_contents_map = rate
  #       line_items = get_charge_line_items.select { |line_item| line_item.description ==  RatingRule::FREIGHT_CHARGE || line_item.rating_rule_id.present? || self.is_a?(SuppServiceOrderBill) }
  #       if line_items.blank?
  #         line_item_array = build_charge_line_items(build_from_rating_rule=false, self.base_charge, rules_and_contents_map)
  #         set_total_charge(line_item_array)
  #         save!
  #         create_revision_if_required!(line_item_array)
  #       elsif (self.base_charge.present? && contract.present? && rules_and_contents_map.present? && !is_rate_copied_from_response?) || (self.is_a?(SuppServiceOrderBill) && contract.present?)
  #         new_charge_lines = replace_contract_charge_lines(rules_and_contents_map)
  #         set_total_charge(new_charge_lines)
  #         save!
  #         create_revision_if_required!(new_charge_lines)
  #       end
  #     end
  #     record_cost_plus_charges_offline if (self.is_a?(Lr) || self.is_a?(TripOrder)) && delivered?
  #     generate_invoice_offline if contract_id.present?
  #     update_pickup_and_delivery_distance!
  #   end
  # end

  # new code pfizer
  def compute_rate_and_save
    Rails.logger.info "========== compute_rate_and_save STARTED =========="
    return unless recompute_charges? && attached_vehicle_order.blank?
    return if foc?
    return unless confirmed?
    return if contract_id.present? && is_rate_copied_from_response? && market_vehicle?

    begin
      TransportOrder.transaction do
        Rails.logger.info "Transaction started for compute_rate_and_save #{self.inspect}"
        # self.lock!
        #for qa
        self.lock!("FOR UPDATE NOWAIT")
        blank_out_contract
        if market_vehicle? || self.is_a?(Challan) && self.request.present?  && self.request.spot_authorization_required?
          spot_vehicle_charge_calculation
        else
          if self.respond_to?(:manifests) && self&.manifests&.first&.trip_order&.lane&.company_group_id.present?
             Rails.logger.info "Detected company group - applying group-wise rate distribution"
            self.base_charge, rules_and_contents_map = rate_distibution_for_group
            Rails.logger.info "Group-wise base_charge: #{base_charge}, rules_map: #{rules_and_contents_map.inspect}"
            charge = charge.present? ? charge : 0.0
            line_item_array = add_group_wise_new_charge_line_items(build_from_rating_rule=false, self.base_charge, rules_and_contents_map)
            Rails.logger.info "Group-wise line_item_array: #{line_item_array}"
            #set_total_charge(line_item_array)
            save!
            Rails.logger.info "Total charge set using group-wise line items: #{line_item_array.inspect} #{self.inspect}"
            create_revision_if_required!(line_item_array)
          else
            Rails.logger.info "Default charge computation path"
            self.base_charge, rules_and_contents_map = rate
            Rails.logger.info "Default base_charge: #{base_charge}, rules map: #{rules_and_contents_map.inspect}"
            line_items = get_charge_line_items.select { |line_item| line_item.description ==  RatingRule::FREIGHT_CHARGE || line_item.rating_rule_id.present? || self.is_a?(SuppServiceOrderBill) }
            if line_items.blank?
              line_item_array = build_charge_line_items(build_from_rating_rule=false, self.base_charge, rules_and_contents_map)
              set_total_charge(line_item_array)
              # save!
              Rails.logger.info "planner import issue >>>> #{self.inspect}"
              self.save!
              Rails.logger.info "Saved with new charge lines: #{line_item_array.inspect}"
              create_revision_if_required!(line_item_array)
            elsif (self.base_charge.present? && contract.present? && rules_and_contents_map.present? && !is_rate_copied_from_response?) || (self.is_a?(SuppServiceOrderBill) && contract.present?)
              new_charge_lines = replace_contract_charge_lines(rules_and_contents_map)
              set_total_charge(new_charge_lines)
              Rails.logger.info "Saved with replaced contract charge lines: #{new_charge_lines.inspect}"
              save!
              create_revision_if_required!(new_charge_lines)
            end
          end
        end
        record_cost_plus_charges_offline if (self.is_a?(Lr) || self.is_a?(TripOrder)) && delivered?
        generate_invoice_offline if contract_id.present?
        update_pickup_and_delivery_distance!
      end
    rescue ActiveRecord::StatementInvalid => e
      if e.message.include?("Deadlock found when trying to get lock") || e.message.include?("deadlock detected") # PostgreSQL
        Rails.logger.error "Deadlock detected while computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
        raise e
      else
        Rails.logger.error "ActiveRecord::StatementInvalid (not a deadlock) while computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
        raise e
      end
    rescue StandardError => e
      # Catch any other general
      Rails.logger.error "Error computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
      raise e
    end
  end

  def compute_rate_for_inquiry
    return if foc?

    TransportOrder.transaction do
      self.base_charge, rules_and_contents_map = rate
      line_item_array = build_charge_line_items(build_from_rating_rule=false, self.base_charge, rules_and_contents_map)
      set_total_charge(line_item_array)
      line_item_array
     end
  end

  def compute_pickup_distance
    charge = charge_line_items.detect { |cl| RatingRule.pickup_charge_types.include?(cl.description) && cl.unit_measure == KMS }
    charge.present? ? charge.units : self.pickup_distance_arc&.distance&.round
  end

  def compute_delivery_distance
    charge = charge_line_items.detect { |cl| RatingRule.drop_charge_types.include?(cl.description) && cl.unit_measure == KMS }
    charge.present? ? charge.units : self.delivery_distance_arc&.distance&.round
  end

  def pickup_distance_arc
    self.is_a?(Lr) ? pickup_arc : arc
  end

  def delivery_distance_arc
    self.is_a?(Lr) ? delivery_arc : arc
  end

  def update_pickup_and_delivery_distance!
    create_or_update_transport_order_extension!(pickup_distance: compute_pickup_distance, delivery_distance: compute_delivery_distance)
  end

  def pickup_distance
    @pickup_distance ||= transport_order_extension&.pickup_distance.to_f.round(2)
  end

  def delivery_distance
    @delivery_distance ||= transport_order_extension&.delivery_distance.to_f.round(2)
  end
  
  def create_revision_if_required!(charge_lines)
    params = { type_id: 2, revision_details: [] }
    charge_lines.each do |cl|
      next unless cl.review_required_by_rule?
      next if cl.description == RatingRule::DETENTION_CHARGE && cl.rating_rule == self.rating_rule
      params[:revision_details] << { field_id: cl.id, field_name: cl.description, current_unit: cl.units, requested_unit: cl.units, current_unit_measure: cl.unit_measure, current_value: cl.rating_rule.charge_per_unit, requested_value: cl.rating_rule.charge_per_unit }
    end

    if params[:revision_details].present?
      create_revision_event = true
      self.revision_request_headers.where("revision_type_id = ? OR revision_type = ? ", 2, Event::CHARGE_REVISION).where(active: true).map do |rh|
        rh.ct_tasks.select { |task| task.close! }
        rh.update_attributes!(active: false)
        #only if there are existing active automatic charge revisions(i.e review reqd in contract) 
        #then there's no need to create another revision event, it was already created the first time
        #fix was done cos rev events were generated everytime a rev task was closed and a new one opened
        #which was unnecessary
        create_revision_event = false
      end
      RevisionRequestHeader.create_revision_detail(params, self, create_revision_event)
    end
  end

  def pending_active_revision_request_detail_field_ids
    return [] unless self.respond_to?(:revision_request_headers)
    @pending_active_revision_request_detail_field_ids ||= revision_request_headers.where(revision_type_id: 2).where(active: true).map{|h| h.revision_request_details.map(&:field_id)}.flatten
  end

  def has_pending_active_revision_request?(charge_line_item)
    pending_active_revision_request_detail_field_ids.include?(charge_line_item.id.to_s)
  end

  def spot_vehicle_charge_calculation
    self.contract_id = find_valid_contracts_for_rate.first.try(:id)
    line_items = get_charge_line_items

    if line_items.present?
      line_items.each do  |line_item|
        if line_item.unit_charge.present? || line_item.rating_rule_id.present?
          line_item.rating_rule_id = nil
          if line_item.fixed_charge.to_f > 0
            line_item.unit_measure = RatingRule::ABSOLUTE
            line_item.units = 1
            line_item.unit_charge = line_item.total_charge
            line_item.fixed_charge = 0
          end
          line_item.save!
        end
      end
    else
      line_items = build_charge_line_items(build_from_rating_rule=false, base_charge=nil, rules_and_contents_map=nil)
    end
    
    if self.is_a?(Challan) && self.request.present?  && self.request.spot_authorization_required?
      freight_charge = line_items.select{|l| l.description == "freight_charge"}.first
      freight_charge.unit_charge = self.request.market_vehicle_auths.detect{|mva| mva.status == "Approved" || mva.status == "Closed"}&.freight_charge
      freight_charge.total_charge = freight_charge.unit_charge
      freight_charge.save!
    end
    set_total_charge(line_items)
    # self.contract_id = find_valid_contracts_for_rate.first.try(:id)
    save!
  end

  def update_charges_credit_or_debit_note(charges_attrs)
    return unless self.is_a?(SuppServiceOrderBill)

    line_items = get_charge_line_items
    if line_items.present?
      line_items.each do  |line_item|
        if line_item.unit_charge.present? && line_item.unit_charge != charges_attrs["#{line_item.description}"]
          line_item.rating_rule_id = nil
          if ChargeHelperMethods.is_penalty?(line_item.try(:description))
             line_item.unit_charge = -1 * charges_attrs["#{line_item.description}"].to_f 
          else
             line_item.unit_charge = charges_attrs["#{line_item.description}"].to_f            
          end
          line_item.total_charge = line_item.unit_charge
          line_item.save!
        end
      end
    else
      line_items = build_charge_line_items(build_from_rating_rule=false, base_charge=nil, rules_and_contents_map=nil)
      line_items.each do  |line_item|
        line_item.rating_rule_id = nil
        line_item.unit_measure = RatingRule::ABSOLUTE
        line_item.units = 1
        if ChargeHelperMethods.is_penalty?(line_item.try(:description))
           line_item.unit_charge = -1 * charges_attrs["#{line_item.description}"].to_f 
        else
           line_item.unit_charge = charges_attrs["#{line_item.description}"].to_f            
        end
        line_item.total_charge = line_item.unit_charge
        line_item.save!
      end
    end
    
    set_total_charge(line_items)
    save!
  end

  def blank_out_contract(should_save=false)
    self.rating_rule  = nil
    self.contract_id  = nil
    self.total_charge = nil
    self.base_charge  = nil
    save! if should_save
  end

  def build_charge_line_items(build_from_rating_rule=false, charge=nil, rules_and_contents_map=nil)
    array = copy_charges_from_response_if_present
    if array.blank?
      charge, rules_and_contents_map = self.rate if build_from_rating_rule == true
      self.base_charge = charge
      array = add_new_charge_line_items(charge, rules_and_contents_map, is_full_load)
    end
    array
  end

  # def add_group_wise_new_charge_line_items(build_from_rating_rule=false, charge=nil, rules_and_contents_map=nil)
  #   array = []
  #   self.charge_line_items.destroy_all if self.charge_line_items.present?
  #   # Add new charge line items
  #   array = add_new_charge_line_items(charge, rules_and_contents_map, is_full_load)
  #   array
  # end

  def add_group_wise_new_charge_line_items(build_from_rating_rule = false, charge = nil, rules_and_contents_map = nil)
    Rails.logger.info "start the add group wise charge line items started for charge: #{charge.inspect}"
    trip_order = self.manifests&.first&.trip_order
    charges = trip_order.charges
    return [] unless trip_order.present?

    # Destroy old items
    self.charge_line_items.destroy_all if self.charge_line_items.present?

    lr_count = self.manifests&.first&.lrs&.count.to_i
    lr_count = 1 if lr_count.zero?

    new_items = []

    trip_order.charge_line_items.each do |item|
      new_charge = item.total_charge.to_f
      Rails.logger.info "Logger 1 each -> add_group_wise_new_charge_line_items #{item.inspect}----#{charges.inspect}"
      # Apply new freight charge
      if item&.description&.to_s.downcase == "freight_charge" && charges&.dig("freight_charge")
        new_charge = charge
        unit_charge = charge
      # Apply detention charge (split across LRs)
      else
        # All other charges split across LRs #equally logic
        # total = charges["#{item&.description}"].to_f
        # new_charge = (total / lr_count)

        #weight logic detention
        lr_contents = self.lr_contents
        lr_weight = self.weight
        trip_weight = (trip_order.weight_measure.eql? "Tonnes") ? trip_order.weight * 1000 : trip_order.weight
        total = charges["#{item&.description}"].to_f
        new_charge = (lr_weight.to_f / trip_weight.to_f) * total
      end

      if item&.description&.to_s.downcase == "freight_charge" && charges&.dig("freight_charge")
        unit_charge = charge
      end
      desc = item&.description.to_s.downcase
      # Special condition: "LR charge" => units = 1

      # if ["lr_charge", "documentation_charge", "detention_charge", "loading_charge", "unloading_charge", "cgst_tax", "sgst_tax", "igst_tax", "other_penalty"].include?(desc)

      ftl_charges = ["lr_charge", "miscellaneous_charge", "brokerage_charge", "additional_stop_charge", "loading_charge", "unloading_charge", "handling_charge", "pod_charge", "demurrage_charge", "night_halt_charge", "late_delivery_charge", "documentation_charge", "fuel_surcharge", "fohv_charge", "pickup_charge", "rov_charge", "mamool_charge", "delivery_charge", "oda_charge", "additional_kms_charge", "additional_hours_charge", "management_fee", "toll_charge", "green_tax_charge", "hsd_charge", "food_charge", "r_and_m_charge", "enroute_charge", "parking_charge", "driver_charge", "union_charge", "head_load_charge", "loading_charge_equipment", "insurance_charge", "discount", "delayed_pickup_penalty", "delayed_placement_penalty", "other_penalty", "pod_delivery_delay_penalty", "damage_penalty", "shortage_penalty", "to_pay_charge", "dacc_charge", "cod_charge"].uniq

      ptl_charges = ["lr_charge", "door_collection_charge", "door_delivery_charge", "miscellaneous_charge", "brokerage_charge", "handling_charge", "loading_charge", "pod_charge", "demurrage_charge", "night_halt_charge", "late_delivery_charge", "unloading_charge", "statistical_charge", "documentation_charge", "fuel_surcharge", "value_collect_charge", "out_of_delivery_area_charge", "holiday_delivery_charge", "holiday_pickup_charge", "fohv_charge", "pickup_charge", "rov_charge", "mamool_charge", "delivery_charge", "oda_charge", "additional_kms_charge", "additional_hours_charge", "management_fee", "toll_charge", "green_tax_charge", "additional_stop_charge", "hsd_charge", "food_charge", "r_and_m_charge", "enroute_charge", "parking_charge", "driver_charge", "union_charge", "head_load_charge", "loading_charge_equipment", "insurance_charge", "discount", "delayed_pickup_penalty", "delayed_placement_penalty", "other_penalty", "pod_delivery_delay_penalty", "damage_penalty", "shortage_penalty", "to_pay_charge", "dacc_charge", "cod_charge"].uniq

      merged_charges = (ptl_charges + ftl_charges).uniq

      if merged_charges.include?(desc)
        units = 1
        estimated_units = 1
      else
        units = self&.weight.to_f
        estimated_units = units
      end
      # unit_charge = units > 0 ? (new_charge / units) : 0.0
      unit_charge = units.to_f > 0 ? (new_charge.to_f / units.to_f) : 0.0
      if item&.description&.to_s.downcase == "cgst_tax"
        new_charge = item&.total_charge
        unit_charge = item&.unit_charge
      end
      if item&.description&.to_s.downcase == "sgst_tax"
        new_charge = item&.total_charge
        unit_charge = item&.unit_charge
      end
      if item&.description&.to_s.downcase == "igst_tax"
        new_charge = item&.total_charge
        unit_charge = item&.unit_charge
      end

      Rails.logger.info "Logger 2 -> add_group_wise_new_charge_line_items #{new_charge.inspect}---#{units.inspect}---#{unit_charge.inspect}"
      if ["discount", "delayed_pickup_penalty", "delayed_placement_penalty", "other_penalty", "pod_delivery_delay_penalty", "damage_penalty", "shortage_penalty"].include?(desc)
        unit_charge = unit_charge.to_f.abs
        total_charge = total_charge.to_f # This should already be negative
      end
      # Build the new item attached to LR
      new_item = self.charge_line_items.build(
        description: item.description,
        unit_measure: RatingRule::PROPORTIONATE,
        fixed: false,
        unit_charge: unit_charge,
        units: units,
        estimated_units: estimated_units,
        total_charge: new_charge,
        read_only: false,
        currency: item.currency || "INR",
        sequence_number: item.sequence_number,
        is_minimum_charge: item.is_minimum_charge,
        rating_rule_id: item.rating_rule_id,
        notes: item.notes,
        is_tax_line: item.is_tax_line,
        fixed_charge: item.fixed_charge
        )
      new_items << new_item
    end

    self.save! # Save all at once
    self.reload

    igst_data = self&.charge_line_items.where(description: "igst_tax")
    if igst_data.present?
      new_charge_igst_tax = self.igst_tax_for(self.charge_line_items)
      igst_data.update(total_charge: new_charge_igst_tax, unit_charge: new_charge_igst_tax)
    end
    cgst_data = self&.charge_line_items.where(description: "cgst_tax")
    if cgst_data.present?
      new_charge_cgst_tax = self.cgst_tax_for(self.charge_line_items)
      cgst_data.update(total_charge: new_charge_cgst_tax, unit_charge: new_charge_cgst_tax)
    end
    sgst_data = self&.charge_line_items.where(description: "sgst_tax")
    if sgst_data.present?
      new_charge_sgst_tax = self.sgst_tax_for(self.charge_line_items)
      sgst_data.update(total_charge: new_charge_sgst_tax, unit_charge: new_charge_sgst_tax)
    end
    Rails.logger.info "New charge line items saved for LR ID: #{self.id} | Items: #{new_items.map(&:description)}"
    self.reload
    self.charge_line_items.reload
    self.total_charge = self.charge_line_items.inject(0) { |sum, c| sum = sum + c.total_charge.to_f }.to_f
    self.save!
    self.reload
    Rails.logger.info "total_charge >> logger end >> #{self.total_charge.inspect} ----#{self.inspect}"
    new_items
  end

  def set_total_charge(line_items_array=nil)
    line_items = line_items_array.present? ? line_items_array : get_charge_line_items
    self.total_charge = total_charges_for(line_items)
  end

  def total_charges_for(line_items)
    line_items.inject(0) { |sum, c| sum = sum + c.total_charge.to_f }.to_f
  end

  def market_vehicle?
    transport_order_extension.try(:is_market_vehicle).present?
  end

  def supplementary_service_order_bill?
    type == "SuppServiceOrderBill"
  end

  def first_step_rated?
    return false unless contract_id.present?
    !market_vehicle? || total_charge.to_f > 0
  end

  def copy_charges_from_response_if_present
    if chargable_response.present? && chargable_response.total.to_f > 0.00
      return if self.truck_category_id.present? && chargable_response.request.try(:truck_category_id) != self.truck_category_id || (market_vehicle? && chargable_response.contract_id.present?)
      return if chargable_response.contract_id.present? && chargable_response.charge_line_items.detect { |cl| cl.description != RatingRule::DETENTION_CHARGE && cl.rating_rule_id.blank? }.blank?
      array = []
      i = 1
      chargable_response.get_charge_line_items.each do |c|
         rule = c.rating_rule
         if chargable_response.contract_id.present? && rule.present? && rule.charge_type.present?
           rule_charge, _contents = rule.rate(self)
           array << build_charge_line_item_from_rule(rule, rule_charge, rule.charge_type, self, nil, _contents)
         else
           units = case c.unit_measure
                   when RatingRule::ABSOLUTE then 1
                   when DAYS then c.units
                   else RatingRule.new(charge_type: c.description, unit: c.unit_measure).rateable_units(self)
                   end

           total = (c.unit_charge.to_f * units.to_f) + c.fixed_charge.to_f
           array << self.charge_line_items.build(:description => c.description,
                                               :applicable_tax_rate => c.applicable_tax_rate,
                                               :units => units,
                                               :total_charge => total,
                                               :unit_charge => c.unit_charge,
                                               :unit_measure => c.unit_measure,
                                               :estimated_units => units,
                                               :sequence_number => (c.sequence_number || i),
                                               :is_minimum_charge => false,
                                               :fixed_charge => c.fixed_charge,
                                               :rating_rule_id => nil)
         end
         i = i + 1
      end
      if array.present?
        self.is_rate_copied_from_response = true
        #self.rating_rule_id = chargable_response.rating_rule_id
        self.contract_id    = chargable_response.contract_id
        self.contract_id = find_valid_contracts_for_rate.first.try(:id) if contract_id.blank?
        self.base_charge = chargable_response.base_charge
        self.advance_hire_percentage = chargable_response.advance_hire_percentage
        self.build_or_fetch_transport_order_extension({is_market_vehicle: true})


        charge_types = additional_charge_types - array.map(&:description)

        array.push(*build_addnl_charge_line_items_from_contract(charge_types))
        array.push(*shipment_minimum_charge_offset(array))
        array.push(*build_non_contract_charge_line_items(charge_types)) if contract_id.blank?
        array.push(*build_tax_charge_line_item(array)) if self.respond_to?(:tax_line_item_required?) && self.tax_line_item_required?
        array = generate_sequence_number(array)

        set_total_charge(array)
      end
      array
    end
  end

  def build_advance_paid_line_item
     self.payments.build(:amount => 0.0)
  end

  def payment_recorded?
     (self.try(:total_charge).to_f > 0.0 && self.try(:total_balance_payable) <= 0.0) || (self.try(:total_charge).to_f > 0.0 && self.try(:total_advance_paid) > 0.0 && self.try(:total_advance_paid) < self.try(:total_charge).to_f)
  end

  def total_invoice_amount
    @total_invoice_amount ||= (total_charges - service_tax).to_f.round(2)
  end
  
  def total_advance_paid
    total_payment_recorded
  end

#  def actual_total_advance_paid
#    total_payment_completed
#  end


  def own_tds_paid
    recorded_payments.map(&:tds_amount).compact.sum.round(2)
  end
  def total_tds_paid
    invoice&.single_bill? ? invoice.total_tds_paid : own_tds_paid
  end

  def total_tds_paid_percentage
    return 0.00 if total_charge.to_f == 0.0 || total_tds_paid.to_f == 0.0
    @total_tds_paid_percentage ||= ((total_tds_paid.to_f/total_invoice_amount.to_f) * 100.0).round(2)
  end

  def total_balance_payable
    total_charge.to_f - total_payment_recorded.to_f
  end

  def balance_payment_to_be_completed
    total_charge.to_f - total_payment_completed.to_f
  end

  def total_payment_in_process
    total_payment_recorded.to_f - total_payment_completed.to_f
  end

  def total_advance_paid_without_tds
    @total_advance_paid_without_tds ||= (total_advance_paid.to_f - total_tds_paid.to_f).round(2)
  end

  def recorded_payments
    payments.select { |p| p.id && p.active? }
  end

  def completed_payments
    recorded_payments.select(&:paid?)
  end

  def recorded_payments_for(payment_mode)
    recorded_payments.select { |p| p.system_payment_mode == payment_mode }
  end

  def completed_payments_for(payment_mode)
    completed_payments.select { |p| p.system_payment_mode == payment_mode }
  end

  def own_payment_recorded
    @own_payment_recorded ||= recorded_payments.map(&:amount).map(&:to_f).sum.round(2)
  end

  def own_payment_completed
    @own_payment_completed ||= completed_payments.map(&:amount).map(&:to_f).sum.round(2)
  end

  def total_payment_recorded
    invoice&.single_bill? ? invoice.total_payment_recorded : own_payment_recorded
  end

  def total_payment_completed
    invoice&.single_bill? ? invoice.total_payment_completed : own_payment_completed
  end

  def payment_method
    payments.map(&:payment_mode).compact.uniq.sort.join(", ")
  end

  def update_payments(params)
    TransportOrder.transaction do 
      payments_attributes = params.try(:[], :payments).present? ? params.delete('payments') : {}
      if payments_attributes['amount'].present?
        payments_attributes['sequence_number'] = payments.size + 100
        _build = payments.build(payments_attributes)
        _build.tds_amount = payments_attributes[:tds_amount] unless payments_attributes[:tds_percentage].present?
        _build.errors.full_messages.each{|e| errors.add(:base, e.to_s)}  unless _build.valid?
        return unless _build.valid?
        self.draft_lr = draft? if self.is_a?(Lr)
        save!
        pg_payment_attributes = payments_attributes.delete(:pg_payment) if _build.payment_mode == "PaymentGateway"
        pg_payment_attributes[:payee_name] = _build.payee&.name&.gsub(/[^a-zA-Z0-9 \.\-\_ ]/, '')[0...55] if pg_payment_attributes.present?

        if _build.payment_mode == "PaymentGateway"
          _build.initiate_pg_payment(PaymentTid.find(pg_payment_attributes[:payment_tid_id]), pg_payment_attributes)
          _build.errors.full_messages.each{|e| errors.add(:base, e.to_s)} if _build.errors.present?
          _build.active = false if _build.errors.present?
          _build.save
          return false if errors.present?
        end
        if _build&.ledger.present? # Sending payment id instead of true
          if _build&.ledger.debit!("Paid for #{_build&.payment_entity&.class&.name}: #{_build&.payment_entity&.number.presence || _build&.payment_entity&.id}", _build.amount.to_f- _build.tds_amount.to_f, _build)
            _build.id
          else
            raise ActiveRecord::Rollback 
          end
        else
          _build.id
        end
      end
    end
  end

  def payment_enabled?
    shipper.try(:is_payment_enabled?) || to_pay? || is_prepaid_lr?
  end

# iQuote related methods -- end

  def consignor_city_and_state
    [consignor_city, consignor_state].select { |c| c.present? }.join(', ')
  end

  def consignee_city_and_state
    [consignee_city, consignee_state].select { |c| c.present? }.join(', ')
  end

  def event_location_facility_list(user, event_type=nil)
    if event_type == Event::DISPATCHED && !user.employed_by.shipx_customer? && service_provider_id == user.employed_by_id
         dispatch_location = consignor_address
       if dispatch_location.blank? && requestable_for_billing.is_a?(Manifest)
         dispatch_location = requestable_for_billing.origin_facility
       elsif dispatch_location.blank? && requestable_for_billing.is_a(Lr)
         dispatch_location = requestable_for_billing.current_location_facility.presence || requestable_for_billing.consignor_address
       end
       f_list = [dispatch_location].map { |f| [f.name, f.id] }
     else
       f_array = all_facilities
       f_array = f_array + lane.unique_points(full_objects=true) if lane.present?
       f_list = f_array.reject(&:blank?).map { |f| [f.show_name(user.try(:employed_by_id)), f.id]}
       f_list = (user.try(:facility_list).to_a + f_list).uniq

      _curr_location = outsourced_from_lr.current_location_facility if current_location_facility_id.blank? && outsourced_from_lr_id.present?
      if current_location_facility_id.present?
        _curr_loc_array = [current_location_facility.show_name(user.try(:employed_by_id)), current_location_facility_id]
      elsif _curr_location.present?
        _curr_loc_array = [_curr_location.show_name(user.try(:employed_by_id)), _curr_location.id]
      else
        _curr_loc_array = []
      end
    f_list = ([_curr_loc_array] + f_list).uniq if event_type == Event::DISPATCHED
   end
   f_list
  end

  def transport_order_id
    id
  end

  def all_facilities
    if @all_facilities.blank? 
      f_ids = [consignor_address_id, consignee_address_id, serving_facility_at_origin_id,
              serving_facility_at_destination_id,
              current_location_facility_id].reject(&:nil?).uniq
      @all_facilities = Facility.where(:id => f_ids).all
    end
    @all_facilities
  end

  def self.get_all_for_vehicle(vehicle_number, weight_time, current_user)
    sanitized_vehicle_number = Vehicle.sanitize(vehicle_number)
    v = Vehicle.find_by_registration_number(sanitized_vehicle_number) if sanitized_vehicle_number.present?
    if v
      start_date         = (weight_time - 3).to_date
      end_date           = (Time.current.to_date + 1).to_date
      current_company    = current_user.employed_by
      current_company_id = current_company.id
      conditions         = ""
      parameters         = []
      if current_company.is_a?(Shipper)
        conditions = "archive = ? AND vehicle_id = ? AND (consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ?) AND 
                      (updated_at BETWEEN ? AND ?)"
        parameters = [false, v.id, current_company_id, current_company_id, current_company_id, start_date, end_date]
      else
        conditions = "archive = ? AND vehicle_id = ? AND (consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ? OR service_provider_id = ?) AND 
                      (updated_at BETWEEN ? AND ?)"
        parameters = [false, v.id, current_company_id, current_company_id, current_company_id, current_company_id, start_date, end_date]
      end
      # this is a hack, ideally should do using authorization.
      if current_company.is_a?(ServiceProvider) || current_user.role_symbols.include?(:shipper_user_manage_procurements)
        transport_orders = TransportOrder.where(conditions, *parameters).all
      else
        transport_orders = Lr.where(conditions, *parameters).all
      end
    else
      [OpenStruct.new(:transporter_order_id => nil, :transport_order_number => 'None Selected')]
    end
  end

  def self.possible_weight_recording_facilities(transport_order_id, current_user)
    current_company_id = current_user.employed_by.id
    transport_order    = TransportOrder.where(:id => transport_order_id).
                                        where('consignor_company_id = ? OR consignee_company_id = ? OR shipper_id = ? OR service_provider_id = ?',
                                          current_company_id, current_company_id, 
                                          current_company_id, current_company_id).first if transport_order_id.present?
    if transport_order
      f_array = transport_order.all_facilities
      f_array = f_array + Transtech.all_weighing_facilities
      f_array.reject(&:blank?).uniq.map { |f| OpenStruct.new(:facility_id => f.id, :name => f.full_name) }
    else
      [OpenStruct.new(:facility_id => nil, :name => 'None Selected')]
    end
  end

  def transport_order_number
    self.is_a?(Lr) ? "Lr#: #{number}" : "VHC#: #{number}"
  end

  def pickup_vehicle_number
    extn_attr "pickup_vehicle_number" do 
      v = vehicle.registration_number if vehicle
      [ v, v.present? && dispatched? ]
    end
  end

  def volumetric_weight(in_weight_per_cft=nil)
    return TranstechHelper.convert_weight(volumetric_weight_input_measure.presence || Request::KGS, volumetric_weight_input, Request::KGS) if volumetric_weight_input.present?

    return nil unless volume_in_cft.present?

    wt_per_cft = case
                 when weight_per_cft.present? then weight_per_cft.to_f
                 when in_weight_per_cft.present? then in_weight_per_cft.to_f
                 when weight_per_cft_from_contract.present? then weight_per_cft_from_contract.to_f
                 end
    (volume_in_cft.to_f * wt_per_cft.to_f).round(3) if wt_per_cft.present?
  end

  def all_message_details_for(current_company)
    if current_company.present?
      message_details.select { |m| m.visible_to?(current_company.id) } + outsourced_lr_messages(current_company)
    else
      []
    end
  end

  def outsourced_lr_messages(current_company)
    return [] unless self.is_a?(Lr) && outsourced_lr.present?
    outsourced_lr.message_details.select { |md| md.message_type == MessageDetail::INVOICE_ACTION_REQUIRED &&  md.visible_to?(current_company.id) }
  end

  def all_charge_messages_for(current_company)
    all_message_details_for(current_company).select do |m|
      m.message_type == MessageDetail::INVOICE_ACTION_REQUIRED
    end
  end

  def pending_invoice_action?
    #Venky Changed active.all  to select so that uncached count query is not fired.!
    message_details.select {|md| md.message_type == MessageDetail::INVOICE_ACTION_REQUIRED && md.state != 'closed' }.size > 0 ||
      (self.is_a?(Lr) && outsourced_lr.try(:pending_invoice_action?))
  end

  def invoice_from_facility
    return @invoice_from_facility if @invoice_from_facility.present?
    _facility = if (contract&.customer.blank? || shipper.is_generic_customer?)
                  if internal_supplementary_service_order_bill?
                    service_provider_facility&.effective_invoice_facility || contract&.invoice_from
                  else
                    serving_facility_at_origin&.effective_invoice_facility.presence || contract&.invoice_from
                  end
                elsif supplementary_service_order_bill?
                  contract&.invoice_from.presence || service_provider_facility&.effective_invoice_facility
                else
                  contract&.invoice_from.presence || serving_facility_at_origin&.effective_invoice_facility
                end
    @invoice_from_facility = _facility.presence || service_provider&.primary_facility
  end

  def invoice_to_facility
    return @invoice_to_facility if @invoice_to_facility.present?
    @invoice_to_facility = if shipper.is_generic_customer?
                              consignor_company.try(:primary_facility).try(:invoice_facility).presence || consignor_company.try(:primary_facility).presence ||
                              consignee_company.try(:primary_facility).try(:invoice_facility).presence || consignee_company.try(:primary_facility).presence
                           elsif to_pay?
                              consignee_address&.effective_invoice_facility.presence || consignee_company&.primary_facility&.effective_invoice_facility.presence ||
                              consignee_company.try(:primary_facility).presence || contract.try(:invoice_to).presence || shipper.try(:primary_facility)
                           elsif is_prepaid_lr?
                              consignor_address&.effective_invoice_facility.presence || consignor_company&.primary_facility&.effective_invoice_facility.presence ||
                              consignor_company.try(:primary_facility).presence || shipper.try(:primary_facility)
                           elsif internal_supplementary_service_order_bill?
                              customer_facility&.effective_invoice_facility.presence || contract&.invoice_to.presence || shipper&.primary_facility
                           else
                              contract.try(:invoice_to).presence || 
                              (self.respond_to?(:managed_by_branch) && self.managed_by_branch&.effective_invoice_facility).presence ||
                              self.shipper_facility&.effective_invoice_facility.presence || 
                              (self.requestable.is_a?(Lr) && self.requestable.serving_facility_at_origin&.effective_invoice_facility).presence || 
                              shipper&.primary_facility
                           end
  end

  ["from", "to"].each do |s|
    ["id", "code"].each do |p|
      define_method("invoice_#{s}_facility_#{p}") {self.send("invoice_#{s}_facility")&.send("#{p}")}
    end
  end

  def shipper_facility
    _shipper_facility = request.creator_shipper_facility if respond_to?(:request) && request.try(:creator_shipper_facility).present?
    _shipper_facility = consignor_address if _shipper_facility.blank? && consignor_address&.company_id == shipper_id
    _shipper_facility = consignee_address if _shipper_facility.blank? && consignee_address&.company_id == shipper_id
    _shipper_facility
  end

  def get_invoice_customer_id
    return shipper_id unless to_pay? || is_prepaid_lr?
    return consignor_company_id.presence || shipper_id if is_prepaid_lr?
    consignee_company_id.presence || shipper_id
  end

  def requestable
    if @requestable.nil?
      if request_id.present? && request.present? && request.procurement_request?
       @requestable = request.requestable
      else
        @requestable = false
      end
    end
    @requestable
  end

  def cancel_secondary_transport_order!
    TransportOrder.transaction do
	    self.update_attributes!(:state => CANCELED, :reason_for_canceling => Lr.cancel_reason_other(shipx_customer.try(:id)), :invoice_id => nil)
      record_cancel_event!
      cancel_driver_tracking_status_record!
      if request.present? && request.consignments_created? && request.all_lrs_delivered_or_canceled?
        request.cancel_procurement_request
      end
    end
  end

  def customer_ids
    if @customer_ids.nil?
      if request.present? && request.procurement_request?
        @customer_ids = [shipper_id]
      else
        @customer_ids = [shipper_id, consignor_company_id, consignee_company_id].uniq
      end
    end
    @customer_ids
  end

  def notify_customers
    @notify_customers ||= Company.where(:id => customer_ids).all
  end

  def customer_facilities(event=nil)
    [origin_facilities, destination_facilities, notify_customers.map(&:primary_facility), [event.try(:event_location_facility_for, notify_customers.map(&:id))]]
  end

  def origin_facilities
    if @origin_facilities.nil?
      if request.present?
        of = request.origin_facilities # lr is not permissionable, hence doing this.
      else
        of = [consignor_address]
      end
      @origin_facilities = of.select { |f| f.present? }
    end
    @origin_facilities
  end

  def destination_facilities
    if @destination_facilities.nil?
      if request.present?
        df = request.destination_facilities # lr is not permissionable, hence doing this.
      else
        df = [consignee_address]
      end
      @destination_facilities = df.select { |f| f.present? }
    end
    @destination_facilities
  end

  def service_provider_facilities(event=nil)
    [[serving_facility_at_origin], [serving_facility_at_destination], [service_provider.primary_facility],
     [event.try(:event_location_facility_for, [service_provider_id])]]
  end

  def truck_details
    extn_attr "truck_details" do 
      v = is_full_load ? "#{truck_category.try(:name)}" : ''
      [v , v.present? || !is_full_load ]
    end
  end

  def set_tracking_hash
    self.tracking_hash = SecureRandom.base64(15).tr('+/=', 'xyz') if tracking_hash.blank?
  end

  def tracking_hash_url
    @tracking_hash_url ||= ShipxConfig::CURRENT_HOST_NAME_HTTPS + "/integration/consignments/#{tracking_hash}"
  end

  def consignor_company_name_and_city
    str = ""
    #if consignor_address.present?
    #  str << "#{consignor_address.company.try(:name)} "
    #end
    if consignor_company_name.present?
      str << "#{consignor_company_name} "
    end
    str << consignor_city if consignor_city.present?
  end

  def driver_name
    extn_attr "driver_name" do 
      v = driver1.try(:name)
      [ v, v.present? && dispatched?] 
    end
  end

  def driver_mobile_number
    extn_attr "driver_mobile_number" do 
      v = driver1.try(:mobile_number)
      [v , v.present? && dispatched?]
    end
  end

  def driver_license_number
    extn_attr "driver_license_number" do 
      v = driver1.try(:license)
      [ v , v.present? && dispatched?]
    end
  end

  def weight_per_cft_from_contract
    return @weight_per_cft_from_contract if @weight_per_cft_from_contract_fetched
    @weight_per_cft_from_contract_fetched = true
    _contract = consider_wt_per_cft_from_parent? ? parent_lr.contract : weight_per_cft_from_outsourced_from_or_self
    @weight_per_cft_from_contract = _contract.try(:actual_weight_per_cft)
  end

  def weight_per_cft_from_outsourced_from_or_self
    self.contract.try(:actual_weight_per_cft).to_f == 0.0 && self.outsourced_from_lr.present? && self.outsourced_from_lr.try(:contract).present? ? self.outsourced_from_lr.contract : self.contract
  end

  def display_weight_per_cft
    weight_per_cft.presence || weight_per_cft_from_contract
  end

  def consider_wt_per_cft_from_parent?
     parent_lr_id.present? && !automatic_charge_computation_required?
  end

  def consignor_address_data_for_lane_matching 
    h = extn_attr "consignor_address_data_for_lane_matching" do 
      v = consignor_address.present? ? 
              consignor_address.data_for_lane_matching : 
              {:city => consignor_city, :state => consignor_state, :pin => consignor_pin}
      [ v, true ]
    end
    convert_hash_keys_to_sym(h) 
  end

  def convert_hash_keys_to_sym(h)
    ret = {}
    h.each do |k, v |
      if(k.is_a?(String))
        ret[k.to_sym] = v
      else
        ret[k] = v
      end
    end
    ret
  end

  def consignee_address_data_for_lane_matching 
    h = extn_attr "consignee_address_data_for_lane_matching" do 
      v = consignee_address.present? ? 
            consignee_address.data_for_lane_matching : 
            {:city => consignee_city, :state => consignee_state, :pin => consignee_pin}
      [ v, true ]
    end
    convert_hash_keys_to_sym(h) 
  end

  def pickup_branch_address_data_for_lane_matching
    h = extn_attr "pickup_branch_address_data_for_lane_matching" do
      v = pickup_branch.data_for_lane_matching if pickup_branch.present?
      [ v, pickup_branch.present? ]
    end
    convert_hash_keys_to_sym(h) if h.present?
  end

  def delivery_branch_address_data_for_lane_matching
    h = extn_attr "delivery_branch_address_data_for_lane_matching" do
      v =  delivery_branch.data_for_lane_matching if delivery_branch.present?
      [ v, delivery_branch.present? ]
    end
    convert_hash_keys_to_sym(h) if h.present?
  end

  def origin_data_for_lane_matching
    return @orig_data_for_lane if @orig_data_for_lane.present?
    @orig_data_for_lane = consignor_address_data_for_lane_matching
    @orig_data_for_lane[:lane_id_for_rating] = lane_id_for_rating 
    @orig_data_for_lane
  end

  def destination_data_for_lane_matching
    return @dest_data_for_lane if @dest_data_for_lane.present?
    @dest_data_for_lane = consignee_address_data_for_lane_matching
    @dest_data_for_lane[:lane_id_for_rating] = lane_id_for_rating 
    @dest_data_for_lane
  end

  def pickup_branch_data_for_lane_matching
    return @pickup_branch_data_for_lane if @pickup_branch_data_for_lane.present?
    @pickup_branch_data_for_lane = pickup_branch_address_data_for_lane_matching
    @pickup_branch_data_for_lane[:lane_id_for_rating] = lane_id_for_rating 
    @pickup_branch_data_for_lane
  end

  def delivery_branch_data_for_lane_matching
    return @delivery_branch_data_for_lane if @delivery_branch_data_for_lane.present?
    @delivery_branch_data_for_lane = delivery_branch_address_data_for_lane_matching
    @delivery_branch_data_for_lane[:lane_id_for_rating] = lane_id_for_rating 
    @delivery_branch_data_for_lane
  end

  def origin_data_for_lane_matching_for_delivery
    origin_data_for_lane_matching
  end
  
  def destination_data_for_lane_matching_for_pickup
    destination_data_for_lane_matching
  end

  def distance_for_pickup
    distance
  end

  def distance_for_drop
    distance
  end

  def distance_ran_for_pickup
    distance_ran
  end
  
  def distance_ran_for_drop
    distance_ran
  end

  def geoarc_distance_for_pickup
    geoarc_distance
  end

  def geoarc_distance_for_drop
    geoarc_distance
  end

  def google_api_distance_for_pickup
    google_api_distance
  end

  def google_api_distance_for_drop
    google_api_distance
  end
  
  def facility_pair_distance_for_pickup
    facility_pair_distance
  end

  def facility_pair_distance_for_drop
    facility_pair_distance
  end

 

 def generate_invoice_offline(service_date=nil)
    # if this record is already inclued in an invoice
    # either directly or through a AVO, skip it
    return if attached_vehicle_order_id.present? || invoice_id.present?

    return if !automatic_charge_computation_required?

    # if this record is under a "never" contract,
    # no need to generate an invoice
    return if contract.present? &&
      contract.billing_cycle_period.eql?(Contract::BILLING_CYCLE_PERIOD_NEVER)

    # if this record does not have all the conditions
    # required for an invoice, skip it
    return unless contract_id.present? &&
      !canceled? &&
      invoice_trigger_state.present?

    if SidekiqWorker.is_worker_active?(GenerateInvoiceWorker)
      Rails.logger.info("TransportOrder---generate_invoice_offline---GenerateInvoiceWorker---")
      GenerateInvoiceWorker.perform_in(10.seconds,self.id, service_date)
    else
      Rails.logger.info("TransportOrder---generate_invoice_offline---DelayedJob---")
      self.send_later(:generate_invoice, service_date)
    end
  end
  
  def invoicing_condition_reached?
    return false unless contract.present?
    # received by consignee and epod-verified are not sequential events. We will do special check
    case
    when contract.invoiced_when_received_by_consignee? then received_by_consignee?
    when pod_applicable? && contract.invoiced_when_epod_verified? then epod_verified?
    else contract.event_satisfies_when_to_invoice(invoice_trigger_state)
    end
  end


  def pod_applicable?
    false
  end

  def generate_invoice(service_date=nil, invoice_attrs={})
    return if attached_vehicle_order.present? || invoice_id.present?

    return if not automatic_charge_computation_required?

    return if contract.present? &&
      contract.billing_cycle_period.eql?(Contract::BILLING_CYCLE_PERIOD_NEVER)
    return unless contract.present? &&
      requires_invoice? &&
      invoice_trigger_state.present? &&
      invoicing_condition_reached?
    service_date = service_date.presence || (self.is_a?(AttachedVehicleOrder) ? self.vehicle_arrived_at.try(:to_date) : Date.current)
    invoice_attrs = invoice_attrs.merge({service_date: service_date.presence || Date.current}) if invoice_attrs[:service_date].blank?
    invoice_attrs = invoice_attrs.merge({skip_recompute_tax: true}) if self.is_a?(Lr) && self.is_prepaid_lr?
    #invoice_attrs = invoice_attrs.merge({generic_customer_invoice: shipper.is_generic_customer?})
    begin
      TransportOrder.transaction do
         self.lock!("FOR UPDATE NOWAIT")  unless self.changes.present?
        invoice = Invoice.fetch_or_create_from_transport_order(self, invoice_attrs)
        if self.is_a?(TripOrder) && contract.try(:original_shipper_group_id).present?
          Rails.logger.info("Skipping add_consignment for TripOrder with group_id #{contract.try(:original_shipper_group_id)}")
        else
          invoice.add_consignment(self)
        end
        invoice.prepare! if self.is_prepaid_or_to_pay_lr? || self.can_prepare_invoice_on_create?
      end
    rescue ActiveRecord::StatementInvalid => e
      if e.message.include?("Deadlock found when trying to get lock") || e.message.include?("deadlock detected") # PostgreSQL
        Rails.logger.error "Deadlock detected while computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
        raise e
      else
        Rails.logger.error "ActiveRecord::StatementInvalid (not a deadlock) while computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
        raise e
      end
    rescue StandardError => e
      # Catch any other general
      Rails.logger.error "Error computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
      raise e
    end  
  end

  def generic_customer_invoice_number
     transport_order_extension.try(:gst_number)
  end

  def is_prepaid_lr?
    false
  end

  def is_to_pay_lr?
    false
  end

  def can_prepare_invoice_on_create?
    contract.present? && contract.billing_cycle_period.eql?(Contract::BILLING_CYCLE_PERIOD_SINGLE)
  end

  def is_prepaid_or_to_pay_lr?
    is_prepaid_lr? || is_to_pay_lr?
  end

  def invoice_type(company_id=nil)
    company_id == shipper_id ? 'vendor' : 'customer'
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :shipper, :company_id => shipper_id}
      array << {:role => :service_provider, :company_id => service_provider_id}
    end
  end

  def shipx_customer
    return @shipx_customer if @shipx_customer.present?
    @shipx_customer = (mediator.try(:shipx_customer?) && mediator) ||
                        (service_provider.try(:shipx_customer?) && service_provider) ||
                        (shipper.try(:shipx_customer?) && shipper) ||
                        service_provider.try(:shipx_customer)
  end

  def shipx_customer_id
    shipx_customer.try(:id)
  end

  def can_create_lr? # this may be called for secondary lr too
		self.is_a?(Challan) && requestable.is_a?(Quote) && requestable.lrs.find_by_from_challan_id(self.id).blank? && find_trip_by_challan.blank?
  end

  # def can_edit_spot?
  #   self.is_a?(Challan) && requestable.is_a?(Manifest) && requestable.procurement_request.market_vehicle_auths.detect{|mva| mva.request_id == requestable.procurement_request.id}.present?  
  # end

  def can_create_trip_lr?
		self.is_a?(Challan) && requestable.is_a?(Quote) &&
			(requestable.lrs.find_by_from_challan_id(self.id).present? || (find_trip_by_challan.present? && !find_trip_by_challan.closed?))
  end

  def lane_id_for_rating
    r = extn_attr "lane_id_for_rating" do 
      if outsourced_from_lr_id.blank? && requestable && requestable.is_a?(Manifest)
        v = requestable.lane_id 
      elsif self.is_a?(TripOrder)
        v = self.manifest.lane_id
      end
      [v, v.present?]
    end
    r.try(:to_i)
  end

   def trip_level_billing_for_outsourced_delivery?
     #requestable.try(:lane).default_trip_service.try(:is_part_load_service?) ? false :  provided_service_option.try(:challan_billing_for_outsourced_delivery?)
     false #Challan has overridden the method to depend on BA service config. For part load trip, it will always be false
  end

  def vehicle_placed_time
      nil
  end

  def check_for_last_inspected_status(current_company)
    event = events.where("event_type= ? OR event_type=?",Event::VEHICLE_ACCEPTED ,Event::VEHICLE_REJECTED).where('description like ? OR description like ?',"Vehicle #{vehicle_number} is Accepted.%","Vehicle #{vehicle_number} is Rejected.%").last
    return true if event.blank? || event.event_type ==Event::VEHICLE_REJECTED
  end

  def vehicle_type
    nil
  end

  def gps_identifier
      nil
  end

  def gps_service_provider_name
      nil
  end

  def actual_distance
    self.distance_ran || distance
  end

  def fetch_lrs
    requestable = challan.requestable if challan.present?
    requestable.is_a?(Manifest) ?  requestable.lrs : []
  end

  def requestable_pickup_branch_id
    requestable.is_a?(Manifest) ? requestable.origin_facility_id : nil
  end

  def update_manage_by_facility
    requestable_origin_facility_id = requestable.manage_by_facility_id if requestable.respond_to?(:manage_by_facility_id)
    create_or_update_transport_order_extension!(manage_by_facility_id: requestable_origin_facility_id)
  end

  def existing_lr_count
     requestable.try(:lr_count).presence || 0
  end

  def requestable_pickup_at
    requestable.is_a?(Manifest) ?  requestable.manifest_date : nil
  end

  def parent_lr_charges_update_required?
    requestable && (changed.include?('total_charge') || charge_line_items.map(&:changed?).include?(true))
  end

  def recompute_charges?
    edit_charge? && automatic_charge_computation_required?
  end

  def edit_charge?
    !invoice || invoice.editable?
  end

  def arc
    @arc ||= ShipX::GeoArc.new(origin_geo_vector, destination_geo_vector) if origin_geo_vector.present? && destination_geo_vector.present?
  end

  def pickup_arc
    @pickup_arc ||= ShipX::GeoArc.new(origin_geo_vector, destination_geo_vector_for_pickup) if origin_geo_vector.present? && destination_geo_vector_for_pickup.present?
  end

  def delivery_arc
    @delivery_arc ||= ShipX::GeoArc.new(origin_geo_vector_for_delivery, destination_geo_vector) if origin_geo_vector_for_delivery.present? && destination_geo_vector.present?
  end

  def current_geo_vector 
    return @current_geo_vector if @current_geo_vector_fetched
    if current_location_facility.present?
      current_location_facility.set_coordinate if current_location_facility.coordinate.blank?
      @current_geo_vector = current_location_facility.coordinate.try(:geo_vector)
    elsif delivered?
      @current_geo_vector = destination_geo_vector  
    else 
      @current_geo_vector = origin_geo_vector
    end
    @current_geo_vector_fetched = true
    @current_geo_vector
  end

  def origin_geo_vector
    return @origin_geo_vector if @origin_geo_vector_fetched
    lat_lng = extn_attr "origin_geo_vector" do 
      if transport_order_extension&.consignor_lat_lng.present?
        v = transport_order_extension.consignor_lat_lng.split(',')
      elsif consignor_address.present?
        consignor_address.set_coordinate if consignor_address.coordinate.blank?
        v = consignor_address.coordinate.try(:latlng)
      elsif consignor_city.present? && consignor_state.present?
        consignor_city_record = City.find_by_name_and_state(consignor_city, consignor_state)
        if consignor_city_record.present? 
          consignor_city_record.set_coordinate if consignor_city_record.coordinate.blank?
          v = consignor_city_record.coordinate.try(:latlng)
        end
      end
      [v , v.present? && !v.empty?]
    end
    @origin_geo_vector_fetched = true
    @origin_geo_vector = ShipX::GeoVector.new({:lat => lat_lng[0].to_f, :lng =>lat_lng[1].to_f}) if lat_lng.present? && lat_lng.size == 2 
  end

  def destination_geo_vector
    return @destination_geo_vector if @destination_geo_vector_fetched
    lat_lng = extn_attr "destination_geo_vector" do 
	    if transport_order_extension&.consignee_lat_lng.present?
        v = transport_order_extension.consignee_lat_lng.split(',')
      elsif consignee_address.present?
	      consignee_address.set_coordinate if consignee_address.coordinate.blank?
	      v = consignee_address.coordinate.try(:latlng)
	    elsif consignee_city.present? && consignee_state.present?
	      consignee_city_record = City.find_by_name_and_state(consignee_city, consignee_state)
	      if consignee_city_record.present? 
	        consignee_city_record.set_coordinate if consignee_city_record.coordinate.blank?
	        v = consignee_city_record.coordinate.try(:latlng)
	      end
	    end
      [v , v.present? && !v.empty?]
    end
    @destination_geo_vector_fetched = true
    @destination_geo_vector = ShipX::GeoVector.new({:lat => lat_lng[0].to_f, :lng =>lat_lng[1].to_f}) if lat_lng.present? && lat_lng.size == 2 
  end

  def destination_geo_vector_for_pickup
    return @destination_geo_vector_for_pickup if @destination_geo_vector_for_pickup_fetched
    lat_lng = extn_attr "destination_geo_vector_for_pickup" do 
      if pickup_branch.present?
        pickup_branch.set_coordinate if pickup_branch.coordinate.blank?
        v = pickup_branch.coordinate.try(:latlng)
      elsif pickup_branch.try(:city).present? && pickup_branch.try(:state).present?
        pickup_branch_city_record = City.find_by_name_and_state(pickup_branch.city, pickup_branch.state)
        if pickup_branch_city_record.present? 
          pickup_branch_city_record.set_coordinate if pickup_branch_city_record.coordinate.blank?
          v = pickup_branch_city_record.coordinate.try(:latlng)
        end
      end
      [v , v.present? && !v.empty?]
    end
    @destination_geo_vector_for_pickup_fetched = true
    @destination_geo_vector_for_pickup = ShipX::GeoVector.new({:lat => lat_lng[0].to_f, :lng =>lat_lng[1].to_f}) if lat_lng.present? && lat_lng.size == 2 
  end

  def origin_geo_vector_for_delivery
    return @origin_geo_vector_for_delivery if @origin_geo_vector_for_delivery_fetched
    lat_lng = extn_attr "origin_geo_vector_for_delivery" do 
      if delivery_branch.present?
        delivery_branch.set_coordinate if delivery_branch.coordinate.blank?
        v = delivery_branch.coordinate.try(:latlng)
      elsif delivery_branch.try(:city).present? && delivery_branch.try(:state).present?
        delivery_branch_city_record = City.find_by_name_and_state(delivery_branch.city, delivery_branch.state)
        if delivery_branch_city_record.present? 
          delivery_branch_city_record.set_coordinate if delivery_branch_city_record.coordinate.blank?
          v = delivery_branch_city_record.coordinate.try(:latlng)
        end
      end
      [v , v.present? && !v.empty?]
    end
    @origin_geo_vector_for_delivery_fetched = true
    @origin_geo_vector_for_delivery = ShipX::GeoVector.new({:lat => lat_lng[0].to_f, :lng =>lat_lng[1].to_f}) if lat_lng.present? && lat_lng.size == 2 
  end

  def shipper_payments
    payments.where(:payor_id => shipper_id)
  end

  def service_provider_receipts
    payments.where(:payee_id => service_provider_id)
  end

  def mediator_payments
    payments.where(:payor_id => mediator_id)
  end

  def mediator_receipts
    payments.where(:payee_id => mediator_id)
  end

  [:shipper, :service_provider, :mediator].each do |role|
    define_method("#{role}_payments") { payments.where(:payor_id => send("#{role}_id")) } # shipper_payments
    define_method("#{role}_receipts") { payments.where(:payee_id => send("#{role}_id")) } # mediator_receipts
    #define_method("#{role}_charges") { send(:total_charge).to_f }  # shipper_charges

    [:payments, :receipts].each do |type|
      define_method("total_#{role}_#{type}_tds") { send("#{role}_#{type}").select{|p| p.active}.map(&:tds_amount).sum.to_f }
      define_method("total_#{role}_#{type}") { send("#{role}_#{type}").select{|p| p.active}.map(&:amount).sum.to_f }  # total_shipper_payments
      define_method("#{role}_#{type}_balance") { send("total_#{type}_expected", send("#{role}")) - send("total_#{role}_#{type}") } #shipper_payments_balance
    end

  end

  def total_payments_expected(company)
    charge_line_items.select { |cl| cl.payable?(company) }.inject(0.0) { |sum, cl| sum += cl.total_charge.to_f }
  end

  def total_receipts_expected(company)
    charge_line_items.select { |cl| cl.receivable?(company) }.inject(0.0) { |sum, cl| sum += cl.total_charge.to_f }
  end

  def can_change_advance_hire?
    !is_rate_copied_from_response
  end

  def tax_rate(charge_type)
    return 0 unless self.respond_to?(:tax_line_item_required?) && self.tax_line_item_required?
    ChargeHelperMethods.default_tax_rate(service, charge_type, charges_application_date)
  end

  def tax_line_item_required?
     return false if invoice.try(:tax_exempt?)
     invoice_provided_service = invoice.try(:invoice_provided_service_option).try(:provided_service)
     invoice_provided_service.present? ?  invoice_provided_service.service_tax_exempt? ? false : true  : contract.present? ? contract.is_taxable? : !provided_service.try(:service_tax_exempt?)
  end

  def can_exempt_tax?(charge_lines = [])
    _tax_exempt, _tax_exempt_reason_code = [false, ""]
    Rails.logger.info("inside  update_charges28:#{_tax_exempt.inspect}")
    Rails.logger.info("inside  update_charges29:#{_tax_exempt_reason_code.inspect}")
    Rails.logger.info("inside  update_charges29-0:#{participants.inspect}")
    if ExtensionManager.extensions_implemented?(:tax_exempt_required, participants)
      Rails.logger.info("inside  update_charges29-1:#{participants.inspect}")

       charges = charge_lines.inject({}) { |hash, cl| hash[cl.description] = hash[cl.description].to_f + cl.total_charge.to_f; hash }

       Rails.logger.info("inside  update_charges29-2:#{charges.inspect}")
       
      _tax_exempt, _tax_exempt_reason_code = ExtensionManager.call_extension(:tax_exempt_required, participants, transport_order: self, charges: charges)&.flatten

      Rails.logger.info("inside  update_charges29-3:#{_tax_exempt.inspect}")
      Rails.logger.info("inside  update_charges29-4:#{_tax_exempt_reason_code.inspect}")
    end
    Rails.logger.info("inside  update_charges30:#{_tax_exempt.inspect}")
    Rails.logger.info("inside  update_charges31:#{_tax_exempt_reason_code.inspect}")
    [_tax_exempt, _tax_exempt_reason_code]
  
  end

  # def tax_rate(charge_type)
  #   rate = nil
  #   shipper_service_provider_relation = shipper.vendor_relationships.find { |vr| vr.vendor_id == service_provider_id }
  #   if shipper_service_provider_relation.nil? || !shipper_service_provider_relation.always_bill_with_service_tax
  #     if provided_service_option.provided_service.service_tax_exempt? 
  #       rate = 0 
  #     end
  #   end
  #   rate = (mediator_id.present? && !ChargeHelperMethods.mediator_charge?(charge_type)) ? 0.0 : 
  #                                 ChargeHelperMethods.default_tax_rate(service.try(:name), charge_type, charges_application_date ) if rate.nil?
  #   rate
  # end

  # def cgst_tax_rate(charge_type)
  #   rate = nil
  #   shipper_service_provider_relation = shipper.vendor_relationships.find { |vr| vr.vendor_id == service_provider_id }
  #   if shipper_service_provider_relation.nil? || !shipper_service_provider_relation.always_bill_with_service_tax
  #     if provided_service_option.provided_service.service_tax_exempt? 
  #       rate = 0 
  #     end
  #   end
    
  #   rate = (mediator_id.present? && !ChargeHelperMethods.mediator_charge?(charge_type)) ? 0.0 : 
  #                                 ChargeHelperMethods.default_cgst_tax_rate(service.try(:name), charge_type, charges_application_date ) if rate.nil?
  #   rate
  # end

  # def sgst_tax_rate(charge_type)
  #   rate = nil
  #   shipper_service_provider_relation = shipper.vendor_relationships.find { |vr| vr.vendor_id == service_provider_id }
  #   if shipper_service_provider_relation.nil? || !shipper_service_provider_relation.always_bill_with_service_tax
  #     if provided_service_option.provided_service.service_tax_exempt? 
  #       rate = 0 
  #     end
  #   end
    
  #   rate = (mediator_id.present? && !ChargeHelperMethods.mediator_charge?(charge_type)) ? 0.0 : 
  #                                 ChargeHelperMethods.default_sgst_tax_rate(service.try(:name), charge_type, charges_application_date ) if rate.nil?
  #   rate
  # end

  # def igst_tax_rate(charge_type)
  #   rate = nil
  #   shipper_service_provider_relation = shipper.vendor_relationships.find { |vr| vr.vendor_id == service_provider_id }
  #   if shipper_service_provider_relation.nil? || !shipper_service_provider_relation.always_bill_with_service_tax
  #     if provided_service_option.provided_service.service_tax_exempt? 
  #       rate = 0 
  #     end
  #   end
    
  #   rate = (mediator_id.present? && !ChargeHelperMethods.mediator_charge?(charge_type)) ? 0.0 : 
  #                                 ChargeHelperMethods.default_igst_tax_rate(service.try(:name), charge_type, charges_application_date ) if rate.nil?
  #   rate
  # end

  def charges_application_date 
    invoice.try(:invoice_date).presence || transaction_date.presence || DateTime.current
  end

  def provided_service_name
    extn_attr "provided_service_name" do 
      v = provided_service_option.try(:name)
      [ v, v.present? ]
    end
  end

  def ils_provided_service_name
    if self.provided_service_name.present?
      service_name = self.provided_service_name.split("-").first.try(:strip)
      return (["FTL"].include?(service_name)) ? "FTL" : "PTL"
    end
  end

  def service_code
    provided_service_option.try(:service).try(:code)
  end

  def self.service_option_name_for(entity, company=nil)
    if entity.is_a?(Lr)
      entity.provided_service_option.name
    elsif entity.is_a?(Manifest)
      entity.provided_service_option.name
    elsif entity.is_a?(Request)
      entity.display_service_option_name(company)
    elsif entity.is_a?(VehicleOrder)
      entity.provided_service_option.name
    else
      nil
    end
  end

  def move_to_next_billing_cycle!
    return if self.invoice_id.blank?

    # target_shipper_location_id, target_service_provider_branch_id = get_invoice_customer_vendor_facility_ids
    target_invoice_starting_date, target_invoice_ending_date = self.contract.invoice_duration_dates_per_billing_cycle(self.invoice.invoice_date.to_date + 1.day)
    target_billing_cycle_code = shipper.is_generic_customer? ? "single_#{target_invoice_starting_date}_#{target_invoice_ending_date}" : "#{self.contract.billing_cycle_period}_#{target_invoice_starting_date}_#{target_invoice_ending_date}"
    target_invoice = nil
    TransportOrder.transaction do 
      target_invoice = Invoice.fetch_or_create_from_transport_order(self, {billing_cycle_code: target_billing_cycle_code, invoice_date: target_invoice_ending_date,
                                                                           due_date: invoice_due_date_for(target_invoice_ending_date)})
      # target_invoice = Invoice.fetch_or_create(self.service_provider, self.shipper,
      #                                        target_billing_cycle_code,
      #                                        self.contract.invoice_group,
      #                                        InvoiceFacilityGroup.fetch(self.service_provider, self.shipper, target_service_provider_branch_id, target_shipper_location_id),
      #                                        target_invoice_ending_date,
      #                                        invoice_due_date_for(target_invoice_ending_date),
      #                                        Invoice::MAKER_AUTO)
      transfer_to_invoice!(target_invoice)
    end
    target_invoice
  end

  def transfer_to_invoice!(target_invoice)
    return if invoice.blank? || target_invoice.blank? || invoice == target_invoice

    TransportOrder.transaction do
      invoice.remove_consignment(self)
      target_invoice.add_consignment(self)
    end
  end

  def sms_xml(event=nil)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('delivered-without-damage-and-shortage', rec.delivered_without_damage_and_shortage?) if rec.is_a?(Lr)}
      a.push Proc.new { |op, rec| op[:builder].tag!('current-eta', TranstechHelper.notify_date(rec.current_eta)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('original-eta', TranstechHelper.notify_date(rec.original_eta)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('quote-reference-number', rec.respond_to?(:quote) ? rec.quote.try(:reference_number) : '' ) }
      a.push Proc.new { |op, rec| op[:builder].tag!('ready-for-pickup-at', TranstechHelper.notify_date(rec.ready_for_pickup_at)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('truck-category-name', rec.truck_category.try(:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('occured-at', TranstechHelper.notify_date(event.try(:occurred_at))) }
      a.push Proc.new { |op, rec| op[:builder].tag!('driver-contact-info', rec.try(:notification_driver).try(:contact_info)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('old-current-eta', TranstechHelper.notify_date(old_current_eta(event))) }
      a.push Proc.new { |op, rec| op[:builder].tag!('dispatch-date', TranstechHelper.notify_date(rec.dispatch_date)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('pickup-vehicle-number', rec.try(:notification_vehicle_number)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('event-location', event.try(:event_location)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('user-name', event.reported_by.presence || event.creator.try(:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('consignee-display-name', rec.try(:consignee_company_name))}
      a.push Proc.new { |op, rec| op[:builder].tag!('consignor-display-name', rec.try(:consignor_company_name))}
      a.push Proc.new { |op, rec| op[:builder].tag!('invoice-number', rec.try(:invoice_number))}
      a.push Proc.new { |op, rec| op[:builder].tag!('total-packages', rec.try(:number_of_pieces))}
      a.push Proc.new { |op, rec| op[:builder].tag!('consignment-type', rec.try(:consignment_type))}
      a.push Proc.new { |op, rec| op[:builder].tag!('delivered-at', TranstechHelper.notify_date(rec.try(:delivered_at)))}
    end
    methods = [:number, :delivered_at_location, :delivered_to_contact_name, :destination_full_name, :origin_full_name, :is_full_load, 
               :weight, :weight_measure, :invoice_number, :origin_facility_full_name, :destination_facility_full_name, :requestable_number, :ref1, :ref2, :delivery_feedback_url, :consignee_company_name, :consignor_company_name, :number_of_packages]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_message_xml(event=nil)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('delivered-at', TranstechHelper.notify_date(rec.delivered_at)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('dispatch-date', TranstechHelper.notify_date(rec.dispatch_date)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('current-eta', TranstechHelper.notify_date(rec.current_eta)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('ready-for-pickup-at', TranstechHelper.notify_date(rec.ready_for_pickup_at)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('truck-category-name', rec.truck_category.try(:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('quote-reference-number', rec.respond_to?(:quote) ? rec.quote.try(:reference_number) : '') }
      a.push Proc.new { |op, rec| op[:builder].tag!('occured-at', TranstechHelper.notify_date(event.try(:occurred_at))) }
      a.push Proc.new { |op, rec| op[:builder].tag!('driver-contact-info', rec.try(:notification_driver).try(:contact_info)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('event-description', event.try(:description)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('old-current-eta', TranstechHelper.notify_date(old_current_eta(event))) }
      a.push Proc.new { |op, rec| op[:builder].tag!('pickup-vehicle-number', rec.try(:notification_vehicle_number)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('event-location', event.try(:event_location)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('user-name', event.reported_by.presence || event.creator.try(:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('consignee-display-name', rec.try(:consignee_company_name))}
      a.push Proc.new { |op, rec| op[:builder].tag!('consignor-display-name', rec.try(:consignor_company_name))}
      a.push Proc.new { |op, rec| op[:builder].tag!('invoice-number', rec.try(:invoice_number))}
      a.push Proc.new { |op, rec| op[:builder].tag!('total-packages', rec.try(:number_of_pieces))}
      a.push Proc.new { |op, rec| op[:builder].tag!('consignment-type', rec.try(:consignment_type))}
    end
    methods = [:number, :delivered_at_location, :delivered_to_contact_name, :destination, :origin, :is_full_load, :requestable_number,
                 :number_of_items_damaged, :number_of_items_delivered, :number_of_items_short, 
                 :shipper_name, :service_provider_name, :invoice_number,
                 :truck_details, :service_name, :weight,  :weight_measure, :ref1, :ref2, :active_manifest_number]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def email_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('delivered-at', TranstechHelper.notify_date(rec.delivered_at))
      op[:builder].tag!('ready-for-pickup-at', TranstechHelper.notify_date(rec.ready_for_pickup_at))
      op[:builder].tag!('truck-category-name', rec.truck_category.try(:name))
      op[:builder].tag!('quote-reference-number', rec.respond_to?(:quote) ? rec.try(:quote).try(:reference_number) : '')
      op[:builder].tag!('driver-contact-info', rec.try(:notification_driver).try(:contact_info))
      op[:builder].tag!('event-description', event.try(:description))
      op[:builder].tag!('delivery-order-numbers', rec.try(:delivery_order_numbers)) if rec.is_a?(Lr)
      op[:builder].tag!('dispatch-date', TranstechHelper.notify_date(rec.dispatch_date))
      op[:builder].tag!('occcured-at', TranstechHelper.notify_date(event.try(:occurred_at)))
      op[:builder].tag!('original_eta', TranstechHelper.notify_date(rec.original_eta))
      op[:builder].tag!('current-eta', TranstechHelper.notify_date(rec.current_eta))
      op[:builder].tag!('old-current-eta', TranstechHelper.notify_date(old_current_eta(event)))
      op[:builder].tag!('pickup-vehicle-number', rec.try(:notification_vehicle_number))
      op[:builder].tag!('service-provider-logo', rec.try(:service_provider).try(:logo))
      op[:builder].tag!('max-pay-load', truck_category.try(:max_weight).to_f)
      op[:builder].tag!('driver-name', driver1.try(:name))
      op[:builder].tag!('driver-mobile-number', driver1.try(:mobile_number))
      op[:builder].tag!('reference-number', reference_number)
      op[:builder].tag!('created-at', TranstechHelper.notify_date(created_at))
      op[:builder].tag!('pod-generated-at', TranstechHelper.notify_date(pod_received_event_occurred_at))
      op[:builder].tag!('consignor-pin', rec.try(:consignor_pin))
      op[:builder].tag!('consignee-pin', rec.try(:consignee_pin))
      op[:builder].tag!('consignee-display-name', rec.try(:consignee_display_name))
      op[:builder].tag!('consignor-display-name', rec.try(:consignor_display_name))
      op[:builder].tag!('invoice-number', rec.invoice_number)
      op[:builder].tag!('total-packages', rec.try(:number_of_pieces))
      op[:builder].tag!('consignment-type', rec.try(:consignment_type))

      op[:builder].tag!('event-location', event.try(:event_location))
      op[:builder].tag!('user-name', event.reported_by.presence || event.creator.try(:name))
      display_lr_contents.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: [:product_name, :units, :unit_type, :units_delivered]) if rec.is_a?(Lr)
    end
    methods = [:number, :delivered_at_location, :delivered_to_contact_name, :destination, :origin, :is_full_load, :requestable_number,
                 :shipper_name, :service_provider_name,
                 :truck_details, :service_name, :weight,  :weight_measure, :invoice_number, :consignor_city, :consignee_city, :ref1, :ref2, :pod_image_url, :delivery_feedback_url]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def pod_image_url
    URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, pod_image_uri).to_s  if self.is_a?(Lr) && delivered? && pod_image_uri.present? &&  ShipxConfig::CURRENT_HOST_NAME_HTTPS.present?
  end

  def delivery_feedback_url
    URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, "delivery_feedbacks/feedback/?th=#{self.tracking_hash}").to_s  if self.is_a?(Lr) && delivery_feedback_required? && ShipxConfig::CURRENT_HOST_NAME_HTTPS.present? && (delivered_at + 30.days) >=  DateTime.current
  end

  def summary
    Array.new.tap do |arr|
      arr.push ["#{consignor_city} "," #{consignee_city}"].safe_join_for_html("&raquo;")
      arr.push "#{weight} #{weight_measure}"
      arr.push "#{number_of_pieces}" if self.is_a?(Lr)
      arr.push "(#{truck_category.name})" if is_full_load && truck_category.present?
    end.safe_join_for_html("/")
  end

  def reconcilable_summary
    Array.new.tap do |arr|
      arr.push ["#{consignor_city} "," #{consignee_city}"].safe_join_for_html("&raquo;")
      consignor_details = consignor_facility_name.presence || consignor_company_name
      consignee_details = consignee_facility_name.presence || consignee_company_name
      arr.push ["#{consignor_details} "," #{consignee_details}"].safe_join_for_html("&raquo;")
    end.safe_join_for_html("/")
  end

  def consignor_facility_code
    extn_attr "consignor_facility_code" do 
      v = consignor_address.try(:code)
      [ v , v.present? ]
    end
  end

  def consignor_facility_name
    extn_attr "consignor_facility_name" do 
      v = consignor_address.try(:name)
      [ v , v.present? ] 
    end
  end
  def consignor_short_address 
    extn_attr "consignor_short_address" do 
      v = consignor_address.try(:short_address)
      [v , v.present?]
    end
  end

  def consignee_facility_code
    extn_attr "consignee_facility_code" do 
      v = consignee_address.try(:code)
      [ v , v.present? ] 
    end
  end

  def consignee_facility_name
    extn_attr "consignee_facility_name" do 
      v = consignee_address.try(:name)
      [ v, v.present? ] 
    end
  end

  def consignee_short_address 
    extn_attr "consignee_short_address" do 
      v = consignee_address.try(:short_address)
      [v , v.present?]
    end
  end

  def consignor_display_name
    [consignor_company_name, consignor_facility_name].select(&:present?).join(" / ")
  end

  def consignee_display_name
    [consignee_company_name, consignee_facility_name].select(&:present?).join(" / ")
  end

  def transport_order_reference
    "#{number}"
  end

  def display_to_ref_or_number
    transport_order_reference + "(#{self.class&.name})"
  end

  def supplementary_service_provided_for_type
    nil
  end

  def supplementary_service_provided_for_number
    nil
  end

  def supplementary_service_provided_for_id
    nil
  end

  def pickup_branch
    serving_facility_at_origin
  end

  def delivery_branch
    serving_facility_at_destination
  end

  def service_lanes(type=:all, purpose=:nil)
    return [] unless service_provider && provided_service_option
    service_provider.service_lanes_for(provided_service_option.transit_provided_service_option_id, self, type, purpose)
  end

  def get_service_lane
    Thread.current[:facility_map_cache] = Hash.new
    slane = service_lanes(:shipper).detect do |lane|
      lane.is_selectable?(arc, origin_data_for_lane_matching, destination_data_for_lane_matching)
    end
    slane = service_lanes(:blank).detect do |lane|
      lane.is_selectable?(arc, origin_data_for_lane_matching, destination_data_for_lane_matching)
    end unless slane.present?
    pslane = get_pickup_service_lane if slane.try(:recompute_transit_time_for_pick_branch?)
    dslane = get_delivery_service_lane if slane.try(:recompute_transit_time_for_delivery_branch?)

    pslane = nil if slane == pslane
    dslane = nil if slane == dslane
    Thread.current[:facility_map_cache] = nil

    [slane,pslane,dslane]
  end

  def get_pickup_service_lane
    slane = service_lanes(:shipper,:pickup).detect do |lane|
      lane.is_selectable?(pickup_arc, origin_data_for_lane_matching, pickup_branch_data_for_lane_matching)
    end
    slane = service_lanes(:blank,:pickup).detect do |lane|
      lane.is_selectable?(pickup_arc, origin_data_for_lane_matching, pickup_branch_data_for_lane_matching)
    end unless slane.present?
    slane
  end

  def get_delivery_service_lane
    slane = service_lanes(:shipper,:delivery).detect do |lane|
      lane.is_selectable?(delivery_arc, delivery_branch_data_for_lane_matching, destination_data_for_lane_matching)
    end
    slane = service_lanes(:blank,:delivery).detect do |lane|
      lane.is_selectable?(delivery_arc, delivery_branch_data_for_lane_matching, destination_data_for_lane_matching)
    end unless slane.present?
    slane
  end

  def assign_service_lane_offline
    #testcase 1
    if SidekiqWorker.is_worker_active?(AssignServiceWorker)
      Rails.logger.info("transport_order.rb---AssignServiceWorker---#{self&.id}")
      AssignServiceWorker.perform_in(20.seconds, self.id) if service_provider && confirmed? && self.respond_to?(:assign_service_lane)
    else
      Rails.logger.info("transport_order.rb---assign_service_lane---")
      self.send_later :assign_service_lane if service_provider && confirmed? && self.respond_to?(:assign_service_lane)
    end
  end

  def empty_extn_attrs_if_required
    if (self.changes.keys.map(&:to_sym) & EXTN_ATTR_REFRESH_TRIGGERS).present?
      update_extn_attr_offline(refresh=true)
    end
  end

  def update_invoice_on_shipper_change
    return unless self.is_a?(Lr)
    return if self.is_a?(Lr) && self.is_draft?
    return unless shipper_id_changed?
    return unless invoice_id.present?
    return if self&.invoice&.status == Invoice::SUBMITTED || self&.invoice&.status == Invoice::CLOSED
    self.invoice_id = nil
  end

  def consignor_address_text
    @consignor_address_text ||= [consignor_address_line1, consignor_address_line2, consignor_address_line3, 
                                "#{consignor_city} - #{consignor_pin}", consignor_state].reject { |e| e.blank? }.join(", ")
    @consignor_address_text = consignor_short_address if @consignor_address_text.blank? or @consignor_address_text == " - "
    @consignor_address_text
  end

  def consignee_address_text
    @consignee_address_text ||= [consignee_address_line1, consignee_address_line2, consignee_address_line3, 
                                "#{consignee_city} - #{consignee_pin}", consignee_state].reject { |e| e.blank? }.join(", ")
    @consignee_address_text = consignee_short_address if @consignee_address_text.blank? or @consignee_address_text == " - "
    @consignee_address_text
  end

  def consignor_city_text
    extn_attr "consignor_city_text" do 
      v = consignor_city.present? ? consignor_city : consignor_address.try(:city)
      [ v , true ] 
    end
  end
  def consignee_city_text
    extn_attr "consignee_city_text" do 
      v = consignee_city.present? ? consignee_city : consignee_address.try(:city)
      [ v , true ] 
    end
  end
  def consignor_state_text
    extn_attr "consignor_state_text" do 
      v = consignor_state.present? ? consignor_state : consignor_address.try(:state)
      [ v , true ] 
    end
  end
  def consignee_state_text
    extn_attr "consignee_state_text" do 
      v = consignee_state.present? ? consignee_state : consignee_address.try(:state)
      [ v , true ] 
    end
  end
  def consignor_phone_text 
    extn_attr "consignor_phone_text" do 
      v = consignor_phone.present? ? "\"#{consignor_phone}\"" : "\"#{consignor_address.try(:phone_number)}\""
      [ v , true ]
    end
  end
  def consignee_phone_text 
    extn_attr "consignee_phone_text" do 
      v = consignee_phone.present? ? "\"#{consignee_phone}\"" : "\"#{consignee_address.try(:phone_number)}\""
      [ v , true ]
    end
  end

  def serving_facility_at_origin_name
    extn_attr "serving_facility_at_origin_name" do 
      v = serving_facility_at_origin.try(:name).to_s
      [v , true] 
    end
  end

  def serving_facility_at_destination_name
    extn_attr "serving_facility_at_destination_name" do 
      v = serving_facility_at_destination.try(:name).to_s
      [v , true] 
    end
  end

  def received_by_consignee?
    received_by_consignee_event_occurred_at.present?
  end

  def get_origin_and_destination
    o_facility = (dispatched? && !outsourced? && current_location_facility.presence) || consignor_address.presence
    origin_id = o_facility.try(:facility_for, service_provider_id, check_city=true).try(:id)
    destination_id = consignee_address.try(:facility_for, service_provider_id, check_city=true).try(:id)
    [origin_id, destination_id]
  end

  def consignor_address_change_is_required?(origin_id)
    origin_id.present? && self.consignor_address_id != origin_id
  end

  def consignee_address_change_is_required?(destination_id)
    destination_id.present? && self.consignee_address_id != destination_id
  end

  def update_consignor_and_consignee_address(origin_id,destination_id)
    if consignor_address_change_is_required?(origin_id) && (!self.respond_to?(:last_mile_parent_lr, true) || self.send(:last_mile_parent_lr).blank?) && self.parent_lr_id.blank?
      logger.info("TransportOrder ID #{self.id} consignor address changed from #{self.consignor_address_id} to #{origin_id}")
      facility = Facility.find_by_id(origin_id)
      self.consignor_address_id = facility.try(:id)
      if self.is_a?(Lr)
        self.send(:remove_consignor_facility_id_if_address_changed)
      else
        self.consignor_city = facility.try(:city)
        self.consignor_state = facility.try(:state)
        self.consignor_pin = facility.try(:pin)
      end
    end
    if consignee_address_change_is_required?(destination_id) && self.parent_lr_id.blank?
      logger.info("TransportOrder ID #{self.id} consignee address changed from #{self.consignee_address_id} to #{destination_id}")
      facility = Facility.find_by_id(destination_id)
      self.consignee_address_id = facility.try(:id)
      if self.is_a?(Lr)
        self.send(:remove_consignee_facility_id_if_address_changed)
      else
        self.consignee_city = facility.try(:city)
        self.consignee_state = facility.try(:state)
        self.consignee_pin = facility.try(:pin)
      end
    end
    if self.changes.present?
      save!
      self.compute_rate_offline
    end
  end

  def received_by_consignee_event_occurred_at
    r = extn_attr "received_by_consignee_event_occurred_at" do 
      received_by_consignee_event = events.detect { |e| e.event_type == Event::RECEIVED_BY_CONSIGNEE}
      v = received_by_consignee_event.present? ? received_by_consignee_event.occurred_at : nil
      [ v , v.present? ] 
    end
    r.is_a?(String) ? DateTime.parse(r) : r 
  end

  def pod_received?
    (delivered? || rto?) && (pod_received_event_occurred_at.present? || (epod_received? && !provided_service_option.physical_pod_required?))
  end

  def pod_dispatched?
    (delivered? || rto?) && pod_dispatched_event_occurred_at.present?
  end

  def epod_received?
    (delivered? || rto?) && epod_received_event_occurred_at.present?
  end

  def epod_received_less_than_one_hour_back?(event_time = Time.now)
    epod_received_event_occurred_at.present? && epod_received_event_occurred_at > (event_time - 1.hour)
  end

  def pod_received_less_than_one_hour_back?(event_time = Time.now)
    pod_received_event_occurred_at.present? && pod_received_event_occurred_at > (event_time - 1.hour)
  end

  def epod_verified?
    (delivered? || rto?) && epod_verified_event_occurred_at.present?
  end

  def contains_pod?
    _attachments = self.respond_to?(:all_pod_attachments) ? all_pod_attachments : attachments
    _attachments.detect{|a| [Attachment::POD_DOCUMENT_TYPE, Attachment::EPOD_DOCUMENT_TYPE].include?(a.document_type) }.present?
  end

  def pod_document_type
    _attachments = self.respond_to?(:all_pod_attachments) ? all_pod_attachments : attachments
    _attachments.select{|a| [Attachment::POD_DOCUMENT_TYPE, Attachment::EPOD_DOCUMENT_TYPE].include?(a.document_type) }.last.try(:document_type)
  end

  def epod_verified
    ops_lr.try(:attachments).where(document_type: Attachment::EPOD_DOCUMENT_TYPE).last.try(:is_verified) ? "True" : "False"
  end

  def pod_verified
    ops_lr.try(:attachments).where(document_type: Attachment::POD_DOCUMENT_TYPE).last.try(:is_verified) ? "True"  :  "False"
  end

  def epod_verified_by
    ops_lr.try(:attachments).where(document_type:Attachment::EPOD_DOCUMENT_TYPE).last.try(:verified_by)
  end

  def pod_verified_by
    ops_lr.try(:attachments).where(document_type: Attachment::POD_DOCUMENT_TYPE).last.try(:verified_by)
  end

  def epod_event
    events.where(event_type: Event::EPOD_COPY_RECEIVED).last
  end

  def epod_event_reported_by
    epod_event.nil? ? "" : epod_event.reported_by
  end

  def epod_event_occurred_at
    epod_event.nil? ? "" : TranstechHelper.notify_date(epod_event.occurred_at)
  end

  def epod_attachment_verified
    epod_attachment.try(:is_verified)
  end

  def epod_attachment_created_by
    epod_attachment.try(:creator).try(:name)
  end

  def pod_received_event_occurred_at
    r = extn_attr "pod_received_event_occurred_at" do 
      pod_received_events = events.select { |e| e.event_type == Event::POD_COPY_RECEIVED }
      v = pod_received_events.present? ? pod_received_events.last.occurred_at : nil
      [ v , v.present? ] 
    end
    r.is_a?(String) ? DateTime.parse(r) : r 
  end

  def pod_dispatched_event_occurred_at
    r = extn_attr "pod_dispatched_event_occurred_at" do 
      pod_dispatched_event = events.detect { |e| e.event_type == Event::POD_DISPATCH_TO_COMMERCIAL }
      v = pod_dispatched_event.present? ? pod_dispatched_event.occurred_at : nil
      [ v , v.present? ] 
    end
    r.is_a?(String) ? DateTime.parse(r) : r 
  end

  def epod_received_event_occurred_at
    r = extn_attr "epod_received_event_occurred_at" do 
      epod_received_events = events.select { |e| e.event_type == Event::EPOD_COPY_RECEIVED }
      v = epod_received_events.present? ? epod_received_events.last.occurred_at : nil
      [ v , v.present? ] 
    end
    r.is_a?(String) ? DateTime.parse(r) : r 
  end

  def epod_verified_event_occurred_at
    r = extn_attr "epod_verified_event_occurred_at" do 
      epod_verified_event = events.detect { |e| e.event_type == Event::EPOD_COPY_VERIFIED }
      v = epod_verified_event.present? ? epod_verified_event.occurred_at : nil
      [ v , v.present? ] 
    end
    r.is_a?(String) ? DateTime.parse(r) : r 
  end

  def pod_for_invoicing_received?
    (delivered? || rto?) && pod_for_invoicing_received_event_occured_at.present? 
  end

  def pod_for_invoicing_received_event_occured_at
    r= extn_attr "pod_for_invoicing_received_event_occured_at" do 
      pod_for_invoicing_received_event = events.detect { |e| e.event_type == Event::POD_COPY_RECEIVED_FOR_INVOICING }
      v = pod_for_invoicing_received_event.present? ? pod_for_invoicing_received_event.occurred_at : nil
      [ v ,v.present? ]
    end
    r.is_a?(String) ? DateTime.parse(r) : r 
  end

  def old_current_eta(event)
    if event.present?
      if event.event_type == "ETA_MODIFIED" && event.is_notifiable
        from_date = $1 if event.description.match(/from (.*[AP]M) to/)
      end
    end
    from_date.present? ? Time.parse(from_date) : ""
  end

  def event_validations(event)
    return [] if event.blank?
    Array.new.tap do |msgs|
      if [Event::POD_COPY_RECEIVED, Event::POD_COPY_RECEIVED_FOR_INVOICING, Event::POD_DISPATCH_TO_COMMERCIAL].include?(event.event_type)
        if event.occurred_at.present? && delivered_at.present? && event.occurred_at < delivered_at
          msgs.push("POD receipt cannot be recorded before delivery")
        end
      elsif [Event::REQUEST_RTO].include?(event.event_type) && !outsourced?
        active_manifests = active_manifest_lrs.map{|a| a.manifest.number}.flatten.compact
        msgs.push("Please unload the LR from trips (#{active_manifests.join(", ")}) before requesting for return!") if active_manifests.present? && !(active_manifest.line_haul? || active_manifest.delivery? || active_manifest.try(:lane).try(:is_service_lane?))
        # msgs.push("Please record location of the LR before requesting for return!") if child_lrs.blank? && current_location_facility_id.blank?
      end
    end
  end

  def xapian_reindex
    xapian_mark_needs_index
    outsourced_lr.try(:xapian_mark_needs_index) if defined?(outsourced_lr)
  end

  def xapian_archive
    xapian_mark_needs_destroy 
    outsourced_lr.try(:xapian_mark_needs_destroy) if defined?(outsourced_lr)
  end

  def xapian_destroy
    return if id.blank?
    [Lr, Challan].each do |model|
      o = model.new
      o.id = id
      o.xapian_destroy
    end
  end

  def eta
    current_eta.present? ? current_eta : original_eta
  end

  def chained_transport_order_events(external_tracking=false)
    Array.new.tap do |evnts|
      display_event_types = external_tracking ? Lr::EXTERNAL_DISPLAY_EVENT_TYPES : Lr::INTERNAL_DISPLAY_EVENT_TYPES
      evnts.push(*events.select { |e| display_event_types.include?(e.event_type) })
      evnts.push(*manifest_events(external_tracking)) if self.is_a?(Lr)
    end
  end

  def lr_charge
    charge_for(ROAD_LR_CHARGE[:description]).to_f
  end

  def loading_charge
    charge_for(LOADING_CHARGE[:description]).to_f
  end

  def charges_cess1_rate
    cess1 = ChargeHelperMethods.cess1_details(service, 'freight_charge', charges_application_date)
    {name: cess1.first, rate: cess1.last}
  end

  def charges_cess2_rate
    cess2 = ChargeHelperMethods.cess2_details(service, 'freight_charge', charges_application_date)
    {name: cess2.first, rate: cess2.last}
  end

  def tracking_stops(multi_location=false)
    _requestable = requestable_for_billing.presence || requestable
    return _requestable.tracking_stops(multi_location) if _requestable.is_a?(Manifest)

    Array.new.tap do |stops|
      origin = tracking_data(consignor_address, consignor_city_record, consignor_pin, consignor_city, consignor_state, request.try(:origin_coordinate))
      dest   = tracking_data(consignee_address, consignee_city_record, consignee_pin, consignee_city, consignee_state, request.try(:destination_coordinate))

      stops.push(location_id: origin[:location_id], location_db_id: origin[:location_db_id], eta: pickup_expected_at,
                 planned_arrival_date: nil, planned_departure_date: pickup_expected_at,
                 city: origin[:city], state: origin[:state], pin: origin[:pin],
                 stop_type: ORIGIN_STOP, coordinate: origin[:coordinate], geo_fence_radius: origin[:geo_fence_radius])

      waypoints.each do |waypoint|
        waypoint.set_coordinate
        waypoint_time = waypoint.eta(pickup_expected_at)
	stops.push(location_id: waypoint.display_name, location_db_id: waypoint.id, eta: waypoint_time,
                   planned_arrival_date: waypoint_time, planned_departure_date: nil, city: waypoint.city, state: waypoint.state, pin: nil,
                   stop_type: WAYPOINT_STOP, coordinate: waypoint.coordinate, geo_fence_radius: waypoint.geo_fence_radius)
      end

      stops.push(location_id: dest[:location_id], location_db_id: dest[:location_db_id], eta: original_eta,
                 planned_arrival_date: original_eta, planned_departure_date: nil,
                 city: dest[:city], state: dest[:state], pin: dest[:pin],
                 stop_type: DESTINATION_STOP, coordinate: dest[:coordinate], geo_fence_radius: dest[:geo_fence_radius])
    end
  end

  def pod_attachments(additional_types = [])
    pod_types = [Attachment::POD_DOCUMENT_TYPE, Attachment::EPOD_DOCUMENT_TYPE] + additional_types
    attachments.where(document_type: pod_types)
  end

  def epod_attachments
    attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE)
  end

  def pod_attachments_count
    pod_attachments.size
  end

  def pod_attachments_verified
    pod_attachments.where(is_verified: true)
  end

  def pod_attachments_verified_count
    pod_attachments_verified.size
  end

  def pod_attachment
    pod_attachments.last
  end

  def epod_attachment
    epod_attachments.last
  end

  def pod_attachments_expected_count
    return 1 unless  self.is_a?(Challan)
    is_delivery_trip ? lr_count : 1
  end

  def created_by
    extn_attr "created_by" do 
      v = creator.try(:name) || "Unknown"
      [ v , true ]
    end
  end

  def extn_attr(name, &block)
    @extn_attr_hash = @extn_attr_hash || initial_extn_attr_hash

    if @extn_attr_hash.key?(name)
      value = @extn_attr_hash[name]
    elsif block_given?
      value,must_cache = block.call()
      if (must_cache)
        @extn_attr_hash[name] = value
        update_extn_attr_offline(refresh=false) if ALL_EXTN_ATTRS.include?(name)
      end
    end
    value
  end

  def initial_extn_attr_hash
    JSON.parse(Rails.application.config.disable_transport_order_extn_attrs || extn_attrs.blank? || self.supplementary_service_order_bill? ? "{}" : extn_attrs)
  end

  ALL_EXTN_ATTRS = [ 
"service_provider_name", "service_provider_code", "shipper_name", "destination_facility_category_id", "origin_facility_category_id", "pickup_vehicle_number", "truck_details", "driver_name", "driver_mobile_number", "driver_license_number", "consignor_address_data_for_lane_matching", "consignee_address_data_for_lane_matching", "lane_id_for_rating", "origin_geo_vector","origin_geo_vector_for_delivery", "destination_geo_vector","destination_geo_vector_for_pickup", "provided_service_name", "consignor_facility_code", "consignor_facility_name", "consignor_short_address", "consignee_facility_code", "consignee_facility_name", "consignee_short_address", "consignor_city_text", "consignee_city_text", "consignor_state_text", "consignee_state_text", "consignor_phone_text", "consignee_phone_text", "serving_facility_at_origin_name", "serving_facility_at_destination_name", "pod_received_event_occurred_at", "pod_for_invoicing_received_event_occured_at", "created_by", "get_invoice_customer_vendor_facility_ids", "invoice_credit_days", "service_lane_status", "inventory_reference", "delivery_branch_status", "service_string", "distance_present?", "full_load?", "delivery_event_recorded_at", "delivery_event_occurred_at", "origin", "destination", "origin_full_name", "destination_full_name", "reached_destination_facility?", "delivery_feedback", "dispatch_event_occurred_at", "manifest_dispatch_time", "consignor_address_name", "consignee_address_name", "consignor_address_code", "consignee_address_code", "serving_facility_code", "serving_facility_name", "track_inventory_by_location_at_source?", "track_inventory_by_location_at_target?", "delivered_by_company_name", "procurement_vendor_pickup_facility_id", "transit_points", "show_shipper?", "procurement_service_provider_name",
"display_service_name", "service_lane_name", "outsourced?", "outsourced_lr_number", "outsourced_service_provider_name", "primary_service_provider_name", "service_provided_by", "ftl_secondary_service_provider", "permit_hold_removed_at", "material_hold_removed_at", "consignee_hold_removed_at", "discrepancy_hold_removed_at", "permit_hold_added_at", "material_hold_added_at", "consignee_hold_added_at", "discrepancy_hold_added_at", "unloaded_at_delivery_branch", "consignee_lat", "consignee_lng", "inventory_update_reqd_at_source", "inventory_update_reqd_at_target","pickup_branch_address_data_for_lane_matching","delivery_branch_address_data_for_lane_matching", "epod_received_event_occurred_at", "epod_verified_event_occurred_at", "pod_dispatched_event_occurred_at", "consignor_lat", "consignor_lng", "received_by_consignee_event_occurred_at"
]

  
  def update_extn_attr_offline(refresh=false)
    return if self.new_record? || self.destroyed? || (!refresh && @update_extn_attr_fired) ||
        (refresh && @update_extn_attr_fired_with_refresh)
    @update_extn_attr_fired = true
    @update_extn_attr_fired_with_refresh = true if refresh
    
    #sidekiq
    if SidekiqWorker.is_worker_active?(UpdateExtnWorker)
      UpdateExtnWorker.perform_async(self.id,refresh) unless (Rails.application.config.disable_transport_order_extn_attrs || self.supplementary_service_order_bill?) && default_extn_attrs?
    else
      send_later(:update_extn_attr, refresh) unless (Rails.application.config.disable_transport_order_extn_attrs || self.supplementary_service_order_bill?) && default_extn_attrs?
    end 
  end

  def default_extn_attrs?
    extn_attrs.blank? || extn_attrs == '{}'
  end

  def update_extn_attr(refresh=false, *names)
    @update_extn_attr_fired = true
    if refresh
      @update_extn_attr_fired_with_refresh = true 
      @extn_attr_hash = {}
      self.extn_attrs = {}.to_json
    end

    if Rails.application.config.disable_transport_order_extn_attrs || self.supplementary_service_order_bill?
      self.extn_attrs = nil
    else
      names = ALL_EXTN_ATTRS if refresh || names.empty?
      names.each do |name| 
        if respond_to?(name.to_sym)
          send name.to_sym
        else 
          logger.info "#{self.class} does not respond to #{name.to_sym}"
        end
      end
      self.extn_attrs = @extn_attr_hash.to_json
    end

    save if self.extn_attrs_changed?
  end

  def automatic_charge_computation_required?
    transport_order_extension.blank? ||
      transport_order_extension.compute_charges?
  end

  def automatic_charge_computation_not_required!
    raise ShipxException.new("#{invoice&.number.presence || invoice_id} Invoice is in submitted status.Changes are not allowed", self) if self.invoice.present? && self.invoice.submitted?
    if transport_order_extension.present?
      transport_order_extension.update_attributes!(compute_charges: false)
    else
      self.id.present? ? self.create_transport_order_extension!(compute_charges: false) : self.build_transport_order_extension(compute_charges: false)
    end
    invoice.destroy if invoice.present? && invoice.editable? && invoice.transport_orders.size == 1
  end

  def automatic_charge_computation_required!
    if transport_order_extension.present?
      transport_order_extension.update_attributes!(compute_charges: true)
    else
      self.id.present? ? self.create_transport_order_extension!(compute_charges: true) : self.build_transport_order_extension(compute_charges: true)
    end
  end

  def can_record_tracking_update?(event_time=Time.now, event_type=nil)
    !delivered? || delivered_at.blank? || delivered_at >= event_time || 
      (event_type.present? && event_type == Event::VEHICLE_LEFT && event_time < (delivered_at + 1.day) )
  end

  def temperature_controlled?
    false # catch all
  end

  def add_to_attached_vehicle_order(av, date=attached_vehicle_order_date, avo=nil)
    return attached_vehicle_order if attached_vehicle_order_id.present?

    avo = av.generate_attached_vehicle_order(date) unless avo.present?

    if avo.present? && avo.try(:charges_only_at_vehicle_order?)
      self.automatic_charge_computation_not_required!
      self.attached_vehicle_order_id = avo.id
      self.invoice_id = nil
      self.charge_line_items.reject(&:destroyed?).each { |cl| cl.estimated_units = cl.total_charge = 0 }
      self.total_charge = 0.0
    end
    return avo
  end

  def requestable_number
    requestable.number if requestable.present?
  end

  def other_dispatched_challans
    return false
  end

  def display_payments
    self.payments.map{|p| [p.amount.to_f, p.payment_mode, p.payment_type]}
  end

  def update_or_create_toe_record(consolidate, is_draft)
    if self.transport_order_extension.present? 
      self.transport_order_extension.update_attributes!(:consolidate => consolidate, :draft => is_draft, :multi_invoice => true)
    else
      self.build_transport_order_extension(:consolidate => consolidate, :draft => is_draft, :multi_invoice => true).save!
    end
  end

  def consignment_type
    self.transport_order_extension.try(:consignment_type) if self.transport_order_extension.present?
  end

  def risk_at
    transport_order_extension.try(:risk_at) if self.transport_order_extension.present?
  end

#  def update_consignment_invoices_table!(ci_attrs_arr=nil, content_attrs=nil)
#    TransportOrder.transaction do
#      s_id = self.try(:shipper_id)
#      if ci_attrs_arr.present?
#        ci_attrs_arr.each do |ci|
#          con_invoice = self.consignment_invoice.where(shipper_id: s_id, delivery_order_number: ci[:delivery_order_number], invoice_number: nil).try(:first)
#          ci[:shipper_id] = s_id
#          ci[:skip_lr_invoice_update] = true
#          con_invoice.present? ? con_invoice.update_attributes!(:invoice_number => ci[:invoice_number], :invoice_date => ci[:invoice_date].present? ? Date.parse(ci[:invoice_date].to_s) : nil, :invoice_value => ci[:invoice_value], :eway_bill_number => ci[:eway_bill_number],:added_by => ci[:added_by].present? ? ci[:added_by] : 'api', :consolidate_eway_bill_number => ci[:consolidate_eway_bill_number], :eway_bill_expiry_date => ci[:eway_bill_expiry_date].present? ? Date.parse(ci[:eway_bill_expiry_date].to_s) : nil, :skip_lr_invoice_update => 'true') : self.consignment_invoice.create!(ci.merge(:shipper_id => s_id))
#        end
#      end
#      if content_attrs.present?
#        content_attrs.values.each do |ca|
#          ca_in = self.consignment_invoice.where(shipper_id: s_id, delivery_order_number: ca['delivery_order_number']).try(:first)
#          ca_in.present? ? ca_in.update_attributes!(:delivery_order_number => ca['delivery_order_number'], :shipper_id => s_id, :skip_lr_invoice_update => 'true') : self.consignment_invoice.create!(:delivery_order_number => ca['delivery_order_number'], :shipper_id => s_id, :skip_lr_invoice_update => 'true')
#        end
#      end
#      self.update_invoice_number!
#    end
#  end

#  def update_consignment_invoices_table!(ci_attrs_arr=nil, content_attrs=nil)
#    TransportOrder.transaction do
#
#      if ci_attrs_arr.present?
#        ci_attrs_arr.each do |ci|
#          do_number = ci[:delivery_order_number].presence
#          invoice_number = ci[:invoice_number].presence
#          next if do_number.blank? && invoice_number.blank?
#
#          invoice_value = invoice_number.present? ? ci[:invoice_value].to_f : 0.0
#          invoice_date = ci[:invoice_date].present? ? Date.parse(ci[:invoice_date].to_s) : nil
#
#          added_by = ci[:added_by].presence || 'api'
#          ew_bill = ci[:eway_bill_expiry_date].presence if invoice_number.present?
#          ew_expiry_date = ew_bill.present? && ci[:eway_bill_expiry_date].present? ? Date.parse(ci[:eway_bill_expiry_date].to_s) : nil
#          cew_bill = ci[:consolidate_eway_bill_number].presnece if ew_bill.present?
#
#          query = self.consignment_invoice.where(shipper_id: shipper_id).where(delivery_order_number: do_number)
#          query = invoice_number.present? ? query.where('invoice_number is null or invoice_number = ?', invoice_number) : query.where(invoice_number: nil)
#          ci = query.first
#
#          if ci.present? 
#            ci.update_attributes!(invoice_number: invoice_number, invoice_date: invoice_date, invoice_value: invoice_value,
#                                  eway_bill_number: ew_bill, consolidate_eway_bill_number: cew_bill, eway_bill_expiry_date: ew_expiry_date, 
#                                  added_by: added_by, skip_lr_invoice_update: 'true')
#          else
#            self.consignment_invoice.create!(shipper_id: shipper_id, delivery_order_number: do_number, 
#                                             invoice_number: invoice_number, invoice_date: invoice_date, invoice_value: invoice_value,
#                                             eway_bill_number: ew_bill, consolidate_eway_bill_number: cew_bill, eway_bill_expiry_date: ew_expiry_date,
#                                             added_by: added_by, skip_lr_invoice_update: 'true')
#          end
#        end
#      end
#
#      if content_attrs.present?
#        content_attrs.values.each do |ca|
#          next unless ca['delivery_order_number'].present?
#          ca_in = self.consignment_invoice.where(shipper_id: s_id, delivery_order_number: ca['delivery_order_number']).try(:first)
#          self.consignment_invoice.create!(:delivery_order_number => ca['delivery_order_number'], :shipper_id => s_id, :skip_lr_invoice_update => 'true') unless ca_in.present?
#        end
#      end
#
#      self.update_invoice_number!
#    end
#  end

  def update_consignment_invoices_table!(ci_attrs_arr=nil, content_attrs=nil)
    TransportOrder.transaction do
      if ci_attrs_arr.present?
        do_numbers = ci_attrs_arr.map{ |ci| ci[:delivery_order_number] }.uniq
        do_numbers.each do |do_number|
          do_ci_attrs = ci_attrs_arr.select { |ci| ci[:delivery_order_number] == do_number }
          is_add_only_do = do_ci_attrs.all? { |ci| ci[:is_add_only_do].present? && ['y', 'yes', 'true'].include?(ci[:is_add_only_do].downcase) }
          next if do_ci_attrs.blank?
          self.consignment_invoice.where(shipper_id: shipper_id, delivery_order_number: do_number).map(&:destroy) unless is_add_only_do
          do_ci_attrs.each do |ci|
            invoice_number = ci[:invoice_number].presence
            next if do_number.blank? && invoice_number.blank?
            attrs = {shipper_id: shipper_id, delivery_order_number: do_number, invoice_number: invoice_number, skip_lr_invoice_update: 'true'}
            attrs[:invoice_value] = invoice_number.present? ? ci[:invoice_value].to_f : 0.0
            attrs[:invoice_date] = ci[:invoice_date].present? ? Date.parse(ci[:invoice_date].to_s) : nil
            attrs[:cod_amount]   = ci[:cod_amount].presence || 0.0
            attrs[:weight] = ci[:weight].presence
            attrs[:weight_measure] = ci[:weight_measure]
            attrs[:volumetric_weight] = ci[:volumetric_weight]
            attrs[:pickable_units] = ci[:pickable_units].presence
            attrs[:added_by] = ci[:added_by].presence || 'api'
            if invoice_number.present?
              attrs[:eway_bill_number] = ci[:eway_bill_number].presence
              if attrs[:eway_bill_number].present?
                attrs[:eway_bill_expiry_date] = ci[:eway_bill_expiry_date].present? ? Date.parse(ci[:eway_bill_expiry_date].to_s) : nil
                attrs[:consolidate_eway_bill_number] = ci[:consolidate_eway_bill_number].presence
              end
            end
            attrs[:additional_ref_attributes] = ci[:additional_ref_attributes] if ci[:additional_ref_attributes].present?
            if do_number.blank?
              self.reload
              ci = self.consignment_invoice.detect{|ci| ci.invoice_number == invoice_number } 
              ci.present? ? ci.update_attributes(attrs) : self.consignment_invoice.create!(attrs)
            else
              self.consignment_invoice.create!(attrs)
            end
          end
        end
      end

      if content_attrs.present?
        content_attrs.values.each do |ca|
          next unless ca['delivery_order_number'].present?
          ca_in = self.consignment_invoice.where(shipper_id: shipper_id, delivery_order_number: ca['delivery_order_number']).try(:first)
          self.consignment_invoice.create!(:delivery_order_number => ca['delivery_order_number'], :shipper_id => shipper_id, :skip_lr_invoice_update => 'true') unless ca_in.present?
        end
      end
      self.reload
      self.update_invoice_number!
    end
  end

  def update_invoice_number!
    TransportOrder.transaction do
      old_volwi = self.volumetric_weight_input
      ci = ConsignmentInvoice.where(lr_id: self.id)
      invoice_num = ci.map(&:invoice_number).compact.join(', ')
      invoice_val = ci.map{|a| a.invoice_value}.map(&:to_f).reduce(:+)
      Rails.logger.info("Read attributes number in update_invoice_number! : #{self.read_attribute(:number)} ")
      self.update_attributes!(:invoice_number => invoice_num, :draft_lr => self.read_attribute(:number).blank?, :consignment_value => invoice_val)
      new_volwi = self.reload.volumetric_weight_input
      if old_volwi != new_volwi
        self.compute_rate_offline
      end
    end
  end

  def update_consignment_weight!
    TransportOrder.transaction do
      lr_c = self.lr_contents
      weight = lr_c.map(&:weight_input).compact.reduce(:+)
      weight_measure = lr_c.map(&:weight_measure).try(:uniq).try(:first)
      self.update_attributes!(:weight => weight, :weight_measure => weight_measure)
    end
  end

  def recompute_weight_based_on_lrs
    Challan.transaction do
      # return unless requestable.is_a?(Request) # Commented regarding Ticket number I1624
      case requestable_for_billing
      when Lr       then ch_lrs = [requestable_for_billing]
      when Manifest then ch_lrs = requestable_for_billing.lrs
      else               ch_lrs = []
      end

      return if ch_lrs.blank?

      wt_measure      = weight_measure.presence || ch_lrs.first.weight_measure
      total_weight    = ch_lrs.sum { |lr| lr.send("weight_in_#{wt_measure.downcase}").to_f }
      number_of_items = ch_lrs.sum { |lr| lr.number_of_packages.to_f }

      _trip_order = requestable_for_billing.is_a?(Manifest) ? requestable_for_billing.trip_order : nil
      [self, _trip_order].compact.each do |_to|
        Rails.logger.info("recompute_weight_based_on_lrs:: id: #{_to&.id} => (old value, new value), weight_measure: (#{_to.weight_measure}, #{wt_measure}), weight: (#{_to.weight}, #{total_weight}), number_of_pieces: (#{_to.number_of_pieces} ,#{number_of_items.to_i})--------------------------challan : #{self.inspect}")
        _to.update_attributes!(weight_measure: wt_measure, weight: total_weight, extn_attrs: nil, number_of_pieces: "#{number_of_items.to_i} Items")
      end
    end
  end

  def product_name
    ""
  end

  def products_desc
    ""
  end

  def update_draft_status_of_toe
    self.try(:transport_order_extension).update_attributes!(:draft => false)
  end

  def status
    readable_state
  end

  def add_hold_status!(attrs,save_lr=true)
    lr = self
    raise ShipxException.new("Consignment is already on #{attrs['hold_type']}", self) if lr.try(:hold_status).present? && lr.consignment_holds.map(&:hold_type).map(&:downcase).include?(attrs['hold_type'].downcase)
    hold = lr.consignment_holds.create!(attrs)
    event = lr.events.create!(creator_id: current_user_id,
                              event_type: Event::HOLD,
                              event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::HOLD).try(:id),
                              occurred_at: Time.zone.parse(DateTime.current.to_s),
                              event_location_facility_id: current_location_facility_id,
                              description: [ConsignmentHold.hold_event_description(hold.hold_type), hold.remarks].reject(&:blank?).join(' - '))
    if save_lr
      lr.assign_attributes(:draft_lr => true) if (lr.try(:transport_order_extension).try(:draft) == true)
      lr.save!
    end
  end

  def remove_hold_status!(attrs)
    lr = self
    raise ShipxException.new("Consignment is not on #{attrs['hold_type']}", self) unless lr.try(:hold_status).present? && lr.consignment_holds.map(&:hold_type).map(&:downcase).include?(attrs['hold_type'].downcase)
    hold = lr.consignment_holds.where(hold_type: attrs['hold_type']).first
    remarks = attrs['remarks'].presence || "Removed"
    Lr.transaction do
      if hold.present?
        hold.destroy
        event = lr.events.create!(creator_id: current_user_id,
                                  event_type: Event::RELEASED_FROM_HOLD,
                                  event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::RELEASED_FROM_HOLD).try(:id),
                                  occurred_at: Time.zone.parse(DateTime.current.to_s),
                                  event_location_facility_id: current_location_facility_id,
                                  description: [ConsignmentHold.release_event_description(hold.hold_type), remarks].reject(&:blank?).join(' - '))
      end
    end
  end

  def create_cost_revenue_for_requestable(obj=self,challan_percentage=1)
    _requestable = respond_to?(:requestable_for_billing) ? requestable_for_billing : requestable
    return nil unless _requestable.present?
    if !automatic_charge_computation_required? && attached_vehicle_order_id.blank?
      revenue_contributers.map(&:destroy)
      return
    end
    if _requestable.is_a?(Lr)
        revenue_contributer = _requestable.attached_vehicle_order.presence || _requestable
        obj.create_cost_revenue(revenue_contributer, (100*challan_percentage))
    elsif _requestable.is_a?(VehicleOrder)
        revenue_contributer = _requestable.attached_vehicle_order.presence || _requestable
        obj.create_cost_revenue(revenue_contributer, (100*challan_percentage))
        _requestable.create_cost_revenue_for_requestable
    elsif _requestable.is_a?(Manifest)
      provided_vehicle_avo = parent_lrs.map { |lr| lr.attached_vehicle_order }.compact.first
      if provided_vehicle_avo.present?
	      revenue_contributers.where(revenue_contributer_id: parent_lrs.map(&:id)).map(&:destroy)
        obj.create_cost_revenue(provided_vehicle_avo, (100*challan_percentage))
      elsif _requestable.trip_order.present?
        obj.create_cost_revenue(_requestable.trip_order, (100*challan_percentage))
      else
        _requestable.create_cost_revenue(obj, challan_percentage)
      end
    elsif _requestable.is_a?(Quote) # should not come here
      lrs = Lr.where(from_challan_id: self.id, state: TransportOrder::DELIVERED).all
      lrs.map{|lr| obj.create_cost_revenue(lr,(100*challan_percentage)) } if lrs.present?
    end
  end

   def create_cost_revenue(primary_transport_order, cost_percentage=100, is_pickup=nil, is_line_haul=nil, is_delivery=nil, is_feeder=nil, is_service=nil)
    return nil unless primary_transport_order.present?
    cost_percentage = 0 if primary_transport_order.canceled? # sell side cancelled no need buy side percentage
    is_delivery = true if is_pickup.nil? && is_line_haul.nil? && is_delivery.nil? && is_feeder.nil? && is_service.nil?
    revenue_contributer = revenue_contributers.where(revenue_contributer_id: primary_transport_order.id).last
    if revenue_contributer.present?
    	revenue_contributer.update_attributes!(cost_service_provider_id: service_provider_id,
						                                  cost_percentage: cost_percentage,
						                                  shipper_id: primary_transport_order.shipper_id,
						                                  revenue_service_provider_id: primary_transport_order.service_provider_id,
						                                  is_pickup: is_pickup,
						                                  is_line_haul: is_line_haul,
                                              is_feeder: is_feeder,
                                              is_service: is_service,
						                                  is_delivery: is_delivery)
    else
	    revenue_contributers.create!(cost_service_provider_id: service_provider_id,
	                                  cost_percentage: cost_percentage,
	                                  shipper_id: primary_transport_order.shipper_id,
	                                  revenue_contributer_id: primary_transport_order.id,
	                                  revenue_service_provider_id: primary_transport_order.service_provider_id,
	                                  is_pickup: is_pickup,
	                                  is_line_haul: is_line_haul,
                                    is_feeder: is_feeder,
                                    is_service: is_service,
	                                  is_delivery: is_delivery)
	  end
  end

  def cancel_cost_revenue
  	return if cost_contributers.blank? && revenue_contributers.blank?
    if SidekiqWorker.is_worker_active?(ReallocateCostAndRevenueContributerWorker)
      Rails.logger.info("TransportOrder---cancel_cost_revenue---ReallocateCostAndRevenueContributerWorker---")
      ReallocateCostAndRevenueContributerWorker.perform_async(self.id)
    else
      Rails.logger.info("TransportOrder---cancel_cost_revenue---DelayedJob---")
      self.send_later(:reallocate_cost_and_revenue_contributer)
    end
  end

  def reallocate_cost_and_revenue_contributer
    if revenue_contributers.present?
      revenue_contributers.map(&:destroy) #Buy side cancel destroy all because we creating record based on Buy side
    elsif cost_contributers.present?
      chs = cost_contributers.map(&:cost_contributer) #Sell side cancel we should recalculate all Buy side related this Lr/TripOrder
      cost_contributers.map(&:destroy)
      chs.map(&:create_cost_revenue_for_requestable)
    end
  end

  def oda_charge
    charge_for(ODA_CHARGE[:description]).to_f
  end

  def update_gps_distance(distance)
    return unless distance.to_f > 0
    TransportOrder.transaction do
      if transport_order_extension.present?
        transport_order_extension.update_attributes!(gps_distance: distance)
      else
        self.create_transport_order_extension!(gps_distance: distance)
      end
      self.update_attributes!(distance_ran: distance) if distance_ran.to_f == 0.0
    end
  end

  def additional_kms_charge
    charge_for(ADDITIONAL_KMS_CHARGE[:description]).to_f
  end

  def handling_charge
    charge_for(HANDLING_CHARGE[:description]).to_f
  end

  # for SMS
  def origin_full_name
    @origin_full_name ||= consignor_address.try(:company_and_city_name) || consignor_city
  end

  def destination_full_name
    @destination_full_name ||= consignee_address.try(:company_and_city_name) || consignee_city
  end

  def origin_facility_full_name
    @origin_facility_full_name ||= consignor_address.try(:full_name)
  end

  def destination_facility_full_name
    @destination_facility_full_name ||= consignee_address.try(:full_name)
  end

  def notification_vehicle_number
    pickup_vehicle_number
  end

  def notification_driver
    driver1
  end
  # end

  def unconfirmed?
    transport_order_extension.try(:draft).present?
  end

  def confirmed?
    !unconfirmed?
  end

  def revise_eta!(revised_eta, event_date, event_notes, user_id=nil, extension_flag=false, extended_day = nil)
    return if revised_eta.blank? || delivered? || canceled? ||
                 (current_eta.present? && current_eta == revised_eta)

    raise ShipxException.new(self, "ETA should be greater than ready for pickup time") if ready_for_pickup_at.present? && ready_for_pickup_at > revised_eta

    notes = event_notes.present? ? "#{event_notes} "  : ""
    notes += "[ETA modified from #{Request.formatted_date2(current_eta, true)} to #{Request.formatted_date2(revised_eta, true)}"
    notes += (extension_flag && extended_day.present? && extended_day > 0) ? " || Plus #{extended_day} Day included to revised ETA. ]" : "]"

    Lr.transaction do
      self.events.create!(event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::ETA_MODIFIED).try(:id),
        occurred_at: event_date,
        description: notes,
        creator_id: user_id,
        updater_id: user_id)
      updatable = defined?(outsourced_lr) && outsourced_lr.is_a?(Lr) ? outsourced_lr : self
      updatable.update_attributes!(current_eta: revised_eta)
      self.challan.update_attributes!(current_eta: revised_eta) if self.is_a?(Lr) && self.challan.present? && self.manifests.size == 0
    end
  end

  def revise_pickup_eta!(revised_eta, event_date, event_notes, user_id=nil, extension_flag=false, extended_day = nil)
    return if revised_eta.blank? || dispatched? || canceled? ||
                 (pickup_expected_at.present? && pickup_expected_at == revised_eta)

    raise ShipxException.new(self, "ETA should be greater than ready for pickup time") if ready_for_pickup_at.present? && ready_for_pickup_at > revised_eta

    notes = event_notes.present? ? "#{event_notes} "  : ""
    notes += "Expected Pickup ETA modified from #{Request.formatted_date2(pickup_expected_at, true)} to #{Request.formatted_date2(revised_eta, true)}"
    # notes += (extension_flag && extended_day.present? && extended_day > 0) ? " || Plus #{extended_day} Day included to revised ETA. ]" : "]"

    Lr.transaction do
      self.events.create!(event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::ETA_MODIFIED).try(:id),
        occurred_at: event_date,
        description: notes,
        creator_id: user_id,
        updater_id: user_id)
      updatable = defined?(outsourced_lr) && outsourced_lr.is_a?(Lr) ? outsourced_lr : self
      updatable.update_attributes!(pickup_expected_at: revised_eta)
      # self.challan.update_attributes!(current_eta: revised_eta) if self.is_a?(Lr) && self.challan.present? && self.manifests.size == 0
    end
  end

  def compute_pickup_eta(current_coordinate, event_time, truck_category_id)
    recompute_eta_from_intransit(current_coordinate, event_time, truck_category_id, [], true)
  end

  def recompute_eta_from_intransit(current_coordinate, current_time, tc_id=nil, stops=[], is_pickup=false)
    if !is_pickup
      old_eta = current_eta.presence || original_eta.presence
      return unless old_eta.present? && recompute_eta_from_intransit?
      stop_points = []
    end
    tc_id = tc_id.presence || truck_category_id
    company = requestable.is_a?(Manifest) ? requestable.service_provider : shipx_customer
    current_time = current_time.present? && current_time.is_a?(String) ? Time.zone.parse(current_time) : current_time
    current_time = current_time.in_time_zone if current_time.present?

    if dispatched?
      if stops.size == 0
        destination = destination_geo_vector
        new_eta = company.eta_from_intransit(current_coordinate, current_time, destination, tc_id)
      elsif stops.size >= 1
        new_eta = requires_schedule_based_eta_computation?(stops) ?
          recompute_eta_from_intransit_for_trip_with_schedule(company, current_coordinate, current_time, tc_id, stops) :
          recompute_eta_from_intransit_for_trip_without_schedule(company, current_coordinate, current_time, tc_id, stops)
      end
      update_eta_from_intransit(new_eta, current_time) if new_eta.present?
    else
      return if pickup_expected_at.present? && pickup_expected_at != ready_for_pickup_at
      destination = origin_coordinate
      company = service_provider if company.blank?
      new_eta = company.eta_from_intransit(current_coordinate, current_time, destination, tc_id)
      update_eta_from_intransit(new_eta, current_time, 0, false, nil, is_pickup) if new_eta.present?
    end
  end

  def requires_schedule_based_eta_computation?(stops)
    requestable.is_a?(Manifest) && requestable.is_trip_scheduled? &&
      stops.present? && stops.first.try(:curr_arrival_time).present?
  end

  def recompute_eta_from_intransit_for_trip_without_schedule(company, current_coordinate, current_time, tc_id=nil, stops=[])
    return unless stops.present?

    avg_speed = company.try(:average_kms_per_day, tc_id)
    return unless avg_speed.to_f > 0

    compute_google_based_eta = company.compute_google_based_eta?
    new_eta = nil

    if compute_google_based_eta
      _destination = destination_geo_vector
      destination = [_destination.try(:lat), _destination.try(:lng)] 
      stop_points = stops.map(&:facility).map(&:coordinate).map(&:latlng) - [destination]
      _distance, trip_details = company.google_api_distance(current_coordinate.try(:latlng), destination, stop_points)
      curvature = 1
    else
      curvature = company.try(:curvature).try(:to_f)
      return unless curvature.to_f > 0
    end
    stops.each_with_index do |s, index| 
      _unloading_hours = (s.exp_departure_time.present? && s.exp_arrival_time.present?) ? (s.exp_departure_time.hour - s.exp_arrival_time.hour) :
                        s.try(:facility).try(:unloading_hours).presence || (shipper.present? && shipper.unloading_hours).presence || 
                        shipx_customer.unloading_hours.presence || 0
      if compute_google_based_eta
        distance = trip_details.try(:[], :trip_details).try(:[], index).try(:[], :distance).present? ? trip_details[:trip_details][index][:distance] / 1000 : 0
      else
        destination = s.try(:facility).try(:coordinate)
        distance = current_coordinate.p2p_distance_to(destination)
        current_coordinate = destination
      end
      delta = distance.to_f * curvature / avg_speed
      delta = delta.ceil()
      new_eta = (delta.to_f > 0) ? current_time + delta.to_f.days : nil
      s.update_stop_curr_arrival_depart_time(new_eta, _unloading_hours) if new_eta.present?
      current_time = (new_eta.presence || current_time) + _unloading_hours.hours
    end

    new_eta
  end

  def recompute_eta_from_intransit_for_trip_with_schedule(company, current_coordinate, current_time, tc_id=nil, stops=[])
    avg_speed = company.try(:average_kms_per_day, tc_id)
    return unless avg_speed.to_f > 0

    next_stop = stops.try(:first)
    return unless next_stop.present? && next_stop.curr_arrival_time.present? &&
      next_stop.facility.present? && next_stop.facility.coordinate.present?

    compute_google_based_eta = company.compute_google_based_eta?

    final_stop_eta = nil
    if compute_google_based_eta
      distance, trip_details = company.google_api_distance(current_coordinate.try(:latlng), next_stop.facility.latlng, [])
      delta = distance.to_f / avg_speed
    else
      curvature = company.try(:curvature).to_f
      return unless curvature.to_f > 0
      destination = next_stop.facility.coordinate
      distance = current_coordinate.p2p_distance_to(destination)
      delta = distance.to_f * curvature / avg_speed
    end
    
    delta = delta.ceil()
    stop_eta_by_distance = current_time + delta.to_f.days if delta.to_f > 0

    return unless stop_eta_by_distance.present? &&
      next_stop.can_update_curr_time_attrs?(Manifest::ARRIVAL_DELAY)

    if next_stop.require_curr_arrival_time_revision?(stop_eta_by_distance)
      delay_in_minutes = (stop_eta_by_distance - next_stop.curr_arrival_time)/60.0
      stops.each do |_stop|
        _stop.update_curr_time_attr(Manifest::ARRIVAL_DELAY, delay_in_minutes, is_future_stop=true)
        final_stop_eta = _stop.curr_arrival_time
      end
    elsif next_stop.require_curr_arrival_time_advance?(stop_eta_by_distance)
      next_stop.update_curr_arrival_time(stop_eta_by_distance)
    end
    final_stop_eta
  end

  def update_eta_from_intransit(new_eta, current_time, unloading_hours=0, extension_flag=false, extended_day=nil, is_pickup=false)
    return if new_eta.blank? || current_time.blank?
    if is_pickup
      old_eta = pickup_expected_at
      new_eta = new_eta + unloading_hours.try(:hours)
      #return if new_eta.try(:to_date) <= old_eta.try(:to_date)
      return if new_eta.try(:to_date) == old_eta.try(:to_date)

      calendar = provided_service_option.calendar
      new_eta = calendar.closing_time_on_date(new_eta) if calendar.present? && old_eta == calendar.closing_time_on_date(old_eta)
      revise_pickup_eta!(new_eta, current_time, "")
    else
      old_eta = current_eta.presence || original_eta.presence
      return unless old_eta.present? && recompute_eta_from_intransit?

      new_eta = new_eta + unloading_hours.try(:hours)
      return if new_eta.try(:to_date) <= old_eta.try(:to_date)

      calendar = provided_service_option.calendar
      new_eta = calendar.closing_time_on_date(new_eta) if calendar.present? && old_eta == calendar.closing_time_on_date(old_eta)
      revise_eta!(new_eta, current_time, "Automatic ETA computation", nil, extension_flag, extended_day)
    end
  end

  def build_or_fetch_transport_order_extension(attrs)
    if transport_order_extension.present?
      transport_order_extension.assign_attributes(attrs)
      transport_order_extension
    else
      self.build_transport_order_extension(attrs)
    end
  end

  def display_delivered_through
    transport_order_extension.try(:delivered_through).presence || DEFAULT_DELIVERED_THROUGH
  end

  def display_pickedup_through
    transport_order_extension.try(:pickedup_through)
  end

  def create_or_update_transport_order_extension!(attrs)
    toe = build_or_fetch_transport_order_extension(attrs)
    toe.save!
  end

  def update_chargeable_transport_order_extension_market_vehicle(attrs={})
    begin
      TransportOrder.transaction do
        create_or_update_transport_order_extension!(attrs)
        chargeable = self.is_a?(TripOrder) ? self.manifest : self
        chargeable.create_general_event({description: "Market/Spot vehicle is #{market_vehicle? ? "enabled" : "disabled"}"}, Event::GENERAL)
        true
      end
    rescue Exception => e
      errors.clear
      errors.add(:base, e.message)
      false
    end
  end

  def get_origin_city_state
    "#{self.consignor_city}" + ", " + "#{self.consignor_state}"
  end

  def get_destination_city_state
    "#{self.consignee_city}" + ", " + "#{self.consignee_state}"
  end

  def service_option_id
    provided_service_option.try(:service_option_id)
  end

  def origin_state
    consignor_state
  end

  def cancel_driver_tracking_status_record!
    return unless self.respond_to?(:driver_tracking_statuses)
    self.driver_tracking_statuses.map(&:close!)
  end

  def yet_to_dispatch?
    STATUS_SEQUENCE_ARRAY.include?(state) &&
      STATUS_SEQUENCE_ARRAY.index(state) < STATUS_SEQUENCE_ARRAY.index(DISPATCHED)
  end

  def charges_manually_updated?
    charge_line_items.detect(&:manually_updated?).present?
  end

  def create_general_event(attrs, event_type=Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => attrs[:creator_id] || current_user_id.presence,
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :reported_by => attrs[:reported_by],
                        :location_type => attrs[:location_type].presence,
                        :event_location => attrs[:event_location],
                        :event_location_facility_id => attrs[:event_location_facility_id],
                        :description => attrs[:description])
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

  def delivered_without_damage_and_shortage?
    if delivered?
      hash = number_of_damaged_and_short_packages
      hash[:damaged] == 0 && hash[:short] == 0
    else
      false
    end
  end

#  def payment_tids
#    invoice_from_facility&.payment_tids
#  end

  def get_payment_payor(current_company)
    payor = self.shipper
    payor = self.mediator if self.mediator_id.present? &&
                                   [self.mediator_id, self.service_provider_id].include?(current_company.id)
    return payor
  end

  def get_payment_payee(current_company)
    payee = self.service_provider
    payee = self.mediator if self.mediator_id.present? &&
                                        [self.shipper_id].include?(current_company.id)
    return payee
  end

  def get_receipt_payor(current_company)
    payor = self.shipper
    payor = self.mediator if self.mediator_id.present? &&
                                      [self.service_provider_id].include?(current_company.id)
    return payor
  end

  def get_receipt_payee(current_company)
    payee = self.service_provider
    payee = self.mediator if self.mediator_id.present? &&
                                      [self.mediator_id].include?(current_company.id)
   return payee
  end

  def valid_payee_payment_account_number(account_number)
    service_provider&.active_payee_payment_accounts&.where(account_number: account_number).first.presence ||
      PaymentAccount.where(active: true, can_receive_into: true, account_number: account_number).where(payment_account_entity_type: "Facility", payment_account_entity_id: service_provider&.facility_ids).first
  end

  def valid_payor_payment_account_number(account_number)
    shipper&.active_payor_payment_accounts&.where(account_number: account_number).first.presence ||
      PaymentAccount.where(active: true, can_pay_from: true, account_number: account_number).where(payment_account_entity_type: "Facility", payment_account_entity_id: shipper&.facility_ids).first
  end
  
  def payee_payment_accounts(current_user=nil)
    @payment_accounts =[]
    @payment_accounts.push(service_provider&.active_payee_payment_accounts&.map{|pa| ["#{service_provider&.name} (#{pa.display_payment_account})" , pa.id ] } )

    current_user&.employed_by_id == service_provider.id ?
                      @payment_accounts.push(current_user&.facility&.active_payee_payment_accounts&.map{|pa| ["#{pa&.payment_account_entity&.name} (#{pa.display_payment_account})" , pa.id ] } ) :
                      @payment_accounts.push(serving_facility_at_origin&.active_payee_payment_accounts&.map{|pa| ["#{pa&.payment_account_entity&.name} (#{pa.display_payment_account})" , pa.id ] } )

    @payment_accounts.push(driver1&.active_payee_payment_accounts&.map{|pa| ["#{driver1&.name}-#{driver1&.mobile_number} (#{pa.display_payment_account})", pa.id ] } )
    @payment_accounts.flatten!(1)
    @payment_accounts.compact!
    @payment_accounts.size > 1 ? @payment_accounts.unshift(['Select Payment Account', 0]) : @payment_accounts
  end

  def payor_payment_accounts(current_user = nil)
    @payor_payment_accounts = []
    @payor_payment_accounts.push(shipper.active_payor_payment_accounts&.map{|pa| ["#{shipper&.name} (#{pa.display_payment_account})", pa.id ] })
    @payor_payment_accounts.push(current_user&.facility&.active_payor_payment_accounts&.map{|pa| ["#{pa&.payment_account_entity&.name} (#{pa.display_payment_account})" , pa.id ] } ) if current_user&.employed_by_id == shipper.id
    @payor_payment_accounts.flatten!(1)
    @payor_payment_accounts.compact!
    @payor_payment_accounts.size > 1 ? @payor_payment_accounts.unshift(['Select Payment Account', 0]) : @payor_payment_accounts
  end

  def charges_summary_array(company)
    company_is_sp =  company == service_provider
    mediator_present = mediator_id.present? && mediator_id == company.id
    charges_summary_array = []
    currency_code = company.shipx_customer.currency_code
    charges_summary_array.push(["Advance Hire (#{advance_hire_percentage.to_f}%):  #{currency_code} ", advance_hire_amount.to_f]) if advance_hire_amount.present?
    charges_summary_array.push(["insert_row_line"])
    charges_summary_array.push(["Charges:  #{currency_code} " , total_invoice_amount.to_f])
    charges_summary_array.push(["Tax Amount:  #{currency_code} " , service_tax.to_f])    
    charges_summary_array.push([company_is_sp ? "Total Receivable:  #{currency_code} " : "Total Payable:  #{currency_code} " , total_charge.to_f])
    charges_summary_array.push(["insert_row_line"])   
    charges_summary_array.push(["TDS Paid (#{total_tds_paid_percentage}%):  #{currency_code} " , total_tds_paid.to_f ])
    
    if company_is_sp
      receivable = mediator_present ? total_mediator_receipts : total_service_provider_receipts
      receipts_balance = mediator_present ? mediator_receipts_balance : service_provider_receipts_balance 
      charges_summary_array.push(["Total Receipt (w/o TDS):  #{currency_code} ", total_advance_paid_without_tds.to_f])
      charges_summary_array.push(["Total Receipt:  #{currency_code} " , receivable.to_f ])
      charges_summary_array.push(["insert_row_line"])
      charges_summary_array.push(["Balance Receivable:  #{currency_code} " , receipts_balance.to_f]) 
    else
      payable = mediator_present ? total_mediator_payments : total_shipper_payments 
      payable_balance = mediator_present ? mediator_payments_balance : shipper_payments_balance
      charges_summary_array.push(["Total Payment (w/o TDS):  #{currency_code} ", total_advance_paid_without_tds.to_f])      
      charges_summary_array.push(["Total Payment:  #{currency_code} ", payable.to_f])
      charges_summary_array.push(["insert_row_line"])
      charges_summary_array.push(["Balance Payable:  #{currency_code} ", payable_balance.to_f])
    end
    charges_summary_array
  end
    

  def ledgers(current_company)
    return @ledgers if @ledgers.present?
    @ledgers = []
    unless service_provider == current_company #current_company should not have ledgers but extra cautious
      @ledgers.push(service_provider.active_ledgers(current_company)&.map{|l| ["#{service_provider&.name} (#{l.ledger_name})", l.id, l.current_balance] })
      @ledgers.push(serving_facility_at_origin&.active_ledgers(current_company)&.map{|l| ["#{serving_facility_at_origin&.name} (#{l.ledger_name})", l.id, l.current_balance] } ) if serving_facility_at_origin.present?
      @ledgers.push(driver1&.active_ledgers(current_company)&.map{|l| ["#{driver1&.name}-#{driver1&.mobile_number} (#{l.ledger_name})", l.id, l.current_balance] } ) if driver1.present?
    end
    @ledgers.push(shipper.active_ledgers(current_company)&.map{|l| ["#{shipper&.name} (#{l.ledger_name})", l.id, l.current_balance] }) unless shipper == current_company # Once again
    @ledgers.push(mediator.active_ledgers(current_company)&.map{|l| ["#{mediator&.name} (#{l.ledger_name})", l.id, l.current_balance] }) if mediator_id.present?  && ([shipper, service_provider].include?(current_company))
    @ledgers.flatten(1).compact
  end

  def special_services
    display_special_service_lines.map(&:special_service)
  end

  def special_service_names
    special_services.compact.map(&:name)
  end

  def display_special_service_lines
    special_service_lines
  end

  def update_service(attrs)
    begin
      TransportOrder.transaction do
        if attrs[:provided_service_option_id].present?
          raise ShipxException.new("Cannot change service for consignment", self) unless edit_charge? && secondary_edit_charge?
        end  
        ss_attrs = attrs[:special_service_lines_attributes]
        attrs = updatable_service_attrs(attrs) if self.is_a?(Lr)
        update_lr_number = (number == Lr::UNASSIGNED && !ProvidedServiceOption.find_by_id(attrs[:provided_service_option_id]).provided_service.outsourced?)
        self.update_attributes!(attrs)
        if outsourced_from_lr.present?
          primary_provided_service_option_id = outsourced_from_lr.service_provider.provided_service_options.where(is_disabled: false).detect{ |pso| pso.service_option_id == provided_service_option&.service_option_id }.try(:id)
          raise ShipxException.new("Primary BA is not subscribed for #{provided_service_option&.name} service", self) if primary_provided_service_option_id.blank?
          outsourced_from_lr.update_attributes!(provided_service_option_id: primary_provided_service_option_id)
        end

        if secondary_transport_order.present? && !outsourced_to_shipx_customer?
          secondary_provided_service_option_id = secondary_transport_order.service_provider.provided_service_options.where(is_disabled: false).detect{ |pso| pso.service_option_id == provided_service_option&.service_option_id }.try(:id)
          raise ShipxException.new("Secondary BA is not subscribed for #{provided_service_option&.name} service", self) if secondary_provided_service_option_id.blank?
          secondary_transport_order.update_attributes!(provided_service_option_id: secondary_provided_service_option_id)
        end

        if self.respond_to?(:requestable) && self.requestable.is_a?(Lr)
          req_provided_service_option_id = requestable.service_provider.provided_service_options.where(is_disabled: false).detect{ |pso| pso.service_option_id == provided_service_option&.service_option_id }.try(:id)
          raise ShipxException.new("Requestable BA is not subscribed for #{provided_service_option&.name} service", self) if req_provided_service_option_id.blank?
          requestable.update_attributes!(provided_service_option_id: req_provided_service_option_id)

          outsourced_from_lr = requestable.outsourced_from_lr
          if outsourced_from_lr.present?
            primary_provided_service_option_id = outsourced_from_lr.service_provider.provided_service_options.where(is_disabled: false).detect{ |pso| pso.service_option_id == provided_service_option&.service_option_id }.try(:id)
            raise ShipxException.new("Primary BA is not subscribed for #{provided_service_option&.name} service", self) if primary_provided_service_option_id.blank?
            outsourced_from_lr.update_attributes!(provided_service_option_id: primary_provided_service_option_id)
          end
        end

        #display_special_service_lines.where("special_service_id not in (select id from special_services where service_id = ?) ", service_id).delete_all
        ss_ids = SpecialService.where(service_id: service_id).select(:id).map(&:id)
        display_special_service_lines.reject { |ssl| ss_ids.include?(ssl.special_service_id) }.map(&:destroy)

        compute_rate_offline
        assign_service_lane_offline

        if outsourced_from_lr.present?
          outsourced_from_lr.compute_rate_offline
          outsourced_from_lr.assign_service_lane_offline
        end

        if secondary_transport_order.present?
          secondary_transport_order.compute_rate_offline
          secondary_transport_order.assign_service_lane_offline
        end
        @extn_attr_hash = nil
        self.update_attributes!({number: nil, should_generate_lr_number: 'true', extn_attrs: nil}) if update_lr_number
        true
      end
    rescue Exception => e
      errors.clear
      errors.add(:base, e.message)
      false
    end
  end

  def secondary_edit_charge?
    secondary_transport_order.blank? || secondary_transport_order&.edit_charge?
  end

  def remove_cod_and_update(attrs)
    TransportOrder.shipx_transaction do
    return false if attrs[:remove_cod] == "false" || !is_cod?
    display_special_service_lines.select { | ssl | ssl.special_service.name.strip == "COD" }.map(&:destroy)
    compute_rate_offline
    desc = attrs[:notes]
    create_general_event({description: "COD Removed. (#{desc})"})
    end
  end

  def set_foc_while_creating
    self.automatic_charge_computation_not_required!
  end

  def change_payment_mode!(to_payment_mode, _reason_code, _reason_notes, current_user=nil)
    self.errors.add(:payment_mode, "cannot be changed to #{to_payment_mode} in current status" ) unless can_change_payment_mode?(to_payment_mode, current_user)
    self.errors.add(:payment_mode, ' is same as old payment mode') if to_payment_mode == self.payment_mode
    self.errors.add(:payment_mode, "cannot be changed to #{to_payment_mode}. #{self.invoice_id} Invoice is in submitted status" ) if self.invoice.present? && self.invoice.submitted?
    return if self.errors.present?
    Lr.transaction do
      create_payment_mode_modified_event(_reason_code, _reason_notes, to_payment_mode)
      case to_payment_mode 
      when FOC
        mark_foc!
      else
        self.payment_mode = to_payment_mode
        self.invoice.destroy if self.invoice.present? && self.invoice.editable? && self.invoice.transport_orders.size == 1
        self.invoice_id = nil
        mark_as_rated!
        self.save!
      end
    end
  end

  def can_change_payment_mode?(to_payment_mode=nil, current_user=nil)
    return current_user&.has_privilege?(:can_mark_rateable) if payment_mode_was == FOC && !self.delivered?
    return false if (to_payment_mode == PREPAID || payment_mode_was == PREPAID) && ![CREATED,PICKUP_RECORDED].include?(self.state)
    return false if (to_payment_mode == TO_PAY || payment_mode_was == TO_PAY) && self.delivered?
    return false unless edit_charge?
    !closed? || (delivered? && current_user.present? && current_user.has_privilege?(:trouble_shooter_privilege))
  end

  ### deprecated. Should delete after custom code is corrected
  def mark_as_foc!(_payment_mode=nil, skip_validation=false,current_user=nil)
    self.errors.add(:payment_mode, "cannot be changed to #{_payment_mode} in current state" ) unless skip_validation || can_change_payment_mode?(_payment_mode,current_user)
    return if self.errors.present?
    Lr.transaction do
      self.payment_mode = FOC
      mark_as_not_rated!
    end
  end

  def mark_foc!
    Lr.transaction do
      self.payment_mode = FOC
      mark_as_not_rated!
    end
  end

  def mark_as_not_rated!
    Lr.transaction do
      self.automatic_charge_computation_not_required!
      self.contract_id = nil
      self.rating_rule_id = nil
      self.invoice_id = nil
      self.charge_line_items.map(&:destroy)
      self.total_charge = 0.0
      self.save!
    end
  end

  def mark_as_rated!
    Lr.transaction do
      is_rateable_already = automatic_charge_computation_required?
      self.automatic_charge_computation_required!
      if  market_vehicle?
        self.compute_rate_offline
      elsif is_rateable_already
        if SidekiqWorker.is_worker_active?(ComputeRateOfflineWorker)
          Rails.logger.info("--transportorder-ComputeRateOfflineWorker---")
          ComputeRateOfflineWorker.perform_async(self.id)
          Rails.logger.info("transportorder---compute_rate_offline---")
        else
          self.send_later(:compute_rate_offline)
        end      
      else
        if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
          Rails.logger.info("transportorder---DeleteRecomputeChargesWorker---")
          DeleteRecomputeChargesWorker.perform_in(10.seconds, self.class.name, self.id)
          Rails.logger.info("transportorder---delete_and_recompute_charges---")
        else
          self.send_later(:delete_and_recompute_charges)
        end
      end
    end
  end

  def record_close_for_associates(attrs=nil)
    raise ShipxException.new("Please enter closing type", self) if attrs.blank?
    raise ShipxException.new("Invoice is already Submitted", self) if (self.is_a?(Lr) && invoice&.status == "submitted")
    TransportOrder.transaction do
      top_lrs = [outsourced_from_lr, secondary_transport_order, last_mile_parent_lr, from_challan]
      top_lrs += child_lrs if child_lrs.present? 
      top_lrs.compact.uniq.each do |_to|
        if !_to.closed? || (_to.closed? && _to.split?) || (_to.closed? && _to.outsourced?)
          reason = Lr.reason_for_canceling_list(_to.shipx_customer_id).detect{|_rec| _rec.first.try(:downcase) == attrs[ "transport_order_extension_attributes"]["reason_for_canceling_text"].to_s.try(:downcase)}
          _to.update_attributes!(:state => attrs['close_type'], :current_location_facility_id => nil, :is_closed => true, :reason_for_canceling => reason.try(:last),
                                 :reason_for_canceling_additional_text => attrs['reason_for_canceling_additional_text'])
          _to.create_or_update_transport_order_extension!(:reason_for_canceling_text => attrs[ "transport_order_extension_attributes"].try(:[], "reason_for_canceling_text"))
          _to.record_appropriate_close_event!(attrs['close_type'], attrs['occurred_at'], attrs['reason_for_canceling_additional_text'])
          _to.cancel_driver_tracking_status_record!
          _to.mark_as_not_rated! if _to.automatic_charge_computation_required? && (attrs['close_type'] == CANCELED || !keep_lgd_ugd_as_rated)
          if _to.request.present? && _to.request.consignments_created? && _to.request.all_lrs_delivered_or_canceled?
            _to.request.cancel_procurement_request
          end
        end
      end
    end
  end

  def is_closed
    CLOSED_STATUSES.include?(self.state)
  end

  def build_creation_event
    self.events.build(:creator_id => self.creator.try(:id),
                      :updater_id => self.creator.try(:id),
                      :description => creation_event_message,
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::CREATED).try(:id),
                      :occurred_at => create_event_occured_at)
  end

  def create_event_occured_at
    return Time.current if self.ready_for_pickup_at.nil? || self.ready_for_pickup_at > Time.current
      self.ready_for_pickup_at 
  end

  def lr_count
    1 # default
  end

  def additional_stops
    0
  end

  def master_lr
    self
  end

  def can_edit_ba?
    requestable.present? && ((requestable.is_a?(Manifest) && !requestable.outsourced_delivery?) || requestable.is_a?(Lr) || requestable.is_a?(Quote)) &&
                                                          ([attached_vehicle_id, attached_vehicle_order_id].compact.blank?) &&
                                                          (dispatched? || delivered? ) && edit_charge?
  end

  def update_service_provider(sp_id)
    begin
      response   = self.try(&:response)
      new_sp     = shipper.vendors.find_by_id(sp_id)
      raise ShipxException.new("Invalid Challan", self) if response.blank?
      raise ShipxException.new("Invoice Already Submitted", self) if self.try(:invoice).try(:submitted?)
      raise ShipxException.new("Invalid BA Details", self) if new_sp.blank?
      update_service_provider!(new_sp, response)
      true
    rescue Exception => e
      errors.clear
      errors.add(:base, e.message)
      false
    end
  end

  def update_service_provider!(new_sp, response)
    Challan.transaction do
      old_sp     = self.service_provider
  
      new_pso      = new_sp.provided_service_options.where(service_option_id: provided_service_option.service_option_id).first
      new_pickup_branch_id, new_delivery_branch_id = request.present? ? request.serving_facilities_for(new_sp, nil) : [new_sp.primary_facility_id, new_sp.primary_facility_id]
      new_facility = Facility.find_by_id(new_pickup_branch_id)
  
      fleet_owner = nil
      fleet_owner_contact = nil 
      
      if self.is_a?(Challan)
        fleet_owner_contact = new_facility.try(:contact_details, '/')
        fleet_owner         = new_sp.try(&:name)
      end
  
      TransportOrder.transaction do
        response.update_attributes!(service_provider_id: new_sp.id, provided_service_option_id: new_pso.id, contract_id: nil, rating_rule_id: nil, serving_facility_id: new_pickup_branch_id, delivery_facility_id: new_delivery_branch_id)
        self.update_attributes!(service_provider_id: new_sp.id, provided_service_option_id: new_pso.id, serving_facility_at_origin_id: new_facility.try(:id), serving_facility_at_destination_id: new_facility.try(:id), fleet_owner_contact: fleet_owner_contact,  fleet_owner: fleet_owner, invoice_id: nil, contract_id: nil, rating_rule_id: nil, total_charge: 0.0)
        self.revenue_contributers.to_a.flatten.compact.uniq.map{|cr| cr.update_attributes!(cost_service_provider_id: new_sp.id)}
        self.create_ba_change_event(old_sp.name, new_sp.name) if old_sp.id != new_sp.id
        response.charge_line_items.map(&:destroy)
        if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
          Rails.logger.info("transportorder---DeleteRecomputeChargesWorker---")
          DeleteRecomputeChargesWorker.perform_in(10.seconds, self.class.name, self.id)
          Rails.logger.info("transportorder---delete_and_recompute_charges---")
        else
          self.send_later(:delete_and_recompute_charges)
        end
        #test case 1 
        if self.is_a?(Lr)
          if SidekiqWorker.is_worker_active?(AssignServiceLaneWorker)
            Rails.logger.info("TransportOrder---update_service_provider!---AssignServiceLaneWorker---")
            AssignServiceWorker.perform_in(20.seconds, self.id)
          else
            Rails.logger.info("TransportOrder---update_service_provider!---DelayedJob---")
            self.send_later(:assign_service_lane)
          end
        end
      end
    end
    true
  end

  def can_edit_vehicle_number?
    attached_vehicle_order_id.blank? && (attached_vehicle_id.blank? || attached_vehicle.try(:contract_id).blank?) && edit_charge?
  end

  def gps_device_display_name
  end

  def gps_device
  end

  def update_vehicle_number(v_no, new_truck_category_id, new_driver1_id, new_driver2_id = nil)
    Challan.shipx_transaction do
      v_no = Vehicle.sanitize(v_no)
      new_vehicle = find_or_create_vehicle(v_no, true) unless  v_no.present? && v_no.match(Vehicle::VEHICLE_NUMBER_FORMAT).blank?
      raise ShipxException.new("Invalid Vehicle Number", self) if v_no.blank? || new_vehicle.nil?
      raise ShipxException.new("Invalid Driver Number", self) if !new_driver1_id.present?
      update_vehicle_number!(new_vehicle, new_truck_category_id, new_driver1_id, new_driver2_id)
    end
  end

  def update_vehicle_number!(new_vehicle, new_truck_category_id, new_driver1_id, new_driver2_id = nil)
    old_vehicle_no = self.vehicle_number
    old_truck_category = self.truck_category.try(:name)
    old_driver1_no = self.driver1.try(:mobile_number)
    old_driver2_no = self.driver2.try(:mobile_number)
    driver_changed = false

    Challan.transaction do
      if self.is_a?(Challan)
        if new_vehicle.id != self.vehicle_id
          self.vehicle.record_availability!(status: VehicleAvailability::AVAILABLE) if self.vehicle.try(:vehicle_availability).present?
          new_vehicle.update_attributes!(:owners_name => fleet_owner)
          self.vehicle = new_vehicle
          self.attached_vehicle_id = nil if self.attached_vehicle_id.present?
          # Update availability
          new_vehicle.record_availability!(status: VehicleAvailability::BOOKED) if new_vehicle.try(:vehicle_availability).present?
          add_attached_vehicle_id(new_vehicle)
          flag = true
        end
        if new_truck_category_id.present? && new_truck_category_id != self.truck_category_id
          self.truck_category_id = new_truck_category_id
        end
        if self.driver1_id != new_driver1_id
          driver_tracking_statuses.map(&:destroy)
          driver_changed = true
          self.driver1_id = new_driver1_id
        end
        if (new_driver2_id.present? && self.driver2_id != new_driver2_id) || (self.driver2_id.present? && self.driver2_id != new_driver2_id)
          self.driver2_id = new_driver2_id
        end
        # flag = self.truck_category_id_changed?  
        flag = flag || self.truck_category_id_changed?
        self.save!
        self.compute_rate_offline if flag.present?
        if driver_changed
          reload
          create_driver_tracking_status_record!
	      end
      else
        self.vehicle_id = new_vehicle.id
        self.driver1_id = new_driver1_id
        self.driver2_id = new_driver2_id if new_driver2_id.present?
        self.save!
      end
      case self.requestable
      when Manifest
        if flag.present?
          requestable.update_attributes!(vehicle_number: new_vehicle.registration_number, truck_category_id: new_truck_category_id)
          requestable.procurement_request.update_attributes!(truck_category_id: truck_category_id.to_i) if requestable.procurement_request.present?
          if requestable.trip_order.present?
            requestable.trip_order.update_attributes!(truck_category_id: truck_category_id.to_i)
            requestable.trip_order.compute_rate_offline
          end
          requestable.update_vehicle_number_for_ftl_lrs(new_vehicle.id, new_truck_category_id)
        else
          requestable.update_attributes!(vehicle_number: new_vehicle.registration_number)
          requestable.update_vehicle_number_for_ftl_lrs(new_vehicle.id)
        end
      when TransportOrder
        if flag.present?
          requestable.update_attributes!(vehicle_id: new_vehicle.id, truck_category_id: new_truck_category_id)
          requestable.procurement_request.update_attributes!(truck_category_id: truck_category_id.to_i) if requestable.procurement_request.present?
        else
          requestable.update_attributes!(vehicle_id: new_vehicle.id)
        end
      when Quote
        requestable.update_attributes!(truck_category_id: new_truck_category_id) if flag.present?
        if requestable_for_billing.is_a?(Manifest)
          if flag.present?
            requestable_for_billing.update_attributes!(vehicle_number: new_vehicle.registration_number, truck_category_id: new_truck_category_id)
            if requestable_for_billing.trip_order.present?
              requestable_for_billing.trip_order.update_attributes!(truck_category_id: truck_category_id.to_i)
              requestable_for_billing.trip_order.compute_rate_offline
            end
            requestable_for_billing.update_vehicle_number_for_ftl_lrs(new_vehicle.id, new_truck_category_id)
          else
            requestable_for_billing.update_attributes!(vehicle_number: new_vehicle.registration_number)
            requestable_for_billing.update_vehicle_number_for_ftl_lrs(new_vehicle.id)
          end
        elsif requestable_for_billing.is_a?(TransportOrder)
          flag.present? ? requestable_for_billing.update_attributes!(vehicle_id: new_vehicle.id, truck_category_id: new_truck_category_id) : requestable_for_billing.update_attributes!(vehicle_id: new_vehicle.id)
        elsif requestable_for_billing.blank?
          flag.present? ? requestable.lrs.map{|lr| lr.update_attributes!(vehicle_id: new_vehicle.id, truck_category_id: new_truck_category_id) } : requestable.lrs.map{|lr| lr.update_attributes!(vehicle_id: new_vehicle.id)}
        end
      end

      desc = ""
      desc += " Vehicle# changed from #{old_vehicle_no} to #{vehicle.registration_number}. " if old_vehicle_no != vehicle.registration_number
      desc += " Truck Category changed from #{old_truck_category} to #{truck_category.try(:name)}. " if flag.present?
      desc += " Driver1# changed from #{old_driver1_no} to #{driver1.try(:mobile_number)}. " if old_driver1_no != driver1.try(:mobile_number)
      desc += " Driver2# changed from #{old_driver2_no || "-"} to #{driver2.try(:mobile_number)}. " if driver2_id.present? && old_driver2_no != self.driver2.try(:mobile_number)

      create_general_event({description: "Vehicle info updated. #{desc}"}) if !desc.blank?
    end
  end

  def record_pod_event!(facility, user_id=nil, event_time=Time.now, description=nil, event_type=nil, from_mobile_view=false, attrs={})
    event_type = Event::POD_COPY_RECEIVED if event_type.blank?
    emr = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type)
    facility = facility.presence || User.find_by_id(user_id).try(:facility) ||
                 consignee_address.presence || serving_facility_at_destination.presence ||
                 service_provider.primary_facility

    return false if (emr.blank? || pod_event_already_recorded?(event_type, event_time)) && !from_mobile_view

    if event_type != Event::EPOD_COPY_RECEIVED && self.is_a?(Lr) && self.can_record_pod?
      if SidekiqWorker.is_worker_active?(UpdatePodRecordStatusWorker)
        Rails.logger.info("TransportOrder---record_pod_event!---UpdatePodRecordStatusWorker---")
        UpdatePodRecordStatusWorker.perform_in(
          20.seconds,
          self.class.name,
          self.id,
          user_id,
          emr.id
        )
      else
        Rails.logger.info("TransportOrder---record_pod_event!---DelayedJob---")
        self.send_later(:update_pod_record_status, user_id, emr)
      end
    end
    
    Lr.transaction do
      description = "POD Copy Received" if description.blank?
      attrs[:location_type] = 'event_facility'
      attrs[:event_location_facility_id] = facility.try(:id)
      attrs[:event_location] = facility.try(:name)
      self.events.create!(:creator_id => attrs[:creator_id].presence || user_id,
                          :event_master_record_id => emr.try(:id),
                          :reported_by => attrs[:reported_by].presence,
                          :occurred_at => event_time,
                          :location_type => attrs[:location_type].presence,
                          :event_location_facility_id => attrs[:event_location_facility_id].presence,
                          :event_location => attrs[:event_location].presence,
                          :description => description)
      #self.generate_invoice_offline
      #manifests.map(&:generate_invoices_offline) if self.respond_to?(:manifests)
      _attach = attachments.where(document_type: Attachment::EPOD_DOCUMENT_TYPE).last
      if _attach.present? && events.where(event_type: Event::EPOD_COPY_VERIFIED).blank?
        _attach.is_verified? ? create_general_event(attrs, Event::EPOD_COPY_VERIFIED) : _attach.verify_document
      end
      update_extn_attr_offline(refresh=true)
      true
      
    end
    
  end

  def pod_event_already_recorded?(event_type, event_time = Time.now)
    (event_type == Event::POD_COPY_RECEIVED && pod_received_less_than_one_hour_back?(event_time)) || (event_type == Event::EPOD_COPY_RECEIVED && epod_received_less_than_one_hour_back?(event_time)) || (event_type == Event::EPOD_COPY_VERIFIED && epod_verified?) ||
      (event_type == Event::POD_COPY_RECEIVED_FOR_INVOICING && pod_for_invoicing_received?) || (event_type == Event::POD_DISPATCH_TO_COMMERCIAL && pod_dispatched?)
  end

  def record_received_by_consignee_event!(facility, user_id=nil, event_time=Time.now, description=nil)
    emr = EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::RECEIVED_BY_CONSIGNEE)
    facility = facility.presence || User.find_by_id(user_id).try(:facility) ||
                 consignee_address.presence || serving_facility_at_destination.presence ||
                 service_provider.primary_facility

    return false if emr.blank? || received_by_consignee_event_already_recorded?
    Lr.transaction do
      description = "Received by consignee" if description.blank?
      self.events.create!(:creator_id => user_id,
                          :event_master_record_id => emr.try(:id),
                          :occurred_at => event_time,
                          :location_type => 'event_facility',
                          :event_location_facility_id => facility.try(:id),
                          :event_location => facility.try(:name),
                          :description => description)
      true
    end
  end

  def received_by_consignee_event_already_recorded?
    received_by_consignee?
  end

  def propagate_pod_event!(facility, user_id=nil, event_time=Time.now, description=nil, event_type=nil)
    Lr.transaction do
      pod_propagatable_documents.map do |chained|
        if chained.respond_to?(:record_pod_event!)
          if SidekiqWorker.is_worker_active?(RecordPodEventWorker)
            Rails.logger.info("TransportOrder---propagate_pod_event!---RecordPodEventWorker---")
            return Rails.logger.warn("RecordPodEvent: skip — chained is nil")  unless chained
            return Rails.logger.warn("RecordPodEvent: skip — facility is nil") unless facility
            RecordPodEventWorker.perform_in(
              20.seconds,
              chained&.id,
              chained&.class.name,
              facility&.id,
              facility&.class.name,
              user_id,
              description,
              event_type
            )
          else
            Rails.logger.info("TransportOrder---propagate_pod_event!---DelayedJob---")
            chained.send_later(:record_pod_event!, facility, user_id, event_time, description, event_type)
          end
        end        
      end
      self.generate_invoice_offline
      manifests.map(&:generate_invoices_offline) if self.respond_to?(:manifests)
      true
    end
  end

  def propogate_received_by_consignee_event!(facility, user_id=nil, event_time=Time.now, description=nil)
    Lr.transaction do 
      pod_propagatable_documents.map do |chained|
        if chained.respond_to?(:record_received_by_consignee_event!)
          if SidekiqWorker.is_worker_active?(RecordReceivedByConsigneeEventWorker)
            Rails.logger.info("TransportOrder---propogate_received_by_consignee_event!---RecordReceivedByConsigneeEventWorker---")
            RecordReceivedByConsigneeEventWorker.perform_async(
              chained.id,
              chained.class.name,
              facility.id,
              facility.class.name,
              user_id,
              event_time,
              description
            )
          else
            Rails.logger.info("TransportOrder---propogate_received_by_consignee_event!---DelayedJob---")
            chained.send_later(:record_received_by_consignee_event!, facility, user_id, event_time, description)
          end
        end
      end
      self.generate_invoice_offline
      manifests.map(&:generate_invoices_offline) if self.respond_to?(:manifests)
      true
    end
  end

  def pod_propagatable_documents
    []
  end

  def get_alternate_vendors(auto_complete_text=nil)
    self.shipper.valid_vendors_for_procure(self.request).where("(companies.name like '#{auto_complete_text}%' OR companies.code like '#{auto_complete_text}%')")
  end

  def create_ba_change_event(old_ba_name, new_ba_name)
    events.create!(creator_id: updater_id,
                   event_type: Event::GENERAL,
                   event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::GENERAL).try(:id),
                   occurred_at: Time.current,
                   description: "BA modified from #{old_ba_name} to #{new_ba_name}")
  end

  def can_edit_dispatch_date?
    flag = (dispatched? || delivered?) && edit_charge?
    flag = flag && (!outsourced? || (outsourced_service_provider.present? && !outsourced_service_provider.shipx_customer?)) if self.is_a?(Lr)
    return flag
  end

  def can_edit_delivery_date?
    flag = delivered? && edit_charge?
    flag = flag && (!outsourced? || !outsourced_service_provider.shipx_customer?) if self.is_a?(Lr)
    return flag
  end

  def update_delivery_date(date)
    TransportOrder.shipx_transaction do

      date_time = Time.parse(date)
      return false if date.blank? || date_time > Time.now || date_time == Time.parse(self.delivered_at.to_s) 
      return false if self.is_a?(Lr) && vehicle_arrived_at_destination_at.present? && Time.parse(date) < vehicle_arrived_at_destination_at
      update_delivery_date!(date_time)
    end
  end

  def update_dispatch_date(date)
    TransportOrder.shipx_transaction do

      date_time = Time.parse(date)
      return false if date.blank? || date_time > Time.now || date_time == Time.parse(self.dispatch_time.to_s)
      update_dispatch_date!(date_time)
    end
  end

  def update_delivery_date!(new_date)
    TransportOrder.transaction do
      new_date = Time.parse(new_date.to_s)
      old_date = self.delivered_at
      return if new_date.blank? || new_date == old_date

      self.update_attributes!(delivered_at: new_date)
      delivery_event = self.events.where(event_type: Event::DELIVERED).last
      delivery_event.update_attributes!(occurred_at: new_date) if delivery_event.present?
      create_general_event({description: "Delivery date modified from #{TranstechHelper.notify_date(old_date)} to #{TranstechHelper.notify_date(new_date)}"}) unless self.is_a?(Challan)

      _tos = [outsourced_from_lr]
      _tos += [outsourced_lr, secondary_transport_order] if self.is_a?(Lr)
      _tos.compact.uniq.each do |_to|
        _to.update_delivery_date!(new_date)
      end
    end
  end

  def requestable_shipper_id
    requestable.shipper_id if requestable.respond_to?(:shipper_id)
  end

  def requestable_shipper_group_id
    if requestable.is_a?(Manifest) && requestable.shipper_ids.present?
      group_id = requestable.try(:lane).try(:company_group_id)
      group_id ||= Company.find_by_id(requestable.shipper_id).try(:company_group_id) if requestable.respond_to?(:shipper_id)
    else
      Company.find_by_id(requestable.shipper_id).try(:company_group_id) if requestable.respond_to?(:shipper_id)
    end
  end

  def update_dispatch_date!(new_date)
    TransportOrder.transaction do
      new_date = Time.parse(new_date.to_s)
      old_date = self.dispatch_date
      return if new_date.blank? || new_date == old_date

      self.is_a?(Lr) ? self.update_attributes!(dispatch_date: new_date, pickup_expected_at: self.send(:pickup_expected_from_dispatch, new_date), extn_attrs: nil)
                       : self.update_attributes!(dispatch_date: new_date, extn_attrs: nil)

      dispatch_event = self.events.where(event_type: Event::DISPATCHED).first
      dispatch_event.update_attributes!(occurred_at: new_date) if dispatch_event.present?
      create_general_event({description: "Dispatch date modified from #{TranstechHelper.notify_date(old_date)} to #{TranstechHelper.notify_date(new_date)}"})
      _tos = [outsourced_from_lr]
      _tos += [outsourced_lr, secondary_transport_order] if self.is_a?(Lr)
     _tos.compact.uniq.each do |_to|
       _to.update_dispatch_date!(new_date)
     end

    end
  end

  def cancel_delivered(attrs={})
    return false if self.attached_vehicle_id.present? && self.respond_to?(:manifests) &&
                    manifests.detect{|m| m.challan.try(:attached_vehicle_id)}.present?
    Lr.shipx_transaction do
      cancel_delivered!(attrs)
    end
  end

  def cancel_delivered!(attrs={})
    Lr.transaction do
      _invoice = invoice
      self.update_attributes!(attrs.merge(state: CANCELED, invoice_id: nil, current_location_facility_id: nil))
      self.send(:record_cancel_event!, _invoice)
      cancel_proc_req_and_responses(self)

      if self.is_a?(Lr)
        if _invoice.present? && _invoice.transport_orders.count == 0
         inv_cancel_attrs = {}
         inv_cancel_attrs[:reason_code_id] = attrs[:reason_for_canceling]
         inv_cancel_attrs[:notes]          = attrs[:reason_for_canceling_additional_text]
         _invoice.cancel!(inv_cancel_attrs)
        end
        payments.select(&:active?).map(&:cancel!)
        delete_pod(self)
        close_manifest_after_delivery(attrs)
        _attrs = attrs.except("reason_for_canceling")
        _attrs["transport_order_extension_attributes"] = (attrs["transport_order_extension_attributes"] || {}).except("id")
        [primary_lr, secondary_transport_order].compact.uniq.map{ |_to|  _to.cancel_delivered!(_attrs) if _to.state != CANCELED }
      end
    end
  end

  def delete_pod(lr)
    pod = lr.try(:pod)
    if pod.present?
      pod.destroy
    end
  end

  def cancel_proc_req_and_responses(requestable,disassociate = nil)
    proc_req = requestable.try(:procurement_request)
    return false if proc_req.blank?
    proc_req.responses.update_all(status: Response::CANCELED)
    proc_req.update_attributes!(status: Request::CANCELED, :reason_for_closing => Request.close_reason_other(proc_req.shipx_customer.try(:id)))
    proc_req.update_attributes!(requestable_id: nil) if disassociate == true
  end

  def close_manifest_after_delivery(attrs)
    return false if manifests.blank?
    manifest_lrs.map(&:destroy)
    manifests.select{|m| m.lrs.size.zero?}.each do |m|
      m.trip_order.try(&:destroy)
      _attrs = attrs.except("reason_for_canceling")
      _attrs["transport_order_extension_attributes"] = (attrs["transport_order_extension_attributes"] || {}).except("id")
      m.challan&.update_attributes!(_attrs.merge(:state => Challan::CANCELED, attached_vehicle_id: nil))
      cancel_proc_req_and_responses(m); m.update_attributes!({status: 'closed', trip_order_id: nil})
    end
  end

  def deliverable_by?(company)
    return false unless company.present?
    service_provider_id == company.id ||
      (self.respond_to?(:delivery_ba) && delivery_ba.try(:id) == company.id) ||
      ((outsourced_from_lr_id.present? || (self.is_a?(Challan) && self.requestable.present? && self.requestable.is_a?(Lr))) && shipper_id == company.id && !ShipxCustomer.shipx_customer?(service_provider_id) ) ||
      (consignee_company_id == company.id)
  end

  def pickable_by(company)
    return false unless company.present?
    service_provider_id == company.id ||
      ((outsourced_from_lr_id.present? || (self.is_a?(Challan) && self.requestable.present? && self.requestable.is_a?(Lr))) && shipper_id == company.id && !ShipxCustomer.shipx_customer?(service_provider_id))
  end

  def sub_rateables
    []
  end

  def destination_facility_category_ids
    [destination_facility_category_id]
  end

  def origin_facility_category_ids
    [origin_facility_category_id]
  end

  def gps_vendor_id
    nil
  end

  def gps_auto_tracking_required?
    nil
  end

  def requestable_for_billing
     requestable
  end

  def pod_transport_orders
    to =  requestable_for_billing
    pod_transport_orders = []
    if to.kind_of?(Lr)
      pod_transport_orders += [to]
    elsif to.kind_of?(Manifest)
      pod_transport_orders += [to]
      pod_transport_orders += [to.lrs].flatten if to.delivery?
    else
      logger.info("Unknown Transport Order Type")
    end
    pod_transport_orders.uniq
  end

  def customer_billables
    return recoverables_for_supp_service_order_bill if self.is_a?(SuppServiceOrderBill)  && self.vendor_bill?
    _requestable = respond_to?(:requestable_for_billing) ? requestable_for_billing : requestable
    return [] unless _requestable.present?
    return [] unless _requestable.is_a?(Lr) || _requestable.is_a?(Manifest)
    tos = []
    if _requestable.is_a?(Lr)
       tos = [_requestable]
    elsif _requestable.is_a?(Manifest) && _requestable&.trip_order.present?
      tos =  [_requestable]
    elsif _requestable.is_a?(Manifest)
      tos = _requestable&.lrs
    end

    tos
  end

  def recoverables_for_supp_service_order_bill
    tos = []
    if self.supplementary_service_order.customer_supplementary_service_order_bill.present?
      tos = [self.supplementary_service_order]
    elsif self.service_order_provided_for.is_a?(Lr)
      tos = [self.service_order_provided_for]
    elsif self.service_order_provided_for.is_a?(Manifest) 
      tos =  self.service_order_provided_for&.lrs 
    end
    tos
  end

  def actual_facility_pair_distance
    return nil unless facility_pair.try(:origin_coordinate_id).present?
    facility_pair.try(:map_distance)
  end

  def reference_number
    invoice_number
  end

  def update_delivery_delay_reason(delay_code)
    TransportOrder.shipx_transaction do
      return unless self.reason_for_delay_code_id.to_s != delay_code
      self.update_attributes!(reason_for_delay_code_id: delay_code)
      create_general_event({description: "Delivery delay reason modified to #{CategoryCode.find(delay_code).try(&:name)}"})

      _tos = [outsourced_from_lr]
      _tos += [outsourced_lr, secondary_transport_order] if self.is_a?(Lr)
      _tos.compact.uniq.each do |_to|
        _to.update_delivery_delay_reason(delay_code)
      end
    end 
  end

  def invoice_group
    invoice_group = contract.try(:invoice_group)
    return invoice_group if invoice_group.blank? || !invoice_group.include?("%")
    invoice_group.gsub(/%[^%]*%/) { |str|
      case str.try(:downcase)
      when "%vehicle%"
        self.is_a?(Lr) ? pickup_vehicle_number : vehicle_number
      when "%driver%"
        driver1_id.present? ? "#{driver_name}-#{driver1_id}" : ""
      else
        str
      end
    }
  end

  def to_pay?
    payment_mode == Lr::TO_PAY
  end

  def foc?
    payment_mode == FOC
  end

  def is_cod?
    @is_cod ||= special_services.detect{|ss| ss.try(:name).try(:strip) == "COD"}.present?
  end

  def chargable_response_id
    response_id
  end

  def chargable_response
    response
  end

  def bill_for_id
    case type
    when "Lr"
      respond_to?(:analytics_lr) && analytics_lr.try(:id) || id
    when "Challan"
      id
    when "TripOrder"
      manifest.try(:challan).try(:id)
    else 
      id
    end
  end

  def contents
    []
  end

  def bill_for_number
    TransportOrder.find_by_id(bill_for_id)&.number
  end

  # for invoice_detail_analytics_api

  def contents_products
    @contents_products ||= contents&.map{|c| c&.product}&.uniq
  end

  def provision_date
    self.try(:provision_details).last.try(:provision_date)
  end

  def contents_products_display_name
    @contents_products_display_name ||= contents_products&.map{|p| p&.display_name}&.uniq&.join(",")
  end

  def contents_products_description
    @contents_products_description ||= contents_products&.map{|p| p&.description}&.uniq&.join(",")
  end
    
  def contents_products_categories
    @contents_products_categories ||= contents_products&.map{|p| p&.product_category}&.compact&.uniq&.map{|cat| cat&.name}&.compact&.uniq&.join(",")
  end

  def sub_type
    return nil
  end

  def invoice_vendor_id
    invoice.try(:vendor_id)
  end

  def invoice_vendor_code
    invoice.try(:vendor_code)
  end

  def invoice_vendor_name
    invoice.try(:vendor_name)
  end

  def invoice_customer_id
    invoice.try(:customer_id)
  end

  def invoice_customer_code
    invoice.try(:customer_code)
  end

  def invoice_customer_name
    invoice.try(:customer_name)
  end

  def invoice_customer
    @invoice_customer ||= invoice.try(:customer) || Company.find_by_id(get_invoice_customer_id)
  end

  def customer_name_for_invoice
  #Above method is used for analytics. This one is used to overwirte customer name for invoice when invoice customer is actually consumer company. We can't use same method as it will be cyclic. :(
    case
    when is_prepaid_lr?
      consignor_company_name == Company.consumer_company&.name ? consignor_name : consignor_company_name
    when is_to_pay_lr?
      consignee_company_name == Company.consumer_company&.name ? consignee_name : consignee_company_name
    end
  end

  def outsourced_to_shipx_customer?
    outsourced_service_provider&.shipx_customer?
  end

  def spot
    market_vehicle? 
  end

  def charge_line_items_json
    return {}.to_json  unless contract_id.present? 
    charge_line_items_json = {}

    charge_line_items.includes(:rating_rule).each do |item|
      rr = item.rating_rule
      cli =  {'description':        item.description,
        'total_charge':       item.total_charge.to_f,
        'units':              item.units.to_f,
        'unit_charge':        item.unit_charge.to_f,
        'unit_measure':       item.unit_measure,
        'fixed_charge':       item.fixed_charge,
        'is_minimum_charge':  item.is_minimum_charge,
        'rating_rule_id':     rr.try(:id),
        'minimum_units':      rr.try(:minimum_units).to_f,
        'currency':           item.currency       }
      charge_line_items_json[cli[:description]] ||= {details: [], size: 0, total_charge: 0} 
      charge_line_items_json[cli[:description]][:details] << cli
      charge_line_items_json[cli[:description]][:size] =  charge_line_items_json[cli[:description]][:size] + 1
      charge_line_items_json[cli[:description]][:total_charge] = charge_line_items_json[cli[:description]][:total_charge].to_f + cli[:total_charge].to_f
      charge_line_items_json[cli[:description]][:total_units] = charge_line_items_json[cli[:description]][:total_units].to_f + cli[:units].to_f
    end
    charge_line_items_json.to_json
  end

  def total_charges
    total_charge.to_f
  end

  def currency
    # Get currency from first line of charge items.
    charge_line_items.try(:[], 0).try('currency')
  end
  
  def invoice_eligible_date
    transport_order_extension.try(:invoice_eligible_date)
  end
    

#  def invoice_eligible_date
#  invoice_eligible_date = created_at
#  case contract.try(:when_to_invoice)
#    when Contract::WHEN_TO_INVOICE_OPTION_CREATED
#      invoice_eligible_date = created_at
#    when Contract::WHEN_TO_INVOICE_OPTION_DISPATCHED
#      invoice_eligble_date = dispatch_date
#    when Contract::WHEN_TO_INVOICE_OPTION_DELIVERED
#      invoice_eligible_date = delivered_at
#    when Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD, Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD_COMMERCIAL
#      invoice_eligible_date = pod_for_invoicing_received_event_occured_at.presence || pod_received_event_occurred_at
#    when Contract::WHEN_TO_INVOICE_OPTION_RECEIVED_BY_CONSIGNEE
#      invoice_eligible_date = tr532.received_by_consignee_event_occurred_at.presence 
#    end
#    invoice_eligible_date
#  end

  def service_category_name
    service.try(:service_category).try(:name)
  end

  def tax_service
    invoice.try(:overridden_service).presence || service
  end

  def invoice_detail_status
    return 'INACTIVE' if canceled?
    automatic_charge_computation_required? ? 'ACTIVE' : 'INACTIVE'
  end

  def last_successful_reconciliation_state
    transport_order_extension.try(:last_successful_reconciliation_state)
  end

  def last_successful_reconciliation_date
    transport_order_extension.try(:last_successful_reconciliation_date)
  end

  def gst_calculation_date
    invoice.try(:invoice_date).presence || invoice_eligible_date.presence || Time.current
  end

  def cgst_percentage
    return 0.0 unless contract.present?
    Gst.tax_based_on(RatingRule::CGST_TAX, invoice.presence || contract, tax_service) ? Gst.cgst(tax_service, gst_calculation_date) : 0.0
  end

  def cgst_amount
    self.charge_line_items.where(description: :cgst_tax).sum(&:total_charge).to_f
  end

  def sgst_percentage
    return 0.0 unless contract.present?
    Gst.tax_based_on(RatingRule::SGST_TAX, invoice.presence || contract, tax_service) ? Gst.sgst(tax_service, gst_calculation_date) : 0.0
  end

  def sgst_amount
    self.charge_line_items.where(description: :sgst_tax).sum(&:total_charge).to_f
  end

  def billed_weight_in_kgs
    if freight_charge_lines.present?
      billed_weights = freight_charge_lines.map do |fcl|
        next unless Request::ROAD_WEIGHT_MEASURES.include?(fcl.unit_measure)
        units = fcl.is_minimum_charge? && fcl.rating_rule&.minimum_units.presence || weight #fcl.units
        TranstechHelper.convert_weight(fcl.unit_measure, units, Lr::KGS)
      end.compact
      billed_weights.present? ? billed_weights.map(&:to_f).sum.to_f : 0.0
    else
      0.0
    end
  end

  def igst_percentage
    return 0.0 unless contract.present?
    Gst.tax_based_on(RatingRule::IGST_TAX, invoice.presence || contract, tax_service) ? Gst.igst(tax_service, gst_calculation_date) : 0.0
  end

  def igst_amount
    self.charge_line_items.where(description: :igst_tax).sum(&:total_charge).to_f
  end

  def utgst_percentage
    return 0.0 unless contract.present?
    Gst.tax_based_on(RatingRule::UTGST_TAX, invoice.presence || contract, tax_service) ? Gst.utgst(tax_service, gst_calculation_date) : 0.0
  end

  def utgst_amount
    self.charge_line_items.where(description: :utgst_tax).sum(&:total_charge).to_f
  end

  def hsn_code
    service.try(:code)
  end

  def hsn_description
    service.try(:description)
  end

  def create_delete_analytics_job_for_invoice_detail
    return unless Rails.application.config.analytics_enabled && shipx_customer.try(:analytics_enabled?)
    AnalyticsJob.create(entity_id: self.id, entity_type: 'TransportOrder', shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::DELETE_OPEN, true_entity_type: 'InvoiceDetail')
  end

  def send_later_analytics_jobs_for_related_models_for_to
    if SidekiqWorker.is_worker_active?(TriggerAnalyticsToWorker)
      Rails.logger.info("transport_order.rb---TriggerAnalyticsWorker---#{self.id}")
      # TriggerAnalyticsToWorker.perform_async(self.id)
      TriggerAnalyticsToWorker.perform_in(2.minute, self.id)
    else
      Rails.logger.info("transport_order.rb---trigger_analytics_jobs_for_related_models_for_lr---")
      self.send_later(:trigger_analytics_jobs_for_related_models_for_to)
    end
  end

  def trigger_analytics_jobs_for_related_models_for_to
    cost_contributers.map(&:trigger_analytics_job)
    revenue_contributers.map(&:trigger_analytics_job)
    true
  end

  def trigger_analytics_job_for_analytics_invoice_detail(force=false)
    return unless Rails.application.config.analytics_enabled && (analytics_invoice_detail.try(:needs_invoice_detail_analytics_trigger?, force))
    analytics_invoice_detail.trigger_invoice_detail_analytics_job
  end

  def analytics_invoice_detail
    self
  end

  def needs_invoice_detail_analytics_trigger?(force=false)
    return false if new_record?
    return false if !Rails.application.config.analytics_enabled || @analytics_invoice_detail_job_triggered || !shipx_customer.try(:analytics_enabled?)
    return true if force
    return false if transport_order_extension.present? && !transport_order_extension.compute_charges_changed? && !transport_order_extension.compute_charges?
    return true if state_changed? || contract_id_changed? || rating_rule_id_changed? || total_charge_changed? || invoice_id.present?
    #return true if transport_order_extension.present? && transport_order_extension.compute_charges_changed?
  end

  def trigger_invoice_detail_analytics_job
    return if  @analytics_invoice_detail_job_triggered
    analytics_jobs.create!(shipx_cust_id: shipx_customer.try(:id), true_entity_type: 'InvoiceDetail', status: AnalyticsJob::OPEN)
    @analytics_invoice_detail_job_triggered = true
  end

  def is_ftl_outsourced?
    self.is_full_load? && self.respond_to?(:outsourced?) && self.outsourced?
  end

  def payment_entity_detail
    "#{self.class&.name}: #{number.presence || id}"
  end 

  def rate_by_adhoc_vehicle(contract)
    return if contract.blank? || vehicle.blank?
    TransportOrder.transaction do
      avo = generate_adhoc_attached_vehicle_order(contract)
      add_to_attached_vehicle_order(nil, attached_vehicle_order_date, avo)
      save!
    end
  end

  def publish_original_eta
    original_eta
  end

  def publish_current_eta
    current_eta
  end

  def truck_category_name
    truck_category.try(:name)
  end

  def original_shipper_name
    shipper_name
  end

  def original_shipper_code
    shipper_code
  end

  def original_shipper_id
    shipper_id
  end

  def gps_distance
    transport_order_extension.try(:gps_distance)
  end

  def internal?
    shipper_id.present? && service_provider_id.present? && shipper_id == service_provider_id
  end

  def indent_reference_number
    nil
  end

  def auto_recompute_eta?
    provided_service.try(:auto_recompute_eta?)
  end

  def is_compute_charge
    transport_order_extension.try(:compute_charges)
  end

  def serving_facility_at_origin_code
    serving_facility_at_origin.try(:code)
  end

  def heaviest_load
    self
  end
  
  def serving_facility_at_destination_code
    serving_facility_at_destination.try(:code)
  end

  def customer_gst_number
    invoice.try(:customer_gst_number)
  end

  def vendor_gst_number
    invoice.try(:vendor_gst_number)
  end

  def when_to_invoice
    contract.try(:when_to_invoice)
  end

  def is_shipper_risk
    if transport_order_extension.present? && transport_order_extension.risk_at.present?
      transport_order_extension.risk_at == Lr::SHIPPER_RISK
    else
      contract.try(:is_shipper_risk)
    end
  end

  def freight_charge_lines
    @freight_charge_lines ||= charge_line_items.includes(:rating_rule).select { |cl| cl.description == RatingRule::FREIGHT_CHARGE }
  end

  def rating_freight_minimum_units
    return 0.0 unless freight_charge_lines.size == 1
    freight_charge_lines.first.rating_rule.try(:minimum_units).to_f
  end

  def rating_freight_minimum_unit_measure
    rating_freight_minimum_units > 0 ? freight_charge_lines.first.unit_measure : ""
  end

  def service_order_id
    nil
  end

  def service_order_number
    nil
  end

  def service_order_provided_for_id
    nil
  end

  def service_order_provided_for_number
    nil
  end

  def service_order_provided_for_type
    nil
  end

  def shipper_code
    shipper.try(:code)
  end

  def closed?
    delivered? || canceled? || is_closed.present?
  end

  def charge_line_unit_rate
    return nil unless freight_charge_lines.size == 1
    freight_charge_lines.first.unit_charge.to_f
  end

  def charge_line_unit_measure
    return nil unless freight_charge_lines.size == 1
    freight_charge_lines.first.unit_measure
  end

  def manage_provision_offline
    Rails.logger.info ("manage_provision_offline :01")
    return close_provision_offline if can_close_provision?
    Rails.logger.info ("manage_provision_offline :02")
    return unless can_manage_provision?
    Rails.logger.info ("manage_provision_offline :03")
    if ExtensionManager.extensions_implemented?(:transport_order_manage_provision, participants)
      Rails.logger.info "Logger 2 -> Provision: Checking manage_provision_offline: #{self.inspect}"
      delay_time = (requestable.present? ? 2 : 1).minutes
      if SidekiqWorker.is_worker_active?(TransportOrderManageProvisionWorker)
        Rails.logger.info("TransportOrder---manage_provision_offline---TransportOrderManageProvisionWorker---")
        TransportOrderManageProvisionWorker.set(queue: 'provision').perform_in(delay_time, self.id)
      else
        Rails.logger.info("TransportOrder---manage_provision_offline---DelayedJob---")
        self.send_later_with_options({queue: 'provision', run_at: delay_time.from_now}, :manage_provision)
      end
      Rails.logger.info "Logger 3 -> Provision: Checking manage_provision_offline: #{self.inspect}"
    end
  end

  #here
  def manage_provision(force=false)
    return unless can_manage_provision?(force)
    Rails.logger.info "Logger 1 -> Provision: Checking if manage_provision: #{self.inspect}"
    ExtensionManager.call_extension(:transport_order_manage_provision, participants, transport_order: self, force: force)
  end

  def can_manage_provision?(force=false)
    Rails.logger.info ("manage_provision_offline :04 #{self&.id}")
    return false if created? || pickup_recorded? || unconfirmed?

    return false if service_provider.present? && service_provider.shipx_customer? && shipper.shipx_customer? #MLL Network
    Rails.logger.info ("manage_provision_offline :05 #{self&.id}")
    @can_manage_provision = (can_custom_manage_provision && contract.present? &&
    shipx_customer.can_create_provision?(force ? Date.today : get_provision_transaction_date) &&
    automatic_charge_computation_required? && !foc? && edit_charge?)
    Rails.logger.info("can_manage_provision fresh evaluation @can_manage_provision: #{@can_manage_provision}, #{self&.id}")
    return @can_manage_provision
    ### Comment Old Code 
    #@can_manage_provision ||= (can_custom_manage_provision && contract.present? &&
    #shipx_customer.can_create_provision?(force ? Date.today : get_provision_transaction_date) && automatic_charge_computation_required? && !foc? && edit_charge?)
    #Rails.logger.info "Logger 3 -> can_manage_provision?: ending conditions with can_manage_provision? date: #{force.inspect}"
  end

  def generate_provision_offline
    return close_provision_offline if can_close_provision?
    return unless can_create_provision?
    if ExtensionManager.extensions_implemented?(:transport_order_create_provision, participants)
      if can_revise_provision?
        if SidekiqWorker.is_worker_active?(TransportOrderGenerateProvisionWorker)
          Rails.logger.info("TransportOrder---generate_provision_offline---TransportOrderGenerateProvisionWorker---")
          TransportOrderGenerateProvisionWorker.set(queue: 'provision').perform_async(self.id)
        else
          Rails.logger.info("TransportOrder---generate_provision_offline---DelayedJob---")
          self.send_later_with_options({queue: 'provision'}, :generate_provision) 
        end
      end
    end
  end

  def generate_provision(force=false)
    return unless can_create_provision?(force)
    ExtensionManager.call_extension(:transport_order_create_provision, participants, transport_order: self)
  end

  def revise_provision_offline
    if ExtensionManager.extensions_implemented?(:transport_order_revise_provision, participants)
      if can_revise_provision?
        if SidekiqWorker.is_worker_active?(TransportOrderReviseProvisionWorker)
          Rails.logger.info("TransportOrder---revise_provision_offline---TransportOrderReviseProvisionWorker---")
          TransportOrderReviseProvisionWorker.set(queue: 'provision').perform_async(self.id)
        else
          Rails.logger.info("TransportOrder---revise_provision_offline---DelayedJob---")
          self.send_later_with_options({queue: 'provision'}, :revise_provision) 
        end
      end
    end
  end

  def revise_provision
    return unless can_revise_provision?
    ExtensionManager.call_extension(:transport_order_revise_provision, participants, transport_order: self)
  end

  def close_provision_offline
    if ExtensionManager.extensions_implemented?(:transport_order_close_provision, participants)
      if can_close_provision?
        if SidekiqWorker.is_worker_active?(TransportOrderCloseProvisionWorker)
          Rails.logger.info("TransportOrder---close_provision_offline---TransportOrderCloseProvisionWorker---")
          TransportOrderCloseProvisionWorker.set(queue: 'provision').perform_async(self.id)
        else
          Rails.logger.info("TransportOrder---close_provision_offline---DelayedJob---")
          self.send_later_with_options({queue: 'provision'}, :close_provision)
        end
      end
    end
  end

  def close_provision
    return unless can_close_provision?
    ExtensionManager.call_extension(:transport_order_close_provision, participants, transport_order: self)
  end

  def can_create_provision?(force=false)
    Rails.logger.info "Logger 1 -> can_create_provision?: Starting manage check for ID: #{self.inspect}"
    return false if created? || pickup_recorded? || unconfirmed?
    return false if !shipper.revenue_provision_required?
    return false if service_provider.shipx_customer? && shipper.shipx_customer?#MLL Network
    Rails.logger.info "Logger 2 -> can_create_provision?: manage check for ID: #{self.inspect}"
    shipx_customer.can_create_provision?(force ? Date.today : get_provision_transaction_date) && 
    automatic_charge_computation_required? && !foc? && edit_charge? &&
    (provision_details.blank? || current_provision_detail.completed?)
    Rails.logger.info "Logger 3 -> ending can_create_provision?: ending manage check for ID: #{force.inspect}"
  end

  def can_revise_provision?
    provision_details.present? && current_provision_detail.can_revise_provision?
  end

  def can_close_provision?
    (canceled? || attached_vehicle_order.present? || !automatic_charge_computation_required? || foc?) &&
    (provision_details.present? && !current_provision_detail.closed?)
  end

  def get_provision_transaction_date
    case when_to_provision
      when Contract::WHEN_TO_PROVISION_OPTION_DISPATCHED then dispatch_date
      when Contract::WHEN_TO_PROVISION_OPTION_DELIVERED then self.is_a?(SuppServiceOrderBill) ? supplementary_service_order.try(:actual_completion_date) : delivered_at
    end
  end

  def when_to_provision
    custom = ExtensionManager.call_extension(:extn_when_to_provision, participants, transport_order: self)&.first if ExtensionManager.extensions_implemented?(:extn_when_to_provision, participants)
    return contract&.when_to_provision if custom.blank?
    Contract::WHEN_TO_PROVISION_OPTIONS.include?(custom) ? custom : Contract::WHEN_TO_PROVISION_OPTION_NEVER
 end

  def change_payment_mode(to_payment_mode, _reason_code, _reason_notes, current_user=nil)
    begin
      change_payment_mode!(to_payment_mode, _reason_code, _reason_notes, current_user)
    rescue Exception => e
      errors.clear
      errors.add(:base, e.message)
      false
    end
  end

  def detention_charge_line_items
    charge_line_items.select{|cl_item| cl_item.description == RatingRule::DETENTION_CHARGE }
  end

  def refresh_detention_days_offline
    Rails.logger.info("inside refresh_detention_days_offline--- to check the self condition: #{self.inspect}")
    if SidekiqWorker.is_worker_active?(RefreshDetentionDaysWorker)
      Rails.logger.info("TransportOrder---refresh_detention_days_offline---RefreshDetentionDaysWorker---")
      RefreshDetentionDaysWorker.perform_async(self.id)
    else
      Rails.logger.info("TransportOrder---refresh_detention_days_offline---DelayedJob---")
      self.send_later(:refresh_detention_days)
    end
  end

  def refresh_detention_days
    begin
      TransportOrder.transaction do
        Rails.logger.info("inside refresh_detention_days--- to check the self lock: #{self.inspect}")
        #self.lock!
        Rails.logger.info("inside refresh_detention_days--- to check the after self lock: #{self.inspect}")
        self.lock!("FOR UPDATE NOWAIT")
        return unless detention_charge_line_items.present? && self.edit_charge?
        inner_hash = Hash.new
        detention_charge_line_items.each_with_index do |cl_item, index|
          cl_item.assign_attributes(units: detention_days, estimated_units: detention_days)
          inner_hash[index] = cl_item.attributes
        end
        attrs = {"charge_line_items_attributes": inner_hash}.with_indifferent_access
        self.update_charges(attrs)
      end
    rescue ActiveRecord::StatementInvalid => e
      if e.message.include?("Deadlock found when trying to get lock") || e.message.include?("deadlock detected") # PostgreSQL
        Rails.logger.error "Deadlock detected while computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
        raise e
      else
        Rails.logger.error "ActiveRecord::StatementInvalid (not a deadlock) while computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
        raise e
      end
    rescue StandardError => e
      # Catch any other general
      Rails.logger.error "Error computing rate and saving for #{self.class.name} ID #{self.id}: #{e.message}"
      raise e
    end      
  end

  def charge_line_actual_units
    return nil unless freight_charge_lines.size == 1
    freight_charge_lines.first.units.to_f
  end

  def charge_line_estimated_units
    return nil unless freight_charge_lines.size == 1
    freight_charge_lines.first.estimated_units.to_f
  end

  def consignor_address_changed?
    consignor_address_id_changed? || consignor_pin_changed?  || consignor_address_line3_changed? || consignor_city_changed? || consignor_state_changed?
  end

  def consignee_address_changed?
    consignee_address_id_changed? || consignee_pin_changed?  || consignee_address_line3_changed? || consignee_city_changed? || consignee_state_changed?
  end

  def vendor_pan_number
    invoice.try(:vendor_facility).try(:tin).presence || contract.try(:invoice_from).try(:tin).presence || service_provider.try(:pan_number)
  end

  def is_opa_shipment?
    contract.present? && get_charge_line_items.map(&:description).map(&:downcase).map(&:parameterize).map(&:underscore).include?("opa_charge")
  end

  def dispatch_requestable(company, attrs = nil, dispatch_date_and_time = nil, is_file_import = false, seal_numbers = nil)
    raise ShipxException.new(requestable.first_step_lr_errors.join(', '), requestable) if requestable.is_a?(Lr) && requestable.first_step_lr_errors.present?
    return false unless can_be_dispatched_by_ba?(company)
    return false unless requestable.is_a?(Manifest) || requestable.is_a?(Lr)
    TransportOrder.transaction do
      dispatched_date = dispatch_date_and_time.presence || response.request.try(:ready_for_pickup_at)
      dispatch_attributes = attrs.presence || get_attributes_for_dispatch(dispatched_date, is_file_import, seal_numbers)
      if requestable.is_a?(Manifest)
        requestable.dispatch(dispatch_attributes)
      elsif requestable.is_a?(Lr)
        @event = @requestable.events.new(dispatch_attributes)
        requestable.set_seal_number(@event.seal_number, @event.seal_number2)
        description = @event.seal_number.present? ? "Seal# #{@event.seal_number}." : ""
        description = description +','+"Seal2# #{@event.seal_number2}." if @event.seal_number2.present?
        @event.description = @event.description.present? ? "#{description} ( #{@event.description} )" : description
        @event.save!
      end
    end
  end

  def can_be_dispatched_by_ba?(company)
    !company.shipx_customer? && !self.dispatched? && !self.delivered? && self.service_provider_id == company.try(:id)
  end

  def get_attributes_for_dispatch(dispatch_date_and_time=nil, is_file_import=false, seal_numbers=nil)
      dispatch_location_id = consignor_address_id
    if dispatch_location_id.blank? && requestable_for_billing.is_a?(Manifest)
      dispatch_location_id = requestable_for_billing.origin_facility_id
    elsif dispatch_location_id.blank? && requestable_for_billing.is_a(Lr)
      dispatch_location_id = requestable_for_billing.current_location_facility_id
    end
    dispatch_attributes = Hash.new
    dispatch_attributes[:occurred_at] = dispatch_date_and_time.presence || Time.now
    dispatch_attributes[:event_master_record_id] = EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::DISPATCHED).try(&:id)
    dispatch_attributes[:event_location_facility_id] = dispatch_location_id
    dispatch_attributes[:creator_id] = (creator.try(:id) || service_provider.primary_user.try(:id))
    dispatch_attributes[:description] = "Dispatched through import." if is_file_import
    dispatch_attributes[:seal_number], dispatch_attributes[:seal_number2] = seal_numbers[:seal_number], seal_numbers[:seal_number2] if seal_numbers.present? && is_file_import
    dispatch_attributes
  end

  def can_view_attached_vehicle(user)
    attached_vehicle_facility = attached_vehicle&.facility
    attached_vehicle_facility.present? && attached_vehicle_facility.user_ids.include?(user.try(:id))
  end

  def validate_cancellation
    return if invoice_id_was.blank?
    errors.add(:base, "Invoice is submitted, cannot cancel") if Invoice.find_by_id(invoice_id_was).try(:uneditable?)
  end

  def create_pan_number_change_event(old_pan_number)
    desc = "Vendor PAN Number was changed from #{old_pan_number} to Null." if old_pan_number.present? && self.transport_order_extension.try(:vendor_pan_number).blank?
    desc = "Vendor PAN Number was updated as #{self.transport_order_extension.try(:vendor_pan_number)}." if old_pan_number.blank? && self.transport_order_extension.try(:vendor_pan_number).present?
    desc = "Vendor PAN Number was changed from #{old_pan_number} to #{self.transport_order_extension.try(:vendor_pan_number)}." if desc.blank? && self.transport_order_extension.try(:vendor_pan_number) != old_pan_number
    create_general_event({description: desc }) if desc.present?
  end

  def appointment_slot_id
    @appointment_slot_id ||= transport_order_extension&.appointment_slot_id
  end

  def appointment_slot_date
    @appointment_slot_date ||= transport_order_extension&.appointment_slot_date
  end

  def appointment_slot
    @appointment_slot ||= transport_order_extension&.appointment_slot
  end

  def attempt_wise_recompute
    return true if contract.blank? || contract.rating_rules.where("range_uom in (?) OR unit in (?)", RatingRule::ATTEMPTS_UOM, RatingRule::ATTEMPTS_UOM).count == 0
    compute_rate_offline
  end

  def active_manifest_number
    self.respond_to?(:active_manifests) ? active_manifests.last.try(:number) : nil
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
    when 'Bill From/ Bill To'       then contract&.invoice_from.presence || contract&.invoice_to.presence
    else
      company&.primary_facility
    end
  end

  def customer_facility_tan_no
    invoice_customer&.primary_facility&.tan_no
  end 

  def can_allow_edit_tan_no
     return !invoice_customer.nil? && !invoice_customer&.is_consumer? && invoice_customer&.id != self.shipper_id
  end 

  def display_tan_no?(current_company)
    return (self.service_provider_id == current_company&.id) && (self.service_provider_id != self.shipper_id) 
  end

  def new_trigger_ulip_validation(params = nil)
    if self.is_secondary?
      if params["event_action"].eql? "assign_vehicle_driver"

        # Vehicle Validation
        if params["challan"]["vehicle_id"].present?
          # Fetch the vehicle by vehicle_id
          vehicle = Vehicle.where(id: params["challan"]["vehicle_id"]).first
          if vehicle.nil?
            # Throw an error if vehicle is not found
            return "Vehicle not found with the provided ID"
            #return render_error(message: "Vehicle not found with the provided ID", code: "API00044")
          else
            # Check if the vehicle number matches the one provided, else update the vehicle_number
            vehicle_number = (vehicle.registration_number != params["challan"]["vehicle_number"]) ? 
                              params["challan"]["vehicle_number"] : vehicle.registration_number
            Rails.logger.info "new_ulip_vahan_validation: response start #{vehicle_number} - #{vehicle.inspect}"
            # Perform Vahan validation
            vahan_error = self.new_ulip_vahan_validation(vehicle_number, "new_vahan")
            return vahan_error if vahan_error.present? # Stop here if validation fails
          end
        else
          # If vehicle_id is not present, check for vehicle_number (vehicle registration)
          if params["challan"]["vehicle_number"].present?
            vehicle_number = params["challan"]["vehicle_number"]
            Rails.logger.info "new_ulip_vahan_validation: response start #{vehicle_number}"
            # Perform Vahan validation based on vehicle_number
            vahan_error = self.new_ulip_vahan_validation(vehicle_number, "new_vahan")
            return vahan_error if vahan_error.present? # Stop here if validation fails

          else
            # Throw an error if neither vehicle_id nor vehicle_number are provided
            return "Vehicle ID or registration number must be provided"
            # return render_error(message: "Vehicle ID or registration number must be provided", code: "API00045")
          end
        end

        # Driver1 Validation
        if params["challan"]["driver1_license"].present? && params["challan"]["driver1_dob"].present?
          if params["challan"]["driver1_id"].present?
            driver1 = Driver.where(id: params["challan"]["driver1_id"]).last
            if driver1.present? && (driver1.date_of_birth != params["challan"]["driver1_dob"]) && (driver1.license != params["challan"]["driver1_license"])
              res_ulip = self.new_ulip_sarathi_validation(params["challan"]["driver1_dob"], params["challan"]["driver1_license"], "new_sarathi", "driver1")
            else
              res_ulip = self.new_ulip_sarathi_validation(params["challan"]["driver1_dob"], params["challan"]["driver1_license"], "new_sarathi", "driver1")
            end
          else
            res_ulip = self.new_ulip_sarathi_validation(params["challan"]["driver1_dob"], params["challan"]["driver1_license"], "new_sarathi", "driver1")
          end
          Rails.logger.info("Driver1 Validation Sarti: #{res_ulip.inspect} ")
        else
          return res_ulip ||= "Driver1 Details is Missing"
        end

        # Driver2 Validation
        if params["challan"]["driver2_license"].present? && params["challan"]["driver2_dob"].present?
          if params["challan"]["driver2_id"].present?
            driver2 = Driver.where(id: params["challan"]["driver2_id"]).last
            if driver2.present? && (driver2.date_of_birth != params["challan"]["driver2_dob"]) && (driver2.license != params["challan"]["driver2_license"])
              self.new_ulip_sarathi_validation(params["challan"]["driver2_dob"], params["challan"]["driver2_license"], "new_sarathi", "driver2")
            else
              self.new_ulip_sarathi_validation(params["challan"]["driver2_dob"], params["challan"]["driver2_license"], "new_sarathi", "driver2")
            end
          else
            self.new_ulip_sarathi_validation(params["challan"]["driver2_dob"], params["challan"]["driver2_license"], "new_sarathi", "driver2")
          end
        else
          return res_ulip
        end
      end
    end
  end



  def trigger_ulip_validation
    if self.is_secondary?
      #self.ulip_vahan_validation if self.vehicle.present?
      #self.ulip_sarathi_validation if self.driver1.present?
      if self.vehicle_number_changed?
        self.ulip_vahan_validation if self.vehicle.present?
      end
      if self.driver1_changed?
        self.ulip_sarathi_validation if self.driver1.present?
      end
    end
  end

  def vehicle_number_changed?
    self.vehicle_id.present? && self.vehicle_id != self.vehicle_id_was
  end

  def driver1_changed?
    self.driver1.present? && self.driver1_id != self.driver1_id_was
  end

  def new_ulip_vahan_validation(vehicle_number = nil, type = nil)
    params = { "vehiclenumber": vehicle_number || self.vehicle.try(:registration_number) }
    type = type.present? ? type : "new_vahan"
    Rails.logger.info "new_ulip_vahan_validation: response start #{response.inspect}"
    response = UlipIntegration.new.fetch_ulip_response(params, type)
    Rails.logger.info "new_ulip_vahan_validation: response end #{response.inspect}"
    if response&.body&.present?
      json_res = JSON.parse(response.body).with_indifferent_access
    else
      return {message: "No response body received from the API"}
    end

    valid_fields = [] # To store valid fields
    errors = []       # To store invalid fields

    Rails.logger.info "new_ulip_vahan_validation: validation start #{json_res.inspect}"
    if response.code.to_i == 200 && json_res["json"].present?
      #Validate each field and append errors or valid fields if necessary
      if json_res["json"]["rc_pucc_upto"].present? && json_res["json"]["rc_pucc_upto"] >= Time.now
        valid_fields << "Vahan Rc PUCC is valid"
      else
        errors << "Vahan Rc PUCC is invalid"
      end

      if json_res["json"]["rc_pucc_no"].present?
        valid_fields << "Vahan RC PUCC Number is present"
      else
        errors << "Vahan RC PUCC Number is not present"
      end

      if json_res["json"]["rc_regn_dt"].present? && json_res["json"]["rc_regn_dt"] <= Time.now
        valid_fields << "Vahan Registration Certificate Date is valid"
      else
        errors << "Vahan Registration Certificate Date is invalid"
      end

      if json_res["json"]["rc_fit_upto"].present? && json_res["json"]["rc_fit_upto"] >= Time.now
        valid_fields << "Vahan Registration Certificate is Fit"
      else
        errors << "Vahan Registration Certificate is not Fit"
      end

      if json_res["json"]["rc_tax_upto"].present? && json_res["json"]["rc_tax_upto"].eql?("LTT")
        valid_fields << "Vahan Registration Certificate Tax is valid"
      elsif json_res["json"]["rc_tax_upto"].present? && json_res["json"]["rc_tax_upto"] >= Time.now
        valid_fields << "Vahan Registration Certificate Tax is valid"
      else
        errors << "Vahan Registration Certificate Tax is invalid"
      end

      if json_res["json"]["rc_insurance_policy_no"].present?
        valid_fields << "Vahan Registration Certificate Policy Number is present"
      else
        errors << "Vahan Registration Certificate Policy Number is not present"
      end

      if json_res["json"]["rc_insurance_upto"].present? && json_res["json"]["rc_insurance_upto"] >= Time.now
        valid_fields << "Vahan Registration Certificate insurance is valid"
      else
        errors << "Vahan Registration Certificate insurance is invalid"
      end

      if json_res["json"]["rc_status"] == "ACTIVE"
        valid_fields << "Vahan Registration Certificate RC status is active"
      else
        errors << "Vahan Registration Certificate RC status is not active"
      end

      # if json_res["json"]["rc_permit_valid_upto"].present? && json_res["json"]["rc_permit_valid_upto"] >= Time.now
      #   valid_fields << "Vahan RC Permit is valid"
      # elsif json_res["json"]["rc_regn_upto"].present? && json_res["json"]["rc_regn_upto"] >= Time.now
      #   valid_fields << "Vahan RC/Regn Permit is valid"
      # else
      #   errors << "Vahan RC/Regn Permit is invalid"
      # end

      # If there are errors, log the first error and return both valid fields and errors
      if errors.present?
        self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Vahan Validation Failed | #{errors.first}", event_type: Event::GENERAL, event_master_record_id: 28)
        return { valid: valid_fields, errors: errors }
      else
        # If no errors, log success event and return nil
        self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Vahan successfully validated by Ulip", event_type: Event::GENERAL, event_master_record_id: 28)
        return nil
      end

    elsif (response.code.to_i == 401) || (response.code.to_i == 400)
      # Handle unauthorized response
      return json_res['response']
    else
      # Log failure with provided message
      self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Vahan Failed: #{json_res['message']}", event_type: Event::GENERAL, event_master_record_id: 28)
      return json_res['message']
    end

    Rails.logger.info "new_ulip_vahan_validation: end #{response.inspect}"
  end

  def new_ulip_sarathi_validation(date_of_birth, license, type, driver_key)
    params = {
      "dlnumber": license,
      "dob": date_of_birth
    }
    type = type.present? ? type : "new_sarathi"

    Rails.logger.info "new_ulip_vahan_validation: respponse start #{response.inspect}"
    response = UlipIntegration.new.fetch_ulip_response(params, type)
    Rails.logger.info "new_ulip_vahan_validation: response end #{response.inspect}-#{response.code}"
    if response&.body&.present?
      json_res = JSON.parse(response.body).with_indifferent_access
    else
      return {message: "No response body received from the API"}
    end

    errors = []
    valid_errors = []
    Rails.logger.info "new_ulip_vahan_validation: validation start #{response.inspect}"
    if response.code.to_i == 200 && json_res[:json].present? && json_res.dig("json", "response", 0, "response", "dldetobj", 0, "dlobj").present?
      valid_errors = []
      invalid_errors = []

      # Check for presence of license number
      if json_res.dig("json", "response", 0, "response", "dldetobj", 0, "dlobj", "dlLicno").blank?
        invalid_errors << "Sarathi Driver license number is not present"
      else
        valid_errors << "Sarathi Driver license number is present"
      end

      # Check for presence of issue date
      if json_res.dig("json", "response", 0, "response", "dldetobj", 0, "dlobj", "dlIssuedt").blank?
        invalid_errors << "Sarathi Driver license issue date is not present"
      else
        valid_errors << "Sarathi Driver license issue date is present"
      end

      # Check for expiration dates
      if (json_res.dig("json", "response", 0, "response", "dldetobj", 0, "dlobj", "dlTrValdtoDt").blank? ||
          Date.parse(json_res.dig("json", "response", 0, "response", "dldetobj", 0, "dlobj", "dlTrValdtoDt")) < Date.today) &&
         (json_res.dig("json", "response", 0, "response", "dldetobj", 0, "dlobj", "dlNtValdtoDt").blank? ||
          Date.parse(json_res.dig("json", "response", 0, "response", "dldetobj", 0, "dlobj", "dlNtValdtoDt")) < Date.today) &&
         (json_res.dig("json", "response", 0, "response", "dldetobj", 0, "dlobj", "dlHzValdtoDt").blank? ||
          Date.parse(json_res.dig("json", "response", 0, "response", "dldetobj", 0, "dlobj", "dlHzValdtoDt")) < Date.today)
        invalid_errors << "Sarathi driver license is expired"
      else
        valid_errors << "Sarathi driver license is valid"
      end

      if errors.present?
        # Log the first error and return all errors
        self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Sarathi Validation Failed | #{errors.first}", event_type: Event::GENERAL, event_master_record_id: 28)
        { valid: valid_fields, errors: errors }
      else
        # Log success event
        self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Sarathi successfully validate by Ulip", event_type: Event::GENERAL, event_master_record_id: 28)
        return nil
      end

    elsif (response.code.to_i == 401) || (response.code.to_i == 404)
      Rails.logger.info "Sarti validation 400 : #{response&.body.inspect}"
      # Handle unauthorized response
      return json_res['message']

    else
      # Log failure with provided message
      self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Sarathi Failed: #{json_res['message']}", event_type: Event::GENERAL, event_master_record_id: 28)
      return json_res['message']
    end
    # Rails.logger.info "new_ulip_vahan_validation: end #{response.inspect}"
  end

  def ulip_vahan_validation
    params = {"vehiclenumber":self.vehicle.try(:registration_number)}
    type = "vahan"
    response = UlipIntegration.new.fetch_ulip_response(params, type)
    json_res = JSON.parse(response.body)
    json_res = json_res.with_indifferent_access
    if response.present? &&  response.code.to_i == 200 && json_res["data"].present?
      errors = []
      if (json_res["data"]["rc_pucc_upto"].blank? ? true : json_res["data"]["rc_pucc_upto"] < Time.now)
        errors << "Vahan Rc PUCC is invalid"
      elsif json_res["data"]["rc_pucc_no"].blank?
        errors << "Vahan RC PUCC Number is not present"
      elsif (json_res["data"]["registrationCertificateDate"].blank? ? true : json_res["data"]["registrationCertificateDate"] > Time.now)
        errors << "Vahan Registration Certificate Date is invalid"
      elsif (json_res["data"]["registrationCertificateFitUpto"].blank? ? true : json_res["data"]["registrationCertificateFitUpto"] < Time.now)
        errors << "Vahan Registration Certificate is not Fit"
      elsif (json_res["data"]["registrationCertificateTaxUpto"].blank? ? true : json_res["data"]["registrationCertificateTaxUpto"] < Time.now)
        errors << "Vahan Registration Certificate Tax is invalid"
      elsif json_res["data"]["registrationCertificatePolicyNumber"].blank?
        errors << "Vahan Registration Certificate Policy Number is not present"
      elsif (json_res["data"]["registrationCertificateInsuranceUpto"].blank? ? true : json_res["data"]["registrationCertificateInsuranceUpto"] < Time.now)
        errors << "Vahan Registration Certificate insurance is invalid"
      elsif json_res["data"]["registrationCertificateRcStatus"] != "ACTIVE"
        errors << "Vahan Registration Certificate RC status is not active"
      elsif (json_res["data"]["rc_permit_valid_upto"].blank? ? true : json_res["data"]["rc_permit_valid_upto"] < Time.now)
        if (json_res["data"]["rc_regn_upto"].blank? ? true : json_res["data"]["rc_regn_upto"] < Time.now)
          errors << "Vahan RC/Regn Permit is invalid"
        end
      end

      if errors.present?
        self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Vahan Validation Failed | #{errors.first}", event_type: Event::GENERAL, event_master_record_id: 28)
      else
        self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Vahan successfully validate by Ulip", event_type: Event::GENERAL, event_master_record_id: 28)
      end
    else
      self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Vahan Failed: #{json_res['message']}", event_type: Event::GENERAL, event_master_record_id: 28)
    end
  end

  def ulip_sarathi_validation
    params = {
      "dlnumber": self.driver1.try(:license),
      "dob": self.driver1.try(:date_of_birth)
    }
    type = "sarathi"
    response = UlipIntegration.new.fetch_ulip_response(params, type)
    json_res = JSON.parse(response.body)
    json_res = json_res.with_indifferent_access
    if response.present? &&  response.code.to_i == 200 && json_res[:data].present? && json_res[:data][:dlobj].present?
      errors = []
      if json_res[:data][:dlobj][:dlLicno].blank?
        errors << "Sarathi Driver license number is not present"
      elsif Date.parse(json_res[:data][:dlobj][:dlIssuedt]).blank?
        errors << "Sarathi Driver license issue date is not present"
      elsif (json_res[:data][:dlobj][:dlTrValdtoDt].blank? ? true : Date.parse(json_res[:data][:dlobj][:dlTrValdtoDt]) < Date.today)
        if (json_res[:data][:dlobj][:dlNtValdtoDt].blank? ? true : Date.parse(json_res[:data][:dlobj][:dlNtValdtoDt]) < Date.today)
          if (json_res[:data][:dlobj][:dlHzValdtoDt].blank? ? true : Date.parse(json_res[:data][:dlobj][:dlHzValdtoDt]) < Date.today)
            errors << "Sarathi driver license is expired"
          end
        end
      end
      if errors.present?
        self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Sarathi Validation Failed | #{errors.first}", event_type: Event::GENERAL, event_master_record_id: 28)
      else
        self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Sarathi successfully validate by Ulip", event_type: Event::GENERAL, event_master_record_id: 28)
      end
    else
      self.events.create!(eventable_type: "TransportOrder", eventable_id: self.id, description: "Sarathi Failed: #{json_res['message']}", event_type: Event::GENERAL, event_master_record_id: 28)
    end
  end

  def trigger_gps_tracking_on_challan_create_or_update
    if self.is_secondary? && self.vehicle_id_changed?
      challan_event = self.events.where(description: "Via API: Challan details have been added successfully.").last
      if challan_event.present? && self.vehicle.present? && self.driver1.present?
        ExtensionManager.call_extension(:gps_tracking_on_challan_creation_or_updation, participants, transport_order: self, event: challan_event)
      end
    end
  end

  protected

  def generate_adhoc_attached_vehicle_order(contract)
    latest_avo = vehicle.latest_adhoc_avo_for(self, contract, attached_vehicle_order_date)

    if latest_avo.present? && latest_avo.invoice_id.blank?
      latest_avo.generate_invoice_offline(attached_vehicle_order_date.to_date) if contract.invoicing_required?  #generate invoice if required
    elsif latest_avo.blank?
      latest_avo = AttachedVehicleOrder.create!(default_adhoc_avo_options(contract)) # create avo
    end

    return latest_avo 
  end

  def default_adhoc_avo_options(contract)
    _start_date = vehicle.billing_cycle_dates(contract, attached_vehicle_order_date).first.midnight
    _end_date   = vehicle.billing_cycle_dates(contract, attached_vehicle_order_date).last.end_of_day
    {vehicle_id: vehicle_id,
      truck_category_id: truck_category_id,
      driver1_id: driver1_id,
      provided_service_option_id: contract.provided_service_option_id,
      service_id: contract.provided_service_option.service_id,
      service_provider_id: service_provider_id,
      shipper_id: shipper_id,
      contract_id: contract.id,
      vehicle_arrived_at: _start_date,
      dispatch_date: _start_date,
      loading_finished_at: _end_date,
      delivered_at: _end_date}
  end

  def recompute_eta_from_intransit?
    dispatched? && destination_geo_vector.present? 
  end

  def attached_vehicle_order_date
    dispatch_date.presence || (requestable.is_a?(Manifest) ? requestable.manifest_date : [requestable.respond_to?(:ready_for_pickup_at) ? requestable.try(:ready_for_pickup_at) : nil, Time.current].compact.min)
  end

  def require_dispatch_updates?
    !dispatched? && !delivered?
  end

  def void_current_location_facility?(dispatch_location_id, manifest_id=nil)
    return false if current_location_facility_id.blank? 
    if require_dispatch_updates?
       already_unloaded = manifest_id.present? && self.manifest_lrs.find_by_manifest_id(manifest_id).try(:unloaded?)
       [consignor_address_id, serving_facility_at_origin_id].include?(current_location_facility_id) && !already_unloaded
    else
      dispatch_location_id.blank? || 
          ((manifest_id.blank? || !defined?(unloaded?) || !unloaded?(manifest_id)) && current_location_facility_id == dispatch_location_id)
    end
  end

  def uniqueness_of_number
    _number = read_attribute(:number).gsub(/[[:space:]]+$/, '').gsub(/^[[:space:]]+/, '') if self.read_attribute(:number).present?
    return unless service_provider.present? && _number.present?
    return if respond_to?(:outsourced?) && outsourced?
    write_attribute(:number, _number)
    query = service_provider.transport_orders.where(number: _number).where('state != ?', 'canceled')
    query = query.where('id != ?', id) if id.present?
    errors.add(:base, "Consignment/Challan/Service Order Bill number must be unique") if query.present?
  end

  def record_cancel_event!(inv = nil)
    desc = inv.present? ? "LR #{number} canceled (#{self.reason_for_canceling}), (Invoice#: #{inv.shipx_reference})" : "LR #{number} canceled (#{self.reason_for_canceling})"
    events.create!(creator_id: updater_id,
                   event_type: Event::CANCELED,
                   event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::CANCELED).try(:id),
                   occurred_at: Time.current,
                   description:  desc)
  end

  def record_appropriate_close_event!(event_type, occurred_at='', description='')
    events.create!(creator_id: updater_id,
                   event_type: event_type,
                   event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id),
                   occurred_at: occurred_at.presence || Time.current,
                   description: reason_for_canceling_additional_text.present? ? "LR #{number} closed : #{reason_for_canceling_additional_text.presence}" : "LR #{number} closed (#{self.reason_for_canceling})")
  end

  def notify_service_lane_exception
    return unless serving_facility_at_origin_id.present?

    message_subject = "Could not determine service lane for Shipment#: #{number}"

    message_body = ""
    message_body << "Shipment No#: #{number}\n"
    message_body << "Service: #{provided_service_option.try(:name)}\n"
    message_body << "From: #{consignor_company_name} - #{consignor_address_text}\n"
    message_body << "To: #{consignee_company_name} - #{consignee_address_text}\n"
    message_body << "Service Provider: #{service_provider.try(:name)}\n"

    message_detail= service_provider.message_details.build(
      :message_type => MessageDetail::OPERATION_EXCEPTIONS,
      :subject   => message_subject,
      :body      => message_body,
      :sender    => User.shipx_admin || service_provider.users.first)
    message_detail.recipients = [serving_facility_at_origin_id, service_provider.primary_facility_id]
    message_detail.save!
  end

  def set_state_and_is_secondary
    self.state = 'created' if state.blank?
    self.is_secondary = true if request_id.present? && request.procurement_request?
  end

  def set_driver_subscription
    #testcase1
    #driver1.send_later(:driver_subscription, [service_provider_id, shipper_id]) if driver1.present?
    #driver2.send_later(:driver_subscription, [service_provider_id, shipper_id]) if driver2.present?

    #sidekiq
          
    if SidekiqWorker.is_worker_active?(DriverSubscriptionWorker)
      Rails.logger.info("transport_order.rb---DriverSubscriptionWorker---")
      DriverSubscriptionWorker.perform_async(driver1.id, service_provider_id, shipper_id) if driver1.present?
      DriverSubscriptionWorker.perform_async(driver2.id, service_provider_id, shipper_id) if driver2.present?
    else
      Rails.logger.info("transport_order.rb---driver_subscription---")
      driver1.send_later(:driver_subscription, [service_provider_id, shipper_id]) if driver1.present?
      driver2.send_later(:driver_subscription, [service_provider_id, shipper_id]) if driver2.present?    
    end  
  end

  # def set_drivers
  #   if driver1_id.blank? && driver_name.present?
  #     d = find_or_create_driver(driver_name, driver_license_number, driver_mobile_number)
  #     self.driver1 = d if d.present?
  #   end
    
  #   if driver2_id.blank? && driver2_name.present?
  #     d = find_or_create_driver(driver2_name, driver2_license_number, driver2_mobile_number)
  #     self.driver2 = d if d.present?
  #   end
  # end

  # def find_or_create_driver(name, license_number, mobile_number)
  #   mobile_number = TranstechHelper.normalize_phone(mobile_number)
  #   if name.present? && (license_number.present? || mobile_number.present?)
  #     ## Ignoring company level search as of now.
  #     # d = Driver.where(:company_id => service_provider_id, :name => name).where('license = ? OR mobile_number = ?', license_number, mobile_number).first
  #     d = Driver.where(:company_id => service_provider_id, :name => name, :mobile_number => mobile_number).last
  #     if d
  #       d.mobile_number = mobile_number if mobile_number.present? && d.mobile_number != mobile_number
  #       d.license = license_number if license_number.present? && d.license != license_number
  #       d.save! if d.changed?
  #       d
  #     else
  #       Driver.create!(:company_id => service_provider_id, :name => name, :mobile_number => mobile_number, :license => license_number)
  #     end
  #   end
  # end

  def invoice_customer_facility_id
    return @invoice_customer_facility_id if @invoice_customer_facility_id
    @invoice_customer_facility_id, @invoice_vendor_facility_id = get_invoice_customer_vendor_facility_ids
    @invoice_customer_facility_id
  end

  def invoice_vendor_facility_id
    return @invoice_vendor_facility_id if @invoice_vendor_facility_id
    @invoice_customer_facility_id, @invoice_vendor_facility_id = get_invoice_customer_vendor_facility_ids
    @invoice_vendor_facility_id
  end

  def get_invoice_customer_vendor_facility_ids
    r=extn_attr "get_invoice_customer_vendor_facility_ids" do 
	    if consignor_address && consignor_address.company_id == shipper_id && consignee_address && consignee_address.company_id == shipper_id
	      v = [consignee_address_id, serving_facility_at_origin_id]
	    elsif consignor_address && consignor_address.company_id == shipper_id
	      v = [consignor_address_id, serving_facility_at_origin_id]
	    elsif consignee_address && consignee_address.company_id == shipper_id
	      v = [consignee_address_id, serving_facility_at_destination_id]
	    elsif consignor_company_id == shipper_id
	      v = [shipper.primary_facility_id, serving_facility_at_origin_id]
	    elsif consignee_company_id == shipper_id
	      v = [shipper.primary_facility_id, serving_facility_at_destination_id]
	    else
	      v = [shipper.primary_facility_id, serving_facility_at_origin_id]
	    end
      [ v , v.present? ] 
    end
    r.map(&:to_i)
  end

  def invoice_credit_days
    r= extn_attr "invoice_credit_days" do
      v = (valid_contract ? valid_contract.actual_credit_days : 0)
      [v , valid_contract.present?]
    end
    r.is_a?(String) ? r.to_i : r 
  end
  def invoice_due_date_for(date)
    date + invoice_credit_days
  end

  def change_request_to_consignments_created?
    [true, 'true'].include?(all_documents_for_quote_created) && request.present? && request.created?
  end

  def requires_invoice?
    !pending_charge_updates? && (service_provider_id != shipper_id || internal_supplementary_service_order_bill?) && (service_provider.try(:generate_customer_invoices) || shipper.try(:generate_self_billing_invoices))
  end

  def internal_supplementary_service_order_bill?
    supplementary_service_order_bill? && internal?
  end

  def parent_lrs
    Array.new.tap do |lrs|
      _requestable = requestable_for_billing.presence || requestable
      case _requestable
      when Lr
        lrs << _requestable
      when Manifest
        lrs.push(*_requestable.lrs)
        lrs.push(_requestable.trip_order) if _requestable.trip_order.present?
      end
      lrs.compact!
    end.uniq
  end

  def update_charges_on_parent_lrs
    if requestable
      if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
        Rails.logger.info("transportorder---DeleteRecomputeChargesWorker---")
        parent_lrs.each { |lr| DeleteRecomputeChargesWorker.perform_in(10.seconds, lr.class.name, lr.id) if lr.apply_cost_plus_charges? }
        Rails.logger.info("transportorder---delete_and_recompute_charges---")
      else
        parent_lrs.each { |lr| lr.send_later(:delete_and_recompute_charges) if lr.apply_cost_plus_charges? }
      end
    end 
  end

  def tracking_data(facility, city, default_pin, default_city, default_state, default_coordinate)
    Hash.new.tap do |hash|
      if facility.present?
        hash[:location_id] = facility.code.presence || facility.full_name.presence || "#{facility.city}, #{facility.state}"
        hash[:location_db_id] = facility.id
        hash[:city] = facility.city
        hash[:state] = facility.state
        hash[:pin] = facility.pin
        facility.set_coordinate
        hash[:coordinate] = facility.coordinate
        hash[:geo_fence_radius] = facility.geo_fence_radius
      elsif city.present?
        hash[:location_id] = city.print_name
        hash[:location_db_id] = nil
        hash[:city] = city.name
        hash[:state] = city.state
        hash[:pin] = default_pin
        city.set_coordinate
        hash[:coordinate] = city.coordinate
        hash[:geo_fence_radius] = nil
      else
        hash[:location_id] = "#{default_city}, #{default_state}"
        hash[:location_db_id] = nil
        hash[:city] = default_city
        hash[:state] = default_state
        hash[:pin] = default_pin
        hash[:coordinate] = default_coordinate
        hash[:geo_fence_radius] = nil
      end
    end
  end

  def waypoints
    company_ids = [shipper_id, service_provider_id].compact.uniq
    origin = consignor_address.try(:city_coordinate).presence || consignor_city_record.try(:coordinate)
    dest = consignee_address.try(:city_coordinate).presence || consignor_city_record.try(:coordinate)
    CityPair.waypoints_between_coordinates(company_ids, origin, dest)
  end

  def consignor_city_record
    @consignor_city_record ||= City.find_by_name_and_state(consignor_city, consignor_state) if consignor_city.present? && consignor_state.present?
  end

  def consignee_city_record
    @consignee_city_record ||= City.find_by_name_and_state(consignee_city, consignee_state) if consignee_city.present? && consignee_state.present?
  end

  def update_closed_flag
    self.is_closed = true
  end

  def create_payment_mode_modified_event(_reason_code, _reason_notes, to_payment_mode=nil)
    to_payment_mode = to_payment_mode.presence || self.payment_mode
    desc = "Payment Mode updated from #{TransportOrder.payment_mode_display(payment_mode_was)} to #{TransportOrder.payment_mode_display(to_payment_mode)}"
    desc += ": #{_reason_code} (#{_reason_notes})" if (_reason_code.present? || _reason_notes.present? )
    create_general_event({description: desc})
  end

  def self.payment_mode_display(for_payment_mode)
    PAYMENT_MODE_DISPLAY[for_payment_mode].presence || for_payment_mode
  end

  def bill_from_facility_gst
    invoice&.vendor_facility_gst_no.presence || contract&.invoice_from&.gst_no
  end

  def bill_from_facility_pan
    invoice&.vendor_facility&.tin.presence || contract&.invoice_from&.tin
  end

  def bill_to_facility_gst
    invoice&.customer_gst_number.presence || contract&.customer_gst_number
  end

  memoize :parent_lrs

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
