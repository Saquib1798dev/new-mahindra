class Challan < TransportOrder
  include ExtendedProperties
  include Xmlable
  include WithScopeConcern
  
  RATE_ATTRIBUTES = [:distance_ran]
  SELL_SIDE       = 'sell'
  BUY_SIDE        = 'buy'
  BOTH_SIDE       = 'both'
  #added class here
  PAYMENT_MODE    = [ Lr::TO_BILL, TransportOrder::FOC]

  belongs_to            :request
  belongs_to            :response
  has_one               :vehicle_utilization
  has_many              :driver_tracking_statuses
  has_many              :analytics_jobs,            as: :entity, :dependent => :destroy
  has_many              :ct_tasks, class_name: "Ct::Task", :as => :trackable,  :dependent => :destroy
  has_many              :holds, as: :entityable, dependent: :destroy
  #belongs_to            :company,                 :foreign_key  => 'shipper_id'

  #delegate              :truck_hire_charge, :advance_payable, :less_discount, :service_tax, :total,
  #                      :balance_payable, :misc_charge, :detention_charge, :free_detention_time, :to => :response, :allow_nil => true
  delegate              :vehicle_number, :engine_number, :chasis_number, :permit_number, :insurance_number, :insurance_with, :searchable_vehicle_registration_number, :to => :vehicle, :allow_nil => true

  before_validation     :sanitize_vehicle_number
  before_save           :change_vehicle_availability_if_state_changes
  before_save           :update_attached_vehicle_order_with_odometer_and_hours
  before_save           :update_trip_order_with_odometer_and_hours
  before_validation     :set_vehicle_and_availability
  after_create          :mark_vehicle_as_booked
  before_create         :build_creation_event
  before_create         :set_gps_device_id
  after_create          :create_driver_tracking_status_record!
  #after_create          :mark_spot_vehicle_if_adhoc
  after_create          :set_vehicle_subscription
  after_create          :trigger_analytics_job_for_analytics_challan
  after_destroy         :create_delete_analytics_job
  after_create          :trigger_consent_request
  before_update         :recompute_rate
  after_update          :trigger_consent_request, :if => Proc.new{ |c| c.driver1_id_previously_changed? }
#  after_update          :trigger_analytics_job_for_analytics_challan
  validates_presence_of :number, message: "^VHC/LR# should be provided", if: Proc.new { |c| !c.new_record? || (requestable.is_a?(Lr) && requestable.outsourced?) }

  validates_presence_of :attr_vehicle_number, :if => Proc.new { |c| c.is_creation_form.present? && c.is_full_load && !c.service_provider.shipx_customer? }, :message => "^Vehicle Number can't be blank"
  validates_presence_of :driver1_id, :if => Proc.new { |c| c.is_creation_form.present? && c.is_full_load && !c.service_provider.shipx_customer? }, :message => "^Driver details can't be blank"
  validate              :validate_vehicle_number_format, if: Proc.new { |r| r.attr_vehicle_number.present? }
  validate              :check_for_vehicle_category, if:  Proc.new { |c| c.new_record? || c.changed? && c.changes['vehicle_id'].present?}
  validates             :distance_ran, :numericality => { :greater_than_or_equal_to => 0 }, if:  Proc.new { |c| c.changed? && c.changes['odometer_end'].present?}
  validate              :check_for_vehicle_inspection, on: :create
  validate              :extended_validation_on_create_challan, on: :create
  validate              :extended_validation_on_update_challan, on: :update
  validate              :check_for_vehicle_inspection, on: :update, if: Proc.new { |c| c.changed? && c.changes['vehicle_id'].present? }
  validate              :validate_vendor_attached_vehicles,  if: Proc.new{|c| c.vehicle_id_changed? && c.vehicle.present?}
  after_create          :set_number_if_required
  extend_properties_with :challan_analytics_refs, default: Hash[ [ [:analytics_ref1, :ref1], [:analytics_ref2, :ref2] ] + (3..20).map{|i| ["analytics_ref#{i}".to_sym, nil]} ], participants: :participants
  #extend_properties_with :provision_extended_properties, default: {can_custom_revise_provision: false}, participants: :participants
  extend_properties_with :challan_track_driver_location, default: {can_track_driver_location: true, tracking_interval_in_mins: "30"}, participants: :participants
  extend_properties_with :challan_extended_properties, default: { extn_can_print: true}, participants: :participants

  attr_accessor         :attr_vehicle_number, :attr_engine_number, :attr_chasis_number,
                        :attr_permit_number, :attr_insurance_number, :attr_insurance_with,
                        :is_creation_form, :delivered_with_exception, :current_user_id, :is_pod_copy_received,
                        :attr_gps_device_id

  acts_as_xapian        :texts =>  [:number, :consignor_company_name, :consignee_company_name, :service_provider_name, :shipper_name,
                                    :consignor_city_and_state, :consignee_city_and_state, :readable_state, :request_number, :searchable_vehicle_registration_number,
                                    :gps_identifier, :gps_enabled, :gps_service_provider_code, :gps_service_provider_name, :procured_for, :driver1_mobile_number, :driver1_name],
                        :terms =>  [[:service_provider_id_to_s, "T", "service_provider"],
				    [:shipper_id_to_s, "C", "customer"]
				   ]

  def fetch_avos_for(_vehicle_or_name, _action_side, c_id, sp_id, shipper_ids, duration_in_months=1)
    _vehicle_id, _name = _vehicle_or_name.is_a?(Vehicle) ? [_vehicle_or_name.try(:id), nil] : _vehicle_or_name.is_a?(String) ? [nil, _vehicle_or_name] : []
    return [] if _vehicle_id.blank? && _name.blank?

    avs = AttachedVehicleOrder.joins(:attached_vehicle, :invoice)
    avs = _name.present? ? avs.where('attached_vehicles.name = ?', _name) : avs.where('attached_vehicles.vehicle_id = ?', _vehicle_id)
    avs = avs.where('attached_vehicles.truck_category_id = ?', truck_category_id)
    if _action_side == SELL_SIDE
      avs = avs.where('attached_vehicles.service_provider_id = ? AND attached_vehicles.service_receiver_id in (?)', c_id, shipper_ids)
    elsif _action_side == BUY_SIDE
      avs = avs.where('attached_vehicles.service_receiver_id = ? AND attached_vehicles.service_provider_id = ?', c_id, sp_id)
    end
    avs.where('invoices.status not in (?) AND invoices.invoice_date > ?', [Invoice::REJECTED, Invoice::SUBMITTED, Invoice::CLOSED], Time.now - duration_in_months.months)
  end

  def procured_for
    requestable_for_billing.try(:number)
  end

  def request_number
    request.try(:reference_number)
  end

  def primary_requestable_type
    primary_requestable.is_a?(Manifest) ? Manifest.to_s : Lr.to_s
  end

  def primary_requestable_id
    primary_requestable.try(:id)
  end

  def company
    @company ||= shipper
  end

  def driver1_license_number
    driver1.try(:license)
  end

  def driver1_name
    driver1.try(:name)
  end

  def driver1_mobile_number
    driver1.try(:mobile_number)
  end

  def product_category_ids
    @product_category_ids ||= requestable_for_billing.respond_to?(:product_category_ids) && requestable_for_billing.try(:product_category_ids) || []
  end

  def credit_or_debit_notes
    ssos = supplementary_service_orders.select{|sso| sso.is_credit_debit_service?}
    notes = ssos.map{|sso| sso.customer_supplementary_service_order_bill.present? ? sso.customer_supplementary_service_order_bill : sso.vendor_supplementary_service_order_bill}.map{|sobill| sobill.invoice}.sort_by(&:created_at)
  end 
# iQuote related methods -- start
# iQuote related methods -- end

  def line_item_unit_type
    @unit_type ||= requestable_for_billing.line_item_unit_type
  end

  def number_of_packages
    @packages ||= requestable_for_billing.try(:number_of_packages)
  end

  def number_of_packages_for(product_category_id)
    requestable_for_billing.number_of_packages_for(product_category_id)
  end

  def contents
    return @contents unless @contents.nil?
    _requestable = requestable_for_billing.presence || requestable
    @contents = _requestable.contents if _requestable.respond_to?(:contents)
    if @contents.blank? && _requestable.respond_to?(:parent_lr) && _requestable.parent_lr.present?
      @contents = _requestable.parent_lr.display_lr_contents if (_requestable.parent_lr.request_rto? || _requestable.parent_lr.rto_request_event.present?)
    end
    @contents = @contents.presence || []
  end

  def contents_for(product_category_id)
    contents.select { |c| c.product_category_id == product_category_id }
  end

  def requestable_distance
    requestable_for_billing.presence.try(:distance) 
  end

  def distance
    @d = requestable_distance.to_f > 0.0 ? requestable_distance : super
  end

  def distance_with_no_precision
    distance.present? ? distance.round : 0
  end

  def vehicle_placed?
    return @vehicle_placed_bool if @vehicle_placed_fetched
    @vehicle_placed_fetched = true
    @vehicle_placed_bool = events.where(event_type: Event::VEHICLE_PLACED).exists?
  end

  def vehicle_placed_event
    events.where(event_type: Event::VEHICLE_PLACED).first
  end

  def vehicle_placed_time
    events.where(event_type: Event::VEHICLE_PLACED).where('description like ?',"Vehicle #{vehicle_number} is Placed.%").last.try(:occurred_at)
  end

  def transport_order_reference
    "VHC #{number}"
  end

  def summary_with_delivery
    summary.to_s.tap do |s|
      if !canceled? && delivered_at.present?
        s << " / Delivered on #{TranstechHelper.notify_date(delivered_at)}"
        s << " / #{vehicle_number}" if vehicle_number.present?
      end
    end
  end

  def origin
    extn_attr "origin" do 
      v = consignor_address.try(:full_name).presence || "#{consignor_city},#{consignor_state}"
      [ v , v.present? ]
    end
  end

  def destination
    extn_attr "destination" do 
      v = consignee_address.try(:full_name).presence || "#{consignee_city},#{consignee_state}"
      [v , v.present?]
    end
  end

  def assign_service_lane
    Lr.transaction do
    self.service_lane = get_service_lane.first.presence || lane_from_requestable
      self.service_lane.present? ? save! : notify_service_lane_exception
      self.service_lane.present?
    end
  end

  def selectable_event_types
    EventMasterRecord.selectable_by_type('Challan').where(name: eligible_event_types)
  end

  def record_pod_and_update(attrs={})
    TransportOrder.shipx_transaction do
      raise ShipxException.new("Trip already Delivered/Canceled", self) if delivered? || canceled?
      self.update_attributes!(merge_attributes_delivery(attrs))
      _number = requestable_for_billing.number if requestable_for_billing.respond_to?(:number)
      e_description = "#{_number} Delivered"
      self.events.create!(:creator_id => current_user_id,
                          :event_type => Event::DELIVERED,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::DELIVERED).try(:id),
                          :occurred_at => self.delivered_at,
                          :reported_by => delivery_reported_by,
                          :event_location => delivered_at_location, :description => e_description,
                          :temperature => temperature,
                          :lat => delivery_lat, :lng => delivery_lng
                          )
      process_attached_vehicle
      update_additional_hours if delivered?
      if record_utilization?
        if SidekiqWorker.is_worker_active?(PopulateVehicleUtilizationForChallanWorker)
          Rails.logger.info("Challan---record_pod_and_update---PopulateVehicleUtilizationForChallanWorker---")
          PopulateVehicleUtilizationForChallanWorker.perform_async(self.id)
        else
          Rails.logger.info("Challan---record_pod_and_update---DelayedJob---")
          self.send_later(:populate_vehicle_utilization!)
        end        
      end
      request = requestable.is_a?(Request) ? requestable : request
      if request.present? && request.consignments_created? && request.all_lrs_delivered_or_canceled?
        request.update_attributes!(:status => Request::CLOSED)
        response.close! if response.present?
      end
      close_driver_tracking_status_records! if delivered? # let us do ASAP!
      #testcase1
      
      #sidekiq
      if SidekiqWorker.is_worker_active?(CreateCostRevenueRequestWorker)
        CreateCostRevenueRequestWorker.perform_async(self.class.name,self.id) if requestable.present?
      else
        send_later :create_cost_revenue_for_requestable if requestable.present?
      end
      if gps_device.present? && events.where(event_type: Event::DISPATCHED).present?
        if SidekiqWorker.is_worker_active?(TriggerGpsDeliveryEventForChallanWorker)
          Rails.logger.info("Challan---record_pod_and_update---TriggerGpsDeliveryEventForChallanWorker---")
          TriggerGpsDeliveryEventForChallanWorker.perform_in(20.seconds, self&.id)
        else
          Rails.logger.info("Challan---record_pod_and_update---DelayedJob---")
          self.send_later(:trigger_gps_delivery_event)
        end        
      end
    end
  end

  def farthest_destination_lat_lng
    transport_order_extension.try(:farthest_consignee_lat_lng).to_s.split(',').map(&:to_f) 
  end

  def update_recorded_delivery(attrs={})
    Challan.transaction do
      if check_for_duplicate_delivery_updation(attrs)
        self.update_attributes!(merge_attributes_delivery(attrs))
        self.current_location_facility_id = nil
        save!
      end
    end
  end

  def check_for_duplicate_delivery_updation(attrs)
    (
      (extract_delivery_attrs(attrs).except("current_user_id", "lr_contents_attributes", "vehicle_arrived_at_destination_at", "is_pod_copy_received", "delivered_through", "delivered_at") != extract_delivery_attrs.except("current_user_id", "vehicle_arrived_at_destination_at", "delivered_at")) ||
      ((attrs["lr_contents_attributes"] != extract_contents_attrs) && (attrs["lr_contents_attributes"] != extract_contents_attrs_min)) ||
      (DateTime.parse(attrs["delivered_at"]).strftime("%m-%e-%y %H:%M") != DateTime.parse(self.delivered_at.to_s).strftime("%m-%e-%y %H:%M")) ||
      (DateTime.parse(attrs["vehicle_arrived_at_destination_at"]).strftime("%m-%e-%y %H:%M") != DateTime.parse(vehicle_arrived_at_destination_at).strftime("%m-%e-%y %H:%M"))
    )
  end

  def record_utilization?
    (requestable.is_a?(Lr) && requestable.full_load?) || requestable.is_a?(Manifest)
  end

  def dispatch!(dispatch_attributes={}, create_event=true, manifest_id=nil)
    dispatch_attrs = dispatch_attributes.clone
    date = dispatch_attrs[:occurred_at].presence || Time.current
    dispatch_location_id = dispatch_attrs[:event_location_facility_id]
    event_master_record_id = EventMasterRecord.where(name: Event::DISPATCHED, entity_type: 'Challan').first.try(:id)
    dispatch_attrs[:event_master_record_id] = event_master_record_id
    Challan.transaction do
      if delivered?
        update_attributes!(dispatch_date: date) if dispatch_date.blank?
        events.build(dispatch_attrs).save! if create_event
      elsif require_dispatch_updates?
        _eta = compute_orig_eta(date)
        _pickup_eta = compute_pickup_expected_at(date)
        _attrs = { state: TransportOrder::DISPATCHED, dispatch_date: date, pickup_expected_at: _pickup_eta, original_eta: _eta, current_eta: compute_current_eta(_eta) }
        _attrs[:current_location_facility_id] = nil if void_current_location_facility?(dispatch_location_id, manifest_id)
        update_attributes!(_attrs)
        if create_event
          d_event = events.build(dispatch_attrs)
          d_event.save!
        end
        if gps_device.present? && !(requestable.is_a?(Manifest) && requestable.can_record_google_api_distance?)
          if SidekiqWorker.is_worker_active?(TriggerGpsDispatchEventWorker)
            Rails.logger.info("Challan---dispatch!---TriggerGpsDispatchEventWorker---")
            TriggerGpsDispatchEventWorker.perform_in(20.seconds, self&.id, d_event&.id, d_event&.class&.name)
          else
            Rails.logger.info("Challan---dispatch!---DelayedJob---")
            self.send_later(:trigger_gps_dispatch_event, d_event)
          end
        end
      elsif current_location_facility_id.present?
        update_attributes!(current_location_facility_id: nil) if void_current_location_facility?(dispatch_location_id, manifest_id)
      end
      process_attached_vehicle unless delivered?      
      if SidekiqWorker.is_worker_active?(CreateCostRevenueRequestWorker)
        CreateCostRevenueRequestWorker.perform_async(self.class.name,self.id) if requestable.present?  && (requestable_for_billing.is_a?(Lr) || (requestable_for_billing.is_a?(Manifest) && requestable_for_billing.delivery?))
      else
        send_later :create_cost_revenue_for_requestable if requestable.present? && (requestable_for_billing.is_a?(Lr) || (requestable_for_billing.is_a?(Manifest) && requestable_for_billing.delivery?))
      end
    end
  end

  def pickup_expected_at
    read_attribute(:pickup_expected_at).presence || dispatch_date
  end

  def barcode_url
  end

  def challan_vehicle_assigned_date_via_api
    if requestable.present? && ExtensionManager.extensions_implemented?(:gps_tracking_on_challan_creation_or_updation, requestable.participants)
      challan_event = self.events.where(description: "Via API: Challan details have been added successfully.").last
      challan_event&.created_at || created_at
    end
  end

  def trigger_gps_dispatch_event(dispatch_event)
    return if skip_gps_device_disptach?
    gps_device.try(:send_dispatch_event, self)
    trigger_dispatch_notification_audit(dispatch_event)
  end

  # TODO: Need to change the dispatch word from below method LP
  def trigger_gps_challan_event(challan_event)
    return if skip_gps_device_disptach?
    gps_device.try(:send_dispatch_event, self)
    trigger_dispatch_notification_audit(challan_event)
  end

  def trigger_gps_delivery_event
    return if skip_gps_device_delivery?
    response = gps_device.try(:send_delivery_event, self)
    if response.present? && response.is_a?(Hash)
      distance = response[:trip_distance].to_f 
      update_gps_distance(distance) if distance > 0
    end
  end

  def trigger_consent_request(all_state = false)
    if all_state
      gps_device.send_consent_request(self) if consent_implemented?
    elsif dispatched? && !delivered?
      if update_implemented?
        if SidekiqWorker.is_worker_active?(SendUpdateRequestWorker)
          Rails.logger.info("Challan---trigger_consent_request---SendUpdateRequestWorker")
          SendUpdateRequestWorker.perform_async(gps_device.id, gps_device.class.name, self.id, self.class.name)
        else
          Rails.logger.info("Challan---trigger_consent_request---DelayedJob")
          gps_device.send_later(:send_update_request, self)
        end
      end
    elsif !dispatched?
      if consent_implemented?
        if SidekiqWorker.is_worker_active?(SendConsentRequestWorker)
          Rails.logger.info("Challan---trigger_consent_request---SendConsentRequestWorker")
          SendConsentRequestWorker.perform_async(
            gps_device.id,
            gps_device.class.name,
            self.id,
            self.class.name
          )
        else
          Rails.logger.info("Challan---trigger_consent_request---DelayedJob")
          gps_device.send_later(:send_consent_request, self)
        end
      end      
    end
  end

  def trigger_gps_reached_destination_event
    gps_device.try(:send_gps_reached_destination_event, self) if reached_destination_implemented?
  end

  def consent_implemented?
    gps_device.present? && gps_device.try(:consent_implemented?)
  end

  def update_implemented?
    gps_device.present? && gps_device.try(:update_implemented?)
  end

  def skip_gps_device_disptach?
    gps_device.blank? || gps_device.skip_dispatch_update?
  end

  def skip_gps_device_delivery?
    gps_device.blank? || gps_device.skip_delivery_update?
  end

  def reached_destination_implemented?
    gps_device.present? && gps_device.try(:reached_destination_implemented?) 
  end

  def gps_device
    @gps_device ||= transport_order_extension.try(:gps_device)
  end

  def invoice_trigger_state
    return @invoice_trigger_state unless @invoice_trigger_state.nil?
    if dispatched?
      @invoice_trigger_state = Contract::WHEN_TO_INVOICE_OPTION_DISPATCHED
    elsif !canceled? && requestable_for_billing.present? && requestable_for_billing.respond_to?(:invoice_trigger_state)
      if delivered? && requestable_for_billing.is_a?(Lr) && requestable_for_billing.request_rto?
        @invoice_trigger_state = Contract::WHEN_TO_INVOICE_OPTION_DELIVERED
      else
        @invoice_trigger_state = requestable_for_billing.invoice_trigger_state 
      end
    end

    @invoice_trigger_state
  end

  def epod_verified?
    requestable_for_billing.respond_to?(:epod_verified?) ? requestable_for_billing.epod_verified? : super
  end

  def pod_applicable?
    requestable_for_billing.respond_to?(:pod_applicable?) ? requestable_for_billing.pod_applicable? : super
  end

  def primary_lr
    requestable if requestable.is_a?(Lr)
  end

  def update_last_event_at!
    #primary_lr.update_last_event_at! if primary_lr.present?
    requestable_for_billing.update_last_event_at! if requestable_for_billing.is_a?(Lr)
  end

  def allow_attached_vehicle_odometer_and_hours_update?
    avo = self.attached_vehicle_order
    if avo.present?
      provided_vehicle_avo = parent_lrs.map { |lr| lr.attached_vehicle_order }.compact.first
      if (avo.invoice.present? && !avo.invoice.editable?) ||
          (provided_vehicle_avo.present? &&
           provided_vehicle_avo.invoice.present? &&
           !provided_vehicle_avo.invoice.editable?)
        return false
      end
    end
    return true
  end

  def generate_pdf_and_send_all_lrs_email(email_ids, current_company, current_user)
    email_subject = "Challan Number #{self.number} LR Prints"
    attachments = Hash.new
    stringio = Zip::OutputStream.write_buffer do |zio|
      self.requestable.lrs.each do |lr|
        lr.generate_barcode
        print_template_name = lr.print_template(current_company)
        file_name ="#{lr.number}.pdf"
        companies = [lr.original_shipper_id, lr.shipper_id, lr.service_provider_id].compact

        attachments[file_name] = PdfHelper.generate_pdf(print_template_name, lr.print_xml, companies, lr.provided_service_name)

        zio.put_next_entry(file_name)
        zio << attachments[file_name]
      end
    end
    stringio.rewind
    binary_data = stringio.sysread
    zip_name = "TRIP " + self.number + " LR Prints.zip"
    NotificationMailer.mail_with_attachments(self,email_ids, email_subject, nil, {zip_name => binary_data}).deliver!
    create_general_event({description: "LR's emailed to: #{email_ids.join(', ')}", reported_by: current_user.name, creator_id: current_user.id })
  end

  def gps_xml
    _proc = Proc.new do |op, rec|
    end

    methods = [:id, :number, :vehicle_number,  :service_provider_name, :service_provider_code, :driver1_name, :driver1_mobile_number,
                :gps_identifier, :eta, :original_eta, :dispatch_time, :requestable_number]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], root: 'challan')
  end

  def gps_identifier
    gps_device.try(:identifier)
  end

  def gps_enabled
    gps_device.present? ? "gps_enabled" : "gps_not_enabled"
  end

  def gps_device_id
    gps_device.try(:id)
  end

  def gps_service_provider_name
    gps_device.try(:service_provider_name)
  end

  def gps_service_provider_code
    gps_device.try(:service_provider_code)
  end

  def gps_device_display_name
    gps_device.try(:display_name)
  end

  def eta
    current_eta.presence || (requestable_for_billing.try(:respond_to?, :current_eta) && requestable_for_billing.current_eta)
  end

  def record_delivery(attrs={})
    Challan.transaction do
      if requestable.is_a?(Lr) && requestable.full_load? && requestable.outsourced?
        attrs = extract_delivery_attrs(attrs)
        attrs = extract_delivery_seal_attrs(attrs) if requestable.seal_number_required? && !attrs.key?("is_seal_intact")
        requestable.record_delivery(attrs.with_indifferent_access)
      else
        raise ShipxException.new("Invalid Challan", self)
      end
    end
  end

  def extract_delivery_seal_attrs(attrs)
    { is_seal_intact: attr_seal_intact,
      is_seal_mismatch: attr_seal_mismatch,
      actual_seal_number: attr_actual_seal_number
    }.merge(attrs).stringify_keys
  end

  def record_return_and_update(attrs={})
    TransportOrder.shipx_transaction do
      self.update_attributes!(merge_attributes_return(attrs))
      process_attached_vehicle
      if record_utilization?
        if SidekiqWorker.is_worker_active?(PopulateVehicleUtilizationForChallanWorker)
          Rails.logger.info("Challan---record_return_and_update---PopulateVehicleUtilizationForChallanWorker---")
          PopulateVehicleUtilizationForChallanWorker.perform_async(self.id)
        else
          Rails.logger.info("Challan---record_return_and_update---DelayedJob---")
          self.send_later(:populate_vehicle_utilization!)
        end        
      end
      if request.present? && request.consignments_created? && request.all_lrs_delivered_or_canceled?
        request.update_attributes!(:status => Request::CLOSED)
        response.close! if response.present?
      end
      close_driver_tracking_status_records! if delivered? || closed?# let us do ASAP!
      if SidekiqWorker.is_worker_active?(CreateCostRevenueRequestWorker)
        CreateCostRevenueRequestWorker.perform_async(self.class.name,self.id) if requestable.present?
      else
        send_later :create_cost_revenue_for_requestable if requestable.present?
      end
      if gps_device.present? && events.where(event_type: Event::DISPATCHED).present?
        if SidekiqWorker.is_worker_active?(TriggerGpsDeliveryEventForChallanWorker)
          Rails.logger.info("Challan---record_return_and_update---TriggerGpsDeliveryEventForChallanWorker---")
          TriggerGpsDeliveryEventForChallanWorker.perform_in(20.seconds, self.id)
        else
          Rails.logger.info("Challan---record_return_and_update---DelayedJob---")
          self.send_later(:trigger_gps_delivery_event)
        end        
      end
    end
  end

  def master_lr
    primary_lr
  end

  def update_gps_device_id(new_gps_device_id)
    Challan.shipx_transaction do
      update_gps_device_id!(new_gps_device_id)
    end
  end

  def update_gps_device_id!(new_gps_device_id)
    Challan.transaction do
      extn = transport_order_extension.presence || self.build_transport_order_extension
      extn.gps_device_id = new_gps_device_id
      extn.save!
    end
  end

  def update_pan_number!(pan_number)
    Challan.transaction do
      extn = transport_order_extension.presence || self.build_transport_order_extension
      extn.vendor_pan_number = pan_number
      extn.save!
    end
  end

  def can_edit_gps_id?
    state == CREATED
  end

  def all_events(user)
    evnts = events
    delivery_event = evnts.detect { |e| e.event_type == Event::DELIVERED }
    evnts = evnts.reject { |e| Lr::INTERNAL_DISPLAY_EVENT_TYPES.include?(e.event_type) && e.occurred_at > delivery_event.occurred_at } if delivery_event.present?
    evnts.sort_by(&:occurred_at)
  end

  def sync_lr_data
    #testcase1
    
    #sidekiq
    
    if SidekiqWorker.is_worker_active?(RecomputeWeightedWorker)
      RecomputeWeightedWorker.perform_async(self.id)
    else
      self.send_later(:recompute_weight_based_on_lrs)
    end
  end

  # def recompute_weight_based_on_lrs
  #   Challan.transaction do
  #     return unless requestable.is_a?(Request)

  #     case requestable_for_billing
  #     when Lr       then ch_lrs = [requestable_for_billing]
  #     when Manifest then ch_lrs = requestable_for_billing.lrs
  #     else               ch_lrs = []
  #     end

  #     return if ch_lrs.blank?

  #     wt_measure      = weight_measure.presence || ch_lrs.first.weight_measure
  #     total_weight    = ch_lrs.sum { |lr| lr.send("weight_in_#{wt_measure.downcase}").to_f }
  #     number_of_items = ch_lrs.sum { |lr| lr.number_of_packages.to_f }

  #     _trip_order = requestable_for_billing.is_a?(Manifest) ? requestable_for_billing.trip_order : nil
  #     [self, _trip_order].compact.each do |_to|
  #       _to.update_attributes!(weight_measure: wt_measure, weight: total_weight, extn_attrs: nil, number_of_pieces: "#{number_of_items.to_i} Items")
  #     end
  #   end
  # end

  def populate_vehicle_utilization!
    return unless record_utilization? &&
          requestable.present? && requestable.respond_to?(:weight_utilized)

    if vehicle_utilization.present?
      vehicle_utilization.update_attributes!(weight_capacity: requestable.weight_capacity,
                                             weight_utilized: requestable.weight_utilized,
                                             volume_capacity: requestable.volume_capacity,
                                             volume_utilized: requestable.volume_utilized,
                                             chargable_weight_utilized: requestable.chargable_weight_utilized)
    else
      self.create_vehicle_utilization!(lane_id: requestable.utilization_lane_id,
                                       weight_capacity: requestable.weight_capacity,
                                       weight_utilized: requestable.weight_utilized,
                                       volume_capacity: requestable.volume_capacity,
                                       volume_utilized: requestable.volume_utilized,
                                       chargable_weight_utilized: requestable.chargable_weight_utilized)
    end
  end

  def temperature_controlled?
    return @temperature_controlled unless @temperature_controlled.nil?
    @temperature_controlled = truck_category.try(:temperature_controlled?) 
  end

  def actual_distance
    self.distance_ran || distance
  end

  def other_dispatched_challans
    c = []
    unless vehicle_id.blank?
      all_dispatched = Challan.where("state NOT IN ('#{TransportOrder::DELIVERED}', '#{TransportOrder::CANCELED}', '#{TransportOrder::CREATED}')").where('attached_vehicle_id <> ?', 'NULL').where(shipper_id: shipper_id).where(vehicle_id: vehicle_id)
      all_dispatched.each do |challan|
        c << challan if (challan.id != self.id)
      end
    end
    return c
  end

  def check_for_vehicle_category
    return unless self.shipper.try(:validate_vehicle_type?)
    _vehicle = Vehicle.find_by_id(vehicle_id) if vehicle_id.present?
    _vehicle = Vehicle.where("registration_number = ?", attr_vehicle_number).first if _vehicle.blank? && attr_vehicle_number.present?
    input_veh_type_id = _vehicle.try(:truck_category_id)
    return unless input_veh_type_id.present?

    veh_category_id  = self.request.try(:truck_category_id)
    errors.add(attr_vehicle_number, "^Category #{_vehicle.truck_category_name} of #{_vehicle.try(:registration_number)} doesn't match") if veh_category_id.present? && input_veh_type_id != veh_category_id
  end

  def increment_print_count!
    self.print_count = print_count.to_i + 1
    save!
  end

  def print_template(current_company=nil)
    'challan_print'
  end

  def email_template(current_company=nil)
    'challan_email'
  end

  def print_xml

    _to_charge_notes = Proc.new do |op, rec|
      rec.get_charge_line_items.each do |cl|
        op[:builder].tag!(cl.description.gsub(/[ ,_]/, '-'), cl.display_sanitized_notes) if cl.notes.present?
      end
      to_xml(skip_instruct: true, only: {})
    end

    _to_charges = Proc.new do |op, rec|
      rec.charges.each do |k, v|
        op[:builder].tag!(k.gsub(/[ ,_\/]/, '-'), v)
      end
      rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_to_charge_notes], root: 'notes')
    end

    _to_operation  = Proc.new do |op, rec|
      op[:builder].tag!('vendor-code', service_provider_code)
      op[:builder].tag!('vendor-name', service_provider_name)
      op[:builder].tag!('vendor-address', service_provider.try(:primary_facility).try(:short_address))
      op[:builder].tag!('vehicle-number', vehicle.try(:registration_number))
      op[:builder].tag!('chasis-number', vehicle.try(:chasis_number))
      op[:builder].tag!('vehicle-type', truck_category.try(:name))
      op[:builder].tag!('engine-number', engine_number)
      op[:builder].tag!('truck-max-weight', truck_category.try(:max_weight).try(:to_s))
      op[:builder].tag!('truck-weight-in-tonnes', requestable.try(:weight_in_tonnes))
      op[:builder].tag!('truck-body-type', truck_category&.truck_type&.name)
    end

    payment_methods =  [:payment_type, :payment_mode, :notes]

    payments_proc = Proc.new do |op, rec|
      op[:builder].tag!('amount', TranstechHelper.notify_price(rec.amount))
      op[:builder].tag!('payment-date', TranstechHelper.notify_date_without_time(rec.payment_date))
      op[:builder].tag!('payment-ref1-name', rec.ref1_name)
      op[:builder].tag!('payment-ref1', rec.ref1)
      op[:builder].tag!('payment-ref2-name', rec.ref2_name)
      op[:builder].tag!('payment-ref2', rec.ref2)
      op[:builder].tag!('payment-ref3-name', rec.ref3_name)
      op[:builder].tag!('payment-ref3', rec.ref3)
      op[:builder].tag!('payment-tds-perc', rec.tds_percentage.to_f)
      op[:builder].tag!('payment-tds-amount', rec.tds_amount.to_f)
    end

    _to = Proc.new do |op, rec|
      op[:builder].tag!('ready-for-pickup-at', TranstechHelper.notify_date(rec.ready_for_pickup_at)) 
      op[:builder].tag!('delivered-at', TranstechHelper.notify_date(rec.delivered_at))
      op[:builder].tag!('created-at', TranstechHelper.notify_date_without_time(rec.created_at))
      op[:builder].tag!('original-eta', TranstechHelper.notify_date_without_time(rec.original_eta))
      op[:builder].tag!('current-eta', TranstechHelper.notify_date_without_time(rec.current_eta))
      op[:builder].tag!('truck-category', truck_category.try(:name))
      op[:builder].tag!('display-service-name', provided_service_option.try(:name))
      op[:builder].tag!('ddst', requestable_for_billing.respond_to?(:marked_lr_as_direct_delivery?) && requestable_for_billing.marked_lr_as_direct_delivery?(rec.id))
    end
    to_methods = [:number, :summary, :barcode_url, :invoice_number, :weight, :weight_measure, :service_provider_name,
                  :consignee_display_name, :consignee_name, :consignee_address_line1, :consignee_address_line2, :consignee_address_line3,
                  :consignee_city, :consignee_state, :consignee_pin, :consignee_email, :consignee_phone,
                  :consignor_display_name, :consignor_name, :consignor_address_line1, :consignor_address_line2, :consignor_address_line3,
                  :consignor_city, :consignor_state, :consignor_pin, :consignor_email, :consignor_phone,
                  :delivered_to_contact_name, :delivery_notes, :consignor_address_text, :consignee_address_text, :shipper_id, :shipper_name,
                  :number_of_pieces, :consignment_value, :ref1, :chargable_weight, :ref2, :inventory_references, :products_desc, :delivery_branch_code]

    _stops = Proc.new do |op, rec|
      op[:builder].tag!('facility-name', rec.facility&.name)
      op[:builder].tag!('facility-code', rec.facility&.code)
    end

    _proc = Proc.new do |op, rec|
      op[:builder].tag!('delivered-at', TranstechHelper.notify_date(rec.delivered_at))
      op[:builder].tag!('created-at', TranstechHelper.notify_date_without_time(rec.created_at))
      op[:builder].tag!('original-eta', TranstechHelper.notify_date_without_time(rec.original_eta))
      op[:builder].tag!('current-eta', TranstechHelper.notify_date_without_time(rec.current_eta))
      op[:builder].tag!('truck-category', truck_category.try(:name))
      op[:builder].tag!('display-service-name', provided_service_option.try(:name))
      op[:builder].tag!('payment-mode', payment_mode.try(:titleize))
      op[:builder].tag!('tin-consignor', consignor_address.try(:tin))
      op[:builder].tag!('tin-consignee', consignee_address.try(:tin))
      op[:builder].tag!('cst-number', shipper.try(:cst_number))
      op[:builder].tag!('st-number', shipper.try(:st_number))
      op[:builder].tag!('pan-number',shipper.try(:pan_number))
      op[:builder].tag!('logo',shipper.try(:logo))
      op[:builder].tag!('sp-cst-number', service_provider.try(:cst_number))
      op[:builder].tag!('sp-st-number', service_provider.try(:st_number))
      op[:builder].tag!('sp-pan-number',service_provider.try(:pan_number))
      op[:builder].tag!('sp-logo',service_provider.try(:logo))
      op[:builder].tag!('service-provider-address-text',service_provider.try(:address_text))
      op[:builder].tag!('shipper-address-text',shipper.try(:address_text))
      op[:builder].tag!('delivery-branch-contact-details', consignee_address.try(:contact_details))
      op[:builder].tag!('total-charge', TranstechHelper.notify_price(total_charge))
      op[:builder].tag!('other-charge', TranstechHelper.notify_price(other_charge))
      op[:builder].tag!('service-tax', TranstechHelper.notify_price(service_tax))
      op[:builder].tag!('total-advance-paid', TranstechHelper.notify_price(total_advance_paid))
      op[:builder].tag!('advance-hire-amount', TranstechHelper.notify_price(advance_hire_amount))
      op[:builder].tag!('total-balance-payable', TranstechHelper.notify_price(total_balance_payable))
      op[:builder].tag!('original-requestable-number', requestable.try(:number))
      op[:builder].tag!('requestable-number', primary_requestable.try(:number))
      op[:builder].tag!('requestable-type', primary_requestable.try(:type)) if !primary_requestable.is_a?(Manifest)
      op[:builder].tag!('ready-for-pickup-at', TranstechHelper.notify_date(ready_for_pickup_at))
      op[:builder].tag!('pickup-expected-at', TranstechHelper.notify_date(pickup_expected_at))
      op[:builder].tag!('requestable-pickup-at', TranstechHelper.notify_date(requestable_pickup_at))
      op[:builder].tag!('pickup-branch', rec.pickup_branch.try(:name))
      op[:builder].tag!('dispatch-date-time', TranstechHelper.notify_date(rec.dispatch_date))
      op[:builder].tag!('fleet-owner', rec.fleet_owner)
      op[:builder].tag!('vendor-contact-details', rec.fleet_owner_contact)
      op[:builder].tag!('number-of-packages', rec.number_of_packages)
      op[:builder].tag!('lr-numbers', rec.primary_requestable.is_a?(Lr) ? rec.primary_requestable.try(:number) : (rec.primary_requestable.try(:lrs).map(&:number).join(', ') if rec.primary_requestable.try(:lrs).present?))
      op[:builder].tag!('dispatched-by', first_dispatch_event&.reported_by.presence || first_dispatch_event&.creator&.name)
      op[:builder].tag!('origin-facility-name', rec.origin_facility_full_name)
      op[:builder].tag!('destination-facility-name', rec.destination_facility_full_name)
      if rec.requestable.is_a?(Manifest)
        op[:builder].tag!('trip-creator-name', rec.requestable.creator&.name)
        op[:builder].tag!('trip-barcode-url', rec.requestable.barcode_url)
        op[:builder].tag!('trip-type', rec.requestable.procurement_type)
        op[:builder].tag!('operation-type', rec.requestable.operation_type)

        _tr_stops = rec.requestable.tracking_stops
        _tr_stops.each { |hash| hash.keys.each { |k| hash[k] = TranstechHelper.notify_date(hash[k]) if hash[k].is_a?(Time) }}
        _tr_stops.to_xml(builder: op[:builder], procs:[_stops], skip_instruct: true,  root: 'stops')
      end
      rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_to_charges], root: 'charges') if rec.get_charge_line_items.present?
      payments.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: payment_methods, procs:[payments_proc])
      parent_lrs_only = parent_lrs.present? ? parent_lrs.select{|to| to.is_a?(Lr)} : nil
      parent_lrs_only.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: to_methods, procs:[_to], root: 'lrs') if parent_lrs_only.present?
      rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: [:sub_manifests,:display_lane_name, :total_advance_paid, :total_balance_payable, :weight_utilization_percentage], procs:[_to_operation], root: 'operation_summary')
    end

    methods = [ :number, :summary, :barcode_url, :invoice_number, :weight, :weight_measure, :service_provider_name,
                :consignee_display_name, :consignee_name, :consignee_address_line1, :consignee_address_line2, :consignee_address_line3,
                :consignee_city, :consignee_state, :consignee_pin, :consignee_email, :consignee_phone,
                :consignor_display_name, :consignor_name, :consignor_address_line1, :consignor_address_line2, :consignor_address_line3,
                :consignor_city, :consignor_state, :consignor_pin, :consignor_email, :consignor_phone,
                :delivered_to_contact_name, :delivery_notes, :consignor_address_text, :consignee_address_text, :shipper_id, :shipper_name,
                :number_of_pieces, :consignment_value, :ref1, :chargable_weight, :vehicle_number, :engine_number,
                :chasis_number, :permit_number, :insurance_number, :insurance_with, :driver_name, :driver1_license_number, :driver_mobile_number,
                :driver2_name, :driver2_license_number, :driver2_mobile_number, :managed_by_branch_name, :seal_number, :print_count]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], root: 'challan')
  end

  def consignment_value
    primary_requestable.respond_to?(:consignment_value) && primary_requestable.consignment_value || read_attribute(:consignment_value)
  end

  def delivery_ba_name
    self.service_provider_name
  end

  def driver2_name
    @driver2_name ||= driver2.try(:name)
  end

  def driver2_mobile_number
    @driver2_mobile_number ||= driver2.try(:mobile_number)
  end

  def sub_manifests
    return {} unless primary_requestable.respond_to?(:sub_manifests)
    Hash.new.compare_by_identity.tap do |charges_hash|
      primary_requestable.sub_manifests.each_with_index do |sm, index|
        charges_hash['sub_manifest']={sno: index+1,no: sm.display_number,date: TranstechHelper.notify_date_without_time(sm.created_at),origin: sm.origin,destination: sm.destination,lrs: sm.lrs_count,pkgs: sm.lrs_total_items,weight: sm.lrs_total_weight,freight: sm.lrs_total_weight,weight_in_kgs: sm.lrs_total_weight_in_kgs,chargable_weight_in_kgs: sm.lrs_total_chargable_weight_in_kgs}
      end
    end
  end

  def display_lane_name
    primary_requestable.lane_name if primary_requestable.respond_to?(:lane_name)
  end

  def total_weight
    trip_weight  = []
    manifest = self.request.try(:requestable)
    manifest.lrs.map {|lr| lr.lr_contents.map {|lc| trip_weight << lc.weight }} if manifest.lrs.present?
    trip_weight = trip_weight.map(&:to_f)
    return trip_weight
  end

  def weight_utilization_percentage
    ((primary_requestable.weight_utilized.to_f/primary_requestable.weight_capacity.to_f)*100).round(2) if primary_requestable.try(:weight_capacity).to_f > 0
  end

  def driver2_license_number
    @driver2_license_number ||= driver2.try(:license)
  end

  def add_lrs_to_trip_by_challan(lrs, facility_id)
    return nil if lrs.blank? && facility_id.blank?
    lrs.map{|lr| lr.update_attributes!(from_challan_id: nil)}
    find_trip_by_challan.add_lrs_with_exception(lrs.map(&:id), facility_id)
  end

  def add_lr_to_trip(lr, user)
    TransportOrder.transaction do 
      lr.update_attributes!(from_challan_id: self.id, request_id: requestable.try(:id))
      flag = lr.create_and_record_pickup_if_required(user)
      raise ShipxException.new(lr.errors.messages[:base].present? ? "#{lr.errors.messages[:base].last}" :"Unable to add LR", self) unless flag
      sync_lr_data
    end
  end

  def find_or_create_trip_by_challan(lane_id=nil)
    find_trip_by_challan || create_trip_by_challan!(lane_id)
  end

  def find_trip_by_challan
    shipper.manifests.where(from_challan_id: self.id).first
  end

  def create_trip_by_challan!(lane_id=nil)
    Challan.transaction do 
      lane = Lane.find_by_id(lane_id) if lane_id.present?
      lrs = Lr.where(from_challan_id: self.id, state: TransportOrder::CREATED).all
      lane = find_lane_by_lrs(lrs.first) if lane.blank?
      raise ShipxException.new("Unable to find lane to create Trip.", self) if  lane.blank?
      manifest = shipper.manifests.create!(:provided_service_option_id => shipper.default_manifest_service_option_id(lane.id),
                                           :lane_id => lane.id, :vehicle_number => vehicle_number, :manifest_date => Time.now,
                                           :truck_category_id => truck_category_id, :from_challan_id => self.id)
      lrs.map{|lr| lr.update_attributes!(from_challan_id: nil)}
      manifest.add_lrs_with_exception(lrs.map(&:id), lrs.first.try(:consignee_address_id).presence || manifest.creator.facility_id)
      manifest
    end
  end

  def find_lane_by_lrs(lr)
    return nil if lr.blank?
    lr = lr.dup
    lr.current_location_facility_id = lr.serving_facility_at_origin_id if lr.current_location_facility_id.blank?
    shipper_lanes = shipper.lanes.joins(:lane_services)
    lrs_lane      = shipper_lanes.where(is_delivery_lane: true, is_operation_lane: true, shipper_id: lr.shipper_id, vehicle_request_only: false)
                                 .where("lane_services.provided_service_option_id = ?", lr.provided_service_option_id)
    lrs_lane      = lrs_lane.where(is_outsourced_delivery_lane: false) if lr.service.ftl_service? && !lr.outsourced_lr?
    _orig_coordinate_ids = Coordinate.where(coordinatable_type: 'Facility').
                                      where(coordinatable_id: [lr.consignor_address_id, lr.consignor_address.try(:inventory_facility_id)].compact).
                                      pluck(:id)
    _dest_coordinate_ids = Coordinate.where(coordinatable_type: 'Facility').
                                      where(coordinatable_id: [lr.consignee_address_id, lr.consignee_address.try(:inventory_facility_id)].compact).
                                      pluck(:id)

    lrs_lane = lrs_lane.sort_by do |lane|
      case
      when _orig_coordinate_ids.include?(lane.origin_coordinate_id) && !lane.origin_region? then 10
      when _dest_coordinate_ids.include?(lane.destination_coordinate_id) && !lane.destination_region? then 20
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

  def create_driver_tracking_status_record!
    return if active_driver_tracking_statuses.present?
    DriverTrackingStatus.create!(driver_id: driver1_id.presence || driver2_id.presence,
                                 challan_id: self.id, 
                                 driver_number: driver_mobile_number.presence || driver2_mobile_number,
                                 tracking_status: DriverTrackingStatus::CREATED)
  end

  def close_driver_tracking_status_records!
    driver_tracking_statuses.where('tracking_status <> ?', DriverTrackingStatus::CLOSED).map(&:close!)
  end

  def tracking_started?
    driver_tracking_statuses.detect(&:tracking_started?).present?
  end

  def mark_tracking_started!
    Challan.transaction do
      _dtses = driver_tracking_statuses.reject(&:closed?)
      if _dtses.blank?
        dts = create_driver_tracking_status_record!
        dts.start_tracking! if dts.present?
      else
        _dtses.reject(&:tracking_started?).map(&:start_tracking!)
      end
    end
  end

  def active_driver_tracking_statuses
    driver_tracking_statuses.reject(&:closed?)
  end

  def requestable_pickup_branch_id
     case requestable
     when Manifest then requestable.origin_facility_id
     when Request then requestable.booked_response.try(:serving_facility_id)
     when Lr then requestable.serving_facility_at_origin_id
     end
  end

  def requestable_pickup_at
     case requestable
     when Manifest then requestable.manifest_date
     when Request then requestable.ready_for_pickup_at
     when Lr then requestable.ready_for_pickup_at
     end
  end

  def find_last_location
    location_events = self.events.where(event_type: Lr::EXTERNAL_TRACKING_EVENT_TYPES).to_a
    requestable_evnts = requestable.events.where(event_type: Lr::EXTERNAL_TRACKING_EVENT_TYPES)
    location_events += requestable_evnts if requestable_evnts.present?

    if location_events.present?
      location_events.sort! {|a,b| b <=> a}
      return (location_events.first.event_location_facility.present? ? location_events.first.event_location_facility.try(:company_and_city_name) : location_events.first.event_location)
    end
    return ""
  end

  def modify_vehicle_detail(attrs)
    return false if attrs[:vehicle_number].match(Vehicle::VEHICLE_NUMBER_FORMAT).blank? || attrs[:driver1_id].blank?
    flag = true
    Challan.transaction do
      if attrs[:driver1_id] != self.driver1_id
        flag = update_attributes!(driver1_id: attrs[:driver1_id]) && flag
        driver_tracking_statuses.map(&:destroy)
        reload
        flag = create_driver_tracking_status_record! && flag
      end
      if attrs[:driver2_id] != self.driver2_id
        update_attributes!(driver2_id: attrs[:driver2_id])
      end
      v = find_or_create_vehicle(attrs[:vehicle_number])
      if v.present? && v.id != self.vehicle_id
        self.vehicle.record_availability!(status: VehicleAvailability::AVAILABLE) if self.vehicle.vehicle_availability.present?
        flag = v.update_attributes!(:owners_name => fleet_owner) && flag
        self.vehicle = v
        self.attached_vehicle_id = nil if self.attached_vehicle_id.present?
        # Update availability
        v.record_availability!(status: VehicleAvailability::BOOKED) if v.vehicle_availability.present?
        add_attached_vehicle_id(v)
        flag = self.save! && flag
      end
    end
    flag
  end

  def challan_attached_vehicle_list
    avo = AttachedVehicle.where(service_provider_id: service_provider_id, service_receiver_id: shipper_id)
    if is_pickup_trip
      avo = avo.where("attached_vehicles.is_pickup_vehicle = ?", is_pickup_trip)
    elsif is_delivery_trip
      avo = avo.where("attached_vehicles.is_delivery_vehicle = ?", is_delivery_trip)
    elsif is_feeder_trip
      avo = avo.where("attached_vehicles.is_feeder_vehicle = ?", is_feeder_trip)
    elsif is_line_haul_trip
      avo = avo.where("attached_vehicles.is_line_haul_vehicle = ?", is_line_haul_trip)
    end
    avo = avo.where("attached_vehicles.id != ?", attached_vehicle_id) if attached_vehicle_id.present?
    avo1 = avo.where("vehicle_id is not null AND starts_at <= ? AND ends_at >= ?", attached_vehicle_order_date, attached_vehicle_order_date)
    avo2 = avo.joins(:attached_vehicle_replacements).where("? BETWEEN start_date AND end_date AND is_temporary = ?", attached_vehicle_order_date, true)
    avo = AttachedVehicle.find_by_sql(avo1.to_sql + " UNION " + avo2.to_sql)
  end

  def attach_to_attached_vehicle(leased_vehicle_id)
    Challan.shipx_transaction do
      old_vehicle_number = attached_vehicle.try(:vehicle_number)
      remove_attached_vehicle
      self.attached_vehicle_id = leased_vehicle_id
      process_attached_vehicle
      description = "Attached "
      description += "vehicle changed form #{old_vehicle_number} " if old_vehicle_number.present?
      description += "to #{attached_vehicle.try(:vehicle_number)}"
      create_general_event({description: description})
    end
  end

  def fetch_lrs
    challan = self
    return [] unless challan.present?
    requestable = challan.requestable
    requestable = requestable.requestable if requestable.is_a?(VehicleOrder)

    case requestable
    when Manifest
      requestable.lrs
    when Lr
      [requestable]
    when Quote
      m = Manifest.where(from_challan_id: challan.id).first
      (m.present? && m.lrs).presence ||
         Lr.where(from_challan_id: challan.id).presence ||
         []
    else
      []
    end
  end

  def find_force_eligible_lr(lr_number, user)
    return false if lr_number.blank?
    return requestable_for_billing.find_force_eligible_lr(lr_number, user) if requestable_for_billing_is_manifest?
    return false unless self.created?

    query = Lr.where(number: lr_number,
                     service_provider_id: self.shipper_id,
                     shipper_id: requestable.shipper_id,
                     state: [TransportOrder::CREATED, TransportOrder::PICKUP_RECORDED])

    query = query.where('not exists (select 1 from manifest_lrs where lr_id = transport_orders.id and status not in (?))', ManifestLr::UNLOADED_STATUS_LIST)
    lr = query.where("current_location_facility_id is not null").last
    return nil if lr.blank? || lr.manifests.present? || lr.direct_procured?

    _origin_facilities = requestable.origin_facilities
    _origin_facilities << lr.serving_facility_at_origin
    return lr if _origin_facilities.compact.detect{|f| user.try(:has_access_to_facility?, f.try(:id)).present? }.present?
  end

  def find_force_eligible_lr_with_error_handling(lr_number, user)
    begin
       find_force_eligible_lr(lr_number, user)
    rescue => e
       errors.add(:base, e.message)
       false
     end
  end

  def trigger_dispatch_notification_audit(dispatch_event)
    get_create_notification_audit(dispatch_event, gps_device.try(:identifier), gps_device.try(:service_provider_name)) if dispatch_event.present?
  end

  def get_create_notification_audit(event, sp_name, gps_id)
    return if event.blank? || sp_name.blank? || gps_id.blank?
    gps_id_with_vendor = []
    gps_id_with_vendor << gps_id.to_s + '( ' + sp_name.to_s + ' )'
    EventBaseNotifier.create_notification_audit(event, gps_id_with_vendor, OUTBOUND_API)
  end

  def active_challans_for_vehicle
    return [] unless Rails.application.config.shipx_duplicate_trip_check.present?
    return self.challan&.active_challans_for_vehicle if self.is_a?(VehicleOrder)

    case
    when attached_vehicle.present? then attached_vehicle.active_challans.where('id <> ?', self.id)
    when vehicle.present? then vehicle.active_challans.where(shipper_id: self.shipper_id).where('id <> ?', self.id)
    else []
    end.select{|ch| !ch.outsourced_delivery_challan? && (ch.dispatched? || (ch.requestable.respond_to?(:dispatched?) && ch.requestable.dispatched?)) }
  end

  def outsourced_delivery_challan?
    self.requestable.is_a?(Manifest) && self.requestable.outsourced_delivery?
  end

# overiding notification facilities for challan
  def notify_customers
    @notify_customers ||= Company.where(:id => [shipper_id, consignor_company_id, consignee_company_id].compact.uniq).all
  end

  def origin_facilities
    [consignor_address].compact
  end

  def destination_facilities
    [consignee_address].compact
  end
# end of notification facility override

  def closed?
    delivered? || canceled? || is_closed.present?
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

  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("weight_in_#{uom}") {
      _requestable = respond_to?(:requestable_for_billing) && requestable_for_billing.presence || requestable.presence
      _requestable.respond_to?("weight_in_#{uom}") ?  _requestable.send(:"weight_in_#{uom}")  : super()
    }

    define_method("volumetric_weight_in_#{uom}") { |in_wt_per_cft = nil|
      _requestable = respond_to?(:requestable_for_billing) && requestable_for_billing.presence || requestable.presence
      _requestable.respond_to?("volumetric_weight_in_#{uom}") ? _requestable.send("volumetric_weight_in_#{uom}", in_wt_per_cft) : super(in_wt_per_cft)
    }

    define_method("chargable_weight_in_#{uom}") { |in_wt_per_cft = nil|
      _requestable = respond_to?(:requestable_for_billing) && requestable_for_billing.presence || requestable.presence
      _requestable.respond_to?("chargable_weight_in_#{uom}") ? _requestable.send("chargable_weight_in_#{uom}", in_wt_per_cft) : super(in_wt_per_cft)
    }

  end

  Request::ROAD_VOLUME_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("volume_in_#{uom}") {
      _requestable = respond_to?(:requestable_for_billing) && requestable_for_billing.presence || requestable.presence
      _requestable.respond_to?("volume_in_#{uom}") ? _requestable.send("volume_in_#{uom}") : super()
    }
  end

  def actual_chargeable_weight_in_tonnes
    _requestable = requestable_for_billing
    return 0.0 unless _requestable.respond_to?(:actual_chargeable_weight_in_tonnes)
    _requestable.try(:actual_chargeable_weight_in_tonnes).to_f
  end

  def actual_chargeable_weight_in_kgs
    _requestable = requestable_for_billing
    return 0.0 unless _requestable.respond_to?(:actual_chargeable_weight_in_kgs)
    _requestable.try(:actual_chargeable_weight_in_kgs).to_f
  end

  def actual_chargeable_weight_in_lbs
    _requestable = requestable_for_billing
    return 0.0 unless _requestable.respond_to?(:actual_chargeable_weight_in_lbs)
    _requestable.try(:actual_chargeable_weight_in_lbs).to_f
  end

  def lr_count
    requestable_for_billing.try(:lr_count).presence || 1
  end

  def existing_lr_count
     requestable_for_billing.try(:lr_count).presence || 0
  end

  def additional_stops
    requestable_for_billing.try(:additional_stops).presence || 0
  end

  def pod_propagatable_documents
    [outsourced_from_lr, requestable_for_billing].compact.uniq.select { |tr| tr.respond_to?(:record_pod_event!) }
  end

  def trip_or_lr_crated_on_challan
    return @trip_or_lr_crated_on_challan if @trip_or_lr_crated_on_challan_fetched
    @trip_or_lr_crated_on_challan_fetched = true
    @trip_or_lr_crated_on_challan = Manifest.where(from_challan_id: self.id).first.presence || 
                                       Lr.where(from_challan_id: self.id).first
  end

  def rejected_vehicle?
    in_vehicle = vehicle.presence || attr_vehicle_number.presence
    in_vehicle.present? && shipper.present? && shipper.rejected_vehicle?(in_vehicle)
  end

  def sub_rateables
    return [] unless requestable_for_billing.is_a?(Manifest)
    requestable_for_billing.lrs
  end

  def destination_facility_category_ids
    requestable_for_billing.present? ? requestable_for_billing.try(:destination_facility_category_ids).presence || [] : []
  end

  def origin_facility_category_ids
    requestable_for_billing.present? ? requestable_for_billing.try(:origin_facility_category_ids).presence || [] : []
  end

  def gps_vendor_id
    gps_device.try(:service_provider_id)
  end

  def gps_auto_tracking_required?
    gps_device.try(:auto_tracking_required?)
  end
  
  def can_track_manually?
    gps_device.present? && gps_device.try(:can_track_manually?)
  end

  def auto_track_manually
    gps_device.try(:auto_track_manually,requestable)
  end

  def requestable_for_billing
    @requestable_for_billing ||= requestable.is_a?(Request) ? trip_or_lr_crated_on_challan : requestable
  end

  def creation_event_message
    text = self.is_a?(VehicleOrder) ? "VO " : "VHC "
    text += "#{number} created "
  end

  def trip_level_billing_for_outsourced_delivery?
    provided_service_option.try(:challan_billing_for_outsourced_delivery?)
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

  def geoarc_distance
    return @geoarc_distance if @geoarc_distance.present?
    @geoarc_distance = requestable_for_billing.geoarc_distance if requestable_for_billing.is_a?(Lr) || requestable_for_billing.is_a?(Manifest)
    @geoarc_distance ||= arc.try(:length)
  end

  def facility_pair_distance
    @facility_pair_distance ||= requestable_for_billing.presence.try(:facility_pair_distance) || actual_facility_pair_distance
  end

  def google_api_distance
    requestable_for_billing.presence.try(:google_api_distance)
  end

  def facility_pair
    return @facility_pair if @facility_pair.present?
    origin_coordinate_id = consignor_address.try(:coordinate).try(:id)
    destination_coordinate_id = consignee_address.try(:coordinate).try(:id)
    @facility_pair = nil
    if origin_coordinate_id.present? && destination_coordinate_id.present?
      @facility_pair = FacilityPair.where(origin_coordinate_id: origin_coordinate_id, destination_coordinate_id: destination_coordinate_id).first
    end
    @facility_pair = @facility_pair.presence || FacilityPair.new
  end

  def actual_facility_pair_distance
    return nil unless facility_pair.try(:origin_coordinate_id).present?
    facility_pair.try(:map_distance)
  end

  def shipx_customer_id
    shipx_customer.try(:id)
  end

  def shipx_customer_name
    shipx_customer.try(:name)
  end

  def shipper_code
    shipper.try(:code)
  end

  def procured_for_type
    requestable_for_billing.presence.try(:class).try(:name)
  end

  def consignment_id 
    requestable_for_billing.is_a?(Lr) ? requestable_for_billing.try(:id) : nil
  end

  def trip_number
    requestable_for_billing_is_manifest? ? requestable_for_billing.try(:number) : nil
  end

  def trip_reference
    requestable_for_billing_is_manifest? ? requestable_for_billing.try(:reference_number) : nil
  end

  def is_pickup_trip
    requestable_for_billing_is_manifest? ? requestable_for_billing.try(:pickup?) : false
  end

  def is_line_haul_trip
    requestable_for_billing_is_manifest? ? requestable_for_billing.try(:non_feeder_line_haul?) : false
  end

  def is_feeder_trip
    requestable_for_billing_is_manifest? ? requestable_for_billing.try(:feeder?) : false
  end

  def is_delivery_trip
    requestable_for_billing_is_manifest? ? requestable_for_billing.try(:delivery?) : false
  end

  def service_option
    provided_service_option.try(:name)
  end

  def loaded_weight
    requestable_for_billing.is_a?(Manifest) ? requestable_for_billing.try(:manifest_lrs).select { |mlr| mlr.lr.number_of_pieces.to_i == requestable_for_billing.loaded_packages_for(mlr).size }.map(&:lr).sum(&:weight).to_f : 0.00
  end
 
  def lrs_weight
    requestable_for_billing.is_a?(Manifest) ? requestable_for_billing.try(:added_lrs_total_weight_in_kgs).to_f : 0.0
  end

### We don't have good way of finding gps event. So, we will just look at event with lat /lng.

  def gps_events
    events.where('lat is not null and lng is not null')
  end

  def latest_gps_event
    gps_events.try(:last)
  end

  def latest_gps_event_location_lat
    latest_gps_event.try(:lat)
  end

  def latest_gps_event_location_lng
    latest_gps_event.try(:lng)
  end

  def latest_gps_event_time
    latest_gps_event.try(:occurred_at)
  end

  def gps_events_count
    gps_events.size
  end

  def trip_duration
    dispatch_date.present? && delivered_at.present? ? delivered_at - dispatch_date : nil
  end

  def latest_event
    events.last
  end

  def latest_event_at
    latest_event.try(:occurred_at)
  end

  def latest_event_desc
    latest_event.try(:description)
  end

  def trip_lane_id
    requestable_for_billing_is_manifest? ? requestable_for_billing.try(:lane_id) : nil 
  end

  def trip_lane_name
    requestable_for_billing_is_manifest? ? requestable_for_billing.try(:lane_name) : nil 
  end

  def manifest_date
    requestable_for_billing_is_manifest? ? requestable_for_billing&.manifest_date : nil
  end

  def schedule_code
    requestable_for_billing_is_manifest? ? requestable_for_billing&.schedule_code : nil
  end

  def procurement_type
    requestable_for_billing_is_manifest? ? requestable_for_billing&.procurement_type : nil
  end

  def consignor_company_code
    consignor_company.try(:code)
  end

  def consignee_company_code
    consignee_company.try(:code)
  end

  def is_round_trip
    requestable_for_billing_is_manifest? ? requestable_for_billing.try(:lane).try(:is_round_trip?) : false
  end

  def vehicle_type
    truck_category_name
  end

  def vehicle_capacity_weight
    truck_category.try(:max_weight)
  end

  def vehicle_capacity_volume
    truck_category.try(:max_volume)
  end

  #TODO Shall we consider this with visible planned stops.
  def expected_distance_lat_lng
    destination_lat = consignee_address.try(:lat)
    destination_lng = consignee_address.try(:lng)
    source_lat = consignor_address.try(:lat)
    source_lng = consignor_address.try(:lng)

    if destination_lat.present? && destination_lng.present? &&  source_lat.present? && source_lng.present?
      source_loc = ShipX::GeoVector.new({lat: source_lat, lng: source_lng})
      destination_loc = ShipX::GeoVector.new({lat: destination_lat, lng: destination_lng})
      distance = ShipX::GeoArc.new(source_loc, destination_loc).length.to_f.round(4) 
    else
      nil
    end
  end

  def current_vehicle_location
    current_location(true)
  end

  def vehicle_at_origin_arrival_event
    return nil unless requestable_for_billing.present?
    origin_facilities_ids = requestable_for_billing_is_manifest? ? [requestable_for_billing.try(:origin_facility_id) ] : requestable_for_billing.origin_facilities.map { |f| f.id }.compact
    requestable_for_billing.events.where(event_type: [EventTypes::VEHICLE_REACHED, EventTypes::VEHICLE_PLACED], event_location_facility_id: [origin_facilities_ids].flatten.compact).last
  end

  def vehicle_arrived_at_origin_event_lat
    vehicle_at_origin_arrival_event.try(:lat)
  end

  def vehicle_arrived_at_origin_event_lng
    vehicle_at_origin_arrival_event.try(:lng)
  end

  def vehicle_arrived_at_origin_event_time
    vehicle_at_origin_arrival_event.try(:occurred_at)
  end

  def manifest_origin_stop
    unless requestable_for_billing_is_manifest?
      return nil
    end
    origin_stop =  requestable_for_billing.presence.try(:planned_stops).present? ? requestable_for_billing.planned_stops.where(sequence: 0).first : nil
  end 


  def exp_origin_placement_time
    manifest_origin_stop.try(:exp_arrival_time)
  end

  def curr_origin_placement_time
    manifest_origin_stop.try(:curr_arrival_time)
  end

  def act_origin_placement_time
    manifest_origin_stop.try(:act_arrival_time)
  end

  def exp_origin_dispatch_time
    manifest_origin_stop.try(:exp_departure_time)
  end

  def curr_origin_dispatch_time
    manifest_origin_stop.try(:curr_departure_time)
  end

  def act_origin_gate_in_time
    requestable_for_billing_is_manifest? ? manifest_origin_stop.try(:act_gate_in_time) : nil
  end

  def act_origin_dock_in_time
    requestable_for_billing_is_manifest? ? manifest_origin_stop.try(:act_dock_time) : nil
  end

  def act_origin_dock_out_time
    requestable_for_billing_is_manifest? ? manifest_origin_stop.try(:act_dock_out_time) : nil
  end

  def act_origin_gate_out_time
    requestable_for_billing_is_manifest? ? manifest_origin_stop.try(:act_gate_out_time) : nil
  end

  def act_origin_dispatch_time
    requestable_for_billing_is_manifest? ? manifest_origin_stop.try(:act_departure_time) : requestable_for_billing.presence.try(:dispatch_time) rescue requestable_for_billing.presence.try(:dispatch_date)
  end

  def weight_at_origin_dispatch
    requestable_for_billing_is_manifest?  ? manifest_origin_stop.try(:d_weight).to_f : requestable_for_billing.presence.try(:weight_in_tonnes).to_f
  end

  def billable_weight_at_origin_dispatch
    requestable_for_billing_is_manifest? ? manifest_origin_stop.try(:d_chargeable_weight) : requestable_for_billing.presence.try(:chargable_weight).to_f
  end

  def volume_at_origin_dispatch
    requestable_for_billing_is_manifest? ? manifest_origin_stop.try(:d_volume).to_f : requestable_for_billing.presence.try(:volume).to_f
  end

  def manifest_destination_stop
    unless requestable_for_billing_is_manifest?
      return nil
    end
    origin_stop =  requestable_for_billing.try(:planned_stops).present? ? requestable_for_billing.planned_stops.where(sequence: 99999).last : nil
  end 

  def exp_destination_arrival_time
    requestable_for_billing_is_manifest? ? manifest_destination_stop.try(:exp_arrival_time) : requestable_for_billing.presence.try(:original_eta)
  end

  def act_destination_gate_in_time
    requestable_for_billing_is_manifest? ? manifest_destination_stop.try(:act_gate_in_time) : nil
  end

  def act_destination_dock_in_time
    requestable_for_billing_is_manifest? ? manifest_destination_stop.try(:act_dock_time) : nil
  end

  def act_destination_dock_out_time
    requestable_for_billing_is_manifest? ? manifest_destination_stop.try(:act_dock_out_time) : nil
  end

  def act_destination_gate_out_time
    requestable_for_billing_is_manifest? ? manifest_destination_stop.try(:act_gate_out_time) : nil
  end

  def curr_destination_arrival_time
    requestable_for_billing_is_manifest? ? manifest_destination_stop.try(:curr_arrival_time) : requestable_for_billing.presence.try(:eta)
  end

  def act_destination_arrival_time
    requestable_for_billing_is_manifest? ? manifest_destination_stop.try(:act_arrival_time) : requestable_for_billing.presence.try(:delivered_at)
  end

  def act_destination_unload_time
    manifest_destination_stop.try(:unloaded_at).presence || manifest_destination_stop.try(:act_departure_time).presence || nil 
  end

  def act_destination_departure_time
    manifest_destination_stop.try(:act_departure_time)
  end

  def curr_destination_departure_time
    manifest_destination_stop.try(:curr_departure_time)
  end

  def exp_destination_departure_time
    manifest_destination_stop.try(:exp_departure_time)
  end

  def intermediate_stops
    unless requestable_for_billing_is_manifest?
      return []
    end
    stops = requestable_for_billing.planned_stops.where('sequence > 0 and sequence < 99999').order(sequence: :asc)
  end

  def nth_stop_company_code(n)
    intermediate_stops[n].try(:facility).try(:company).try(:code)
  end

  def nth_stop_company_name(n)
    intermediate_stops[n].try(:facility).try(:company).try(:name)
  end

  def nth_stop_facility_code(n)
    intermediate_stops[n].try(:facility).try(:code)
  end

  def nth_stop_facility_name(n)
    intermediate_stops[n].try(:facility).try(:name)
  end

  def nth_stop_exp_departure_time(n)
    intermediate_stops[n].try(:exp_departure_time)
  end

  def nth_stop_curr_departure_time(n)
    intermediate_stops[n].try(:curr_departure_time)
  end

  def nth_stop_act_departure_time(n)
    intermediate_stops[n].try(:act_departure_time)
  end

  def nth_stop_exp_arrival_time(n)
    intermediate_stops[n].try(:exp_arrival_time)
  end

  def nth_stop_curr_arrival_time(n)
    intermediate_stops[n].try(:curr_arrival_time)
  end

  def nth_stop_act_arrival_time(n)
    intermediate_stops[n].try(:act_arrival_time)
  end

  def nth_stop_act_gate_in_time(n)
    intermediate_stops[n].try(:act_gate_in_time)
  end

  def nth_stop_act_dock_in_time(n)
    intermediate_stops[n].try(:act_dock_time)
  end

  def nth_stop_act_dock_out_time(n)
    intermediate_stops[n].try(:act_dock_out_time)
  end

  def nth_stop_act_gate_out_time(n)
    intermediate_stops[n].try(:act_gate_out_time)
  end

  def nth_stop_weight_at_dispatch(n)
    intermediate_stops[n].try(:d_weight)
  end

  def nth_stop_billable_weight_at_dispatch(n)
    intermediate_stops[n].try(:d_chargeable_weight)
  end

  def nth_stop_volume_at_dispatch(n)
    intermediate_stops[n].try(:d_volume)
  end
  
  #TODO Do we need to this of distance_ran instead?
  def ton_km
    if requestable_for_billing_is_manifest?
      planned_stops = requestable_for_billing.try(:planned_stops)
      ton_km = 0
      planned_stops.each do |ps|
        ton_km = ton_km + ps.d_weight.to_f * ps.distance_to_next_stop.to_f  if ps.d_weight.present?
      end
    else 
      ton_km = expected_distance_lat_lng.to_f * weight_at_origin_dispatch.to_f
    end
    ton_km
  end

  def distance_with_planned_stops
    if requestable_for_billing_is_manifest?
      planned_stops = requestable_for_billing.try(:planned_stops)
      dist = 0 
      planned_stops.each{ |ps| dist += ps.distance_to_next_stop.to_f } if planned_stops.present?
    else 
      dist = expected_distance_lat_lng
    end
    dist
  end

  def ton_km_utilization
    utilization = distance_with_planned_stops.present? && ton_km.present? && distance_with_planned_stops != 0 ?  ton_km / distance_with_planned_stops : 0
  end

  def create_delete_analytics_job
    return unless Rails.application.config.analytics_enabled && shipx_customer.try(:analytics_enabled?)
    AnalyticsJob.create(entity_id: self.id, entity_type: 'TransportOrder', shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::DELETE_OPEN, true_entity_type: 'Challan')
  end

  def trigger_analytics_job_for_analytics_challan
    return unless Rails.application.config.analytics_enabled && analytics_challan.try(:needs_analytics_trigger?)
    analytics_challan.trigger_analytics_job
  end

  def analytics_challan
  #TODO: Need to update this
    @analytics_challan = self
  end

  def needs_analytics_trigger?
    Rails.application.config.analytics_enabled && !@analytics_job_triggered && shipx_customer.try(:analytics_enabled?)
  end

  def trigger_analytics_job
    return unless needs_analytics_trigger?
    analytics_jobs.create!(shipx_cust_id: shipx_customer.try(:id), true_entity_type: :Challan, status: AnalyticsJob::OPEN)
    @analytics_job_triggered = true
  end


  def recompute_rate
    if (changes.keys.map(&:to_sym) & RATE_ATTRIBUTES).present?
      _req            = requestable_for_billing
      _computable_obj = _req.present? && _req.is_a?(Lr) ? _req : _req.is_a?(Manifest) ? _req.trip_order : nil
      [self, _computable_obj].flatten.compact.uniq.map{|c| c.compute_rate_offline }
    end
  end

  def received_by_consignee?
    return false unless requestable_for_billing.present?
    requestable_for_billing.received_by_consignee?
  end

  def update_avo!(_action, action_side, avo_id=nil)
    if _action == "remove"
      self.remove_avo_for(action_side)
    elsif _action == "add" && avo_id.present?
      self.add_avo_for(action_side, avo_id)
    end
  end

  def remove_avo_for(action_side)
    Challan.transaction do
      remove_from_attached_vehicle_order(action_side)
      true
    end
  end

  def add_avo_for(action_side, avo_id)
    Challan.transaction do
      add_to_avo(avo_id, action_side)
      true
    end
  end

  def add_to_avo(avo_id, action_side=BOTH_SIDE)
    Challan.transaction do
      return false unless avo_id.present?

      avo, pre_vehicle = AttachedVehicleOrder.find_by_id(avo_id), self.vehicle

      if action_side == BUY_SIDE || action_side == BOTH_SIDE
        self.attached_vehicle_order_id = avo_id
        self.attached_vehicle_id       = avo.try(:attached_vehicle).try(:id)
        if avo.try(:attached_vehicle).present? && self.vehicle_id != avo.try(:vehicle_id)
          self.vehicle_id = avo.vehicle_id if avo.vehicle_id.present?
          if self.requestable.is_a?(Manifest)
            self.requestable.update_attributes(vehicle_number: avo.vehicle.try(:registration_number))
          elsif requestable.respond_to?(:vehicle_id)
            self.update_attributes(vehicle_id: avo.vehicle_id)
          end
        end
        mark_as_not_rated!
        create_general_event({description: "Vehicle# changed from #{pre_vehicle.try(:registration_number)} to #{vehicle_number}"}) if pre_vehicle.try(:id) != avo.vehicle_id
      end
      process_provided_vehicle_for_lrs(avo) if action_side == SELL_SIDE 
      process_provided_vehicle_for_lrs      if action_side == BOTH_SIDE
      if SidekiqWorker.is_worker_active?(RecomputeDistanceAndHoursForChallanWorker)
        Rails.logger.info("Challan---add_to_avo---RecomputeDistanceAndHoursForChallanWorker---")
        RecomputeDistanceAndHoursForChallanWorker.perform_async(self.id)
      else
        Rails.logger.info("Challan---add_to_avo---DelayedJob---")
        self.send_later(:recompute_distance_and_hours)
      end
    end
  end

  def has_buy_side_avo?
    attached_vehicle_order.present?
  end

  def has_sell_side_avo?
    self.parent_lrs.detect{|lr| lr.attached_vehicle_order.present?}.present?
  end

  def can_add_avo?
    !has_buy_side_avo? || !has_sell_side_avo?
  end

  def can_remove_avo?
    has_buy_side_avo? || has_sell_side_avo?
  end

  def lane_from_requestable
    case requestable_for_billing
    when Manifest
      requestable_for_billing.lane
    when Lr
      requestable_for_billing.service_lane
    else
      requestable_for_billing.service_lane if requestable_for_billing.respond_to?(:service_lane)
    end
  end

  def sub_type
    if is_delivery_trip
      'delivery'
    elsif is_line_haul_trip
      'line_haul'
    elsif is_feeder_trip
      'feeder'
    else
      'pick_up'
    end
  end

  def update_additional_hours
    _vehicle_arrived_at = requestable.is_a?(Manifest) ? requestable.planned_stops.where(sequence: PlannedStop::ORIGIN_STOP_SEQUENCE).first.try(:act_arrival_time) : self.vehicle_arrived_at
    _dispatch_date = [_vehicle_arrived_at, self.dispatch_date].compact.min
    return if _dispatch_date.blank? || delivered_at.blank? || (delivered_at < _dispatch_date)
    total_hours_ran, over_time_in_hours = ((delivered_at - _dispatch_date) / 3600.0), 0
    calendar = get_calendar_to_find_over_time_seconds
    TransportOrder.transaction do
      if calendar.present?
        if _dispatch_date.to_date == delivered_at.to_date
          over_time_in_hours += get_over_time_in_hours_by(calendar, _dispatch_date, delivered_at)
        else
          ((_dispatch_date.to_date)..(delivered_at.to_date)).to_a.each do |date|
            over_time_in_hours += case date
              when _dispatch_date.to_date then get_over_time_in_hours_by(calendar, _dispatch_date, date.end_of_day)
              when delivered_at.to_date then get_over_time_in_hours_by(calendar, date.beginning_of_day, delivered_at)
              else get_over_time_in_hours_by(calendar, date.beginning_of_day, date.end_of_day)
            end
          end
        end
      end
      self.create_or_update_transport_order_extension!(total_hours_ran: total_hours_ran.round(2), over_time_in_hours: over_time_in_hours.round(2))
      if requestable_for_billing.is_a?(Lr)
        requestable_for_billing.create_or_update_transport_order_extension!(total_hours_ran: total_hours_ran.round(2), over_time_in_hours: over_time_in_hours.round(2))
      elsif requestable_for_billing_is_manifest? && requestable_for_billing.trip_order.present?
        requestable_for_billing.trip_order.create_or_update_transport_order_extension!(total_hours_ran: total_hours_ran.round(2), over_time_in_hours: over_time_in_hours.round(2))
      end
    end
    if SidekiqWorker.is_worker_active?(RecomputeHoursForChallanWorker)
      Rails.logger.info("Challan---update_additional_hours---RecomputeHoursForChallanWorker---")
      RecomputeHoursForChallanWorker.perform_async(self.id)
    else
      Rails.logger.info("Challan---update_additional_hours---DelayedJob---")
      self.send_later(:recompute_hours!)
    end
  end

  def get_over_time_in_hours_by(calendar, _start, _end)
    return 0.0 if calendar.blank? || _start.blank? || _end.blank?
    calendar.open_on_day?(_start) ? calendar.get_extra_worked_hours_between(_start, _end).to_f : ((_start - _end) / 3600.0).round(2)
  end

  def get_calendar_to_find_over_time_seconds
    self.reload
    attached_vehicle_order.try(:contract).try(:calendar).presence || contract.try(:calendar)
  end

  def payment_entity_detail
    "#{requestable_number} / #{transport_order_reference} / #{vehicle_number}"
  end

   def document_types(current_company_id, ignore_status_check=false)
    _document_types = Attachment.document_types_for('Challan',current_company_id)
    unless ignore_status_check
      _document_types = _document_types.reject { |dt| [Attachment::POD_DOCUMENT_TYPE].include?(dt) } if (!delivered? && !rto?) || pod_attachment.present?
      _document_types = _document_types.reject { |dt| [Attachment::EPOD_DOCUMENT_TYPE].include?(dt) } if (!delivered? && !rto?) || epod_received?
      _document_types = _document_types.reject { |dt| [Attachment::POD_DOCUMENT_BACKSIDE].include?(dt) } if !delivered? && !rto?
    end

    if request.present?
      additional_types = Documentation.get_form_numbers_for(request.documentation_ids)
      _document_types += additional_types if additional_types.present?
    end

    _document_types
  end

  def generate_pdf_and_send_email(email_ids, current_company, current_user)
    print_template_name = self.print_template(current_company)
    email_subject = "#{TranstechHelper.email_prefix(self)} VHC Number #{self.number}[#{self.vehicle_number} - #{truck_details}]"
    file_name ="#{self.number}.pdf"
    attachments = Hash.new
    companies = [self.shipper_id, self.service_provider_id].compact
    attachments[file_name] = PdfHelper.generate_pdf(print_template_name, self.print_xml, companies, self.provided_service_name)
    email_content = PdfHelper.generate_email_body(email_template, self.print_xml, companies)
    NotificationMailer.mail_with_attachments(self, email_ids, email_subject, email_content, attachments).deliver
    create_general_event({description: "Challan emailed to: #{email_ids.join(', ')}", reported_by: current_user.name, creator_id: current_user.id })
  end

  def managed_by_branch
    return @managed_by_branch if @managed_by_branch_fetched
    @managed_by_branch_fetched=true
    @managed_by_branch = Facility.find_by_id(self.transport_order_extension.try(:manage_by_facility_id))
  end

  def managed_by_branch_id
    managed_by_branch.try(:id)
  end

  def managed_by_branch_code
    managed_by_branch.try(:code)
  end

  def managed_by_branch_name
    managed_by_branch.try(:name)
  end

  def heaviest_load
    return @heaviest_load if @heaviest_load.present?
    @heaviest_load = requestable_for_billing.respond_to?(:heaviest_load) && requestable_for_billing.heaviest_load.presence || self
  end

  ["consignor", "consignee"].each do |entity_type|
    (1..3).each do |num|
      define_method("#{entity_type}_address_line#{num}") {self.send("#{entity_type}_address").try(:send, "address_line#{num}").presence }
    end
  end
  
  def first_step_valid?
    _requestable = self.try(:requestable_for_billing)
    if _requestable.is_a?(Manifest)
      _requestable.try(:invalid_lr_present?) || _requestable.vehicle_is_on_hold?
    elsif _requestable.is_a?(Lr)
      _requestable.try(:first_step_common_errors).present? || _requestable.vehicle_is_on_hold?
    end
  end

  def invalid_challan_message
    _requestable = self.try(:requestable_for_billing)
    if _requestable.is_a?(Lr)
      "#{self.id}-#{_requestable.first_step_lr_errors.flatten.uniq.safe_join_for_html(', ')}"
    elsif _requestable.is_a?(Manifest)
      "#{self.id}-#{_requestable.lrs.map{|lr| lr.first_step_lr_errors}.flatten.uniq.safe_join_for_html(', ')}"
    end
  end

  def first_step_common_errors_for_email_lr
    _requestable = self.try(:requestable_for_billing)
    if _requestable.is_a?(Lr) 
      _requestable.try(:first_step_common_errors, true).flatten.safe_join_for_html(', ')
    elsif _requestable.is_a?(Manifest)
      _requestable.lrs.map{|lr| lr.first_step_common_errors(true)}.flatten.safe_join_for_html(', ')
    elsif _requestable.is_a?(Quote)
      _requestable.lrs.map{|lr| lr.first_step_common_errors(true)}.flatten.safe_join_for_html(', ')
    end
  end

  def service_order_display_string
    "Challan: #{number.presence || id}"
  end

  def extended_validation_on_update_challan
    ExtensionManager.call_extension(:validate_challan_on_update, participants, challan: self, user: get_current_user)
  end

  def mark_avo_as_completed(avo, percentage_challans)
    create_cost_revenue_for_requestable(avo, percentage_challans)
    pvos = parent_lrs.map(&:attached_vehicle_order).compact.uniq
    AttachedVehicleOrder.transaction do
      if pvos.present?
        pvos.each do |pvo|
          pvo.delivered? ? pvo.manage_provision_offline : pvo.update_attributes(state: DELIVERED)
        end
      end
      avo.delivered? ? avo.manage_provision_offline : avo.update_attributes(state: DELIVERED)
    end
  end

  def primary_requestable
    if requestable.is_a?(VehicleOrder)
      requestable.requestable
    elsif requestable.is_a?(Request)
      requestable_for_billing
    else
      requestable
    end
  end

  def validate_vendor_attached_vehicles
    avs = vehicle.vendor_attached_vehicles(self.shipper_id, Time.zone.now)
    attached_by_other = avs.detect { |av| av.service_provider_id != self.service_provider_id }.present?
    errors.add(:base, "#{self.attr_vehicle_number} is attached to different service provider") if attached_by_other && !errors[:vehicle].present?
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

  def first_dispatch_event
    return @first_dispatch_event if @first_dispatch_event_fetched
    @first_dispatch_event_fetched = true
    @first_dispatch_event ||= events.where(event_type: Event::DISPATCHED).first
  end

  def eway_bill
  end

  private

  def requestable_for_billing_is_manifest?
    requestable_for_billing.is_a?(Manifest)
  end

  def requestable_for_billing_is_vehicle_order?
    requestable_for_billing.is_a?(VehicleOrder)
  end


  def set_gps_device_id
    new_gps_device_id = attr_gps_device_id.presence || vehicle.try(:gps_device_id)
    update_gps_device_id!(new_gps_device_id) if new_gps_device_id.present?
  end

  def extract_delivery_attrs(attrs={})
    { "delivered_with_exception" => delivered_with_exception,
      "delivered_at" => delivered_at,
      "delivered_to_contact_name" => delivered_to_contact_name,
      "delivery_notes" => delivery_notes,
      "delivery_reported_by" => delivery_reported_by,
      "current_user_id" => current_user_id,
      "pending_charge_updates" => "false",
      "skip_late_delivery_reason" => true, # not reqd for secondary or offline updates
      "is_delivery_by_package_scan" => false,
      "reason_for_delay_code_id" => reason_for_delay_code_id,
      "delivered_at_location" => delivered_at_location
    }.merge(attrs.stringify_keys)
  end

  def validate_vehicle_number_format
    #errors.add(:attr_vehicle_number, "^Invalid vehicle number") if attr_vehicle_number.present? && attr_vehicle_number.match(Vehicle::VEHICLE_NUMBER_FORMAT).blank?
  end

  def merge_attributes_delivery(attrs={})
    attrs = { "state" => DELIVERED, 
              "delivered_at" => Time.current, 
              "delivered_to_contact_name" => 'Customer' }.merge(attrs.reject{ |k, v| k.to_s == "lr_contents_attributes" })

    attrs["transport_order_extension_attributes"]["id"] = transport_order_extension.try(:id) if attrs["transport_order_extension_attributes"].present?
    attrs
  end

  def merge_attributes_return(attrs={})
    attrs = { "state" => TransportOrder::RTO,
              "delivered_at" => Time.current,
              "delivered_to_contact_name" => 'Consignor' }.merge(attrs.reject{ |k, v| k.to_s == "lr_contents_attributes" })
    attrs["transport_order_extension_attributes"]["id"] = transport_order_extension.try(:id) if attrs["transport_order_extension_attributes"].present?
    attrs
  end

  def eligible_event_types
    active_event_types = [Event::GENERAL, Event::TEMPERATURE, Event::VEHICLE_REACHED, Event::VEHICLE_LEFT, Event::DELIVERY_ATTEMPT_FAILED, Event::IN_TRANSIT, Event::NO_TRACE, Event::NO_NEW_UPDATE, Event::OPERATIONAL, Event::VEHICLE_ARRIVING]
    case true
    when created?
      active_event_types + [Event::VEHICLE_PLACED,Event::EMPTY_TRUCK_REJECTION, Event::TRUCK_NO_SHOW]
    when dispatched?
      active_event_types + [Event::VEHICLE_HALTED]
    when delivered?
      [Event::GENERAL, Event::POD_COPY_RECEIVED, Event::POD_COPY_RECEIVED_FOR_INVOICING, Event::POD_DISPATCH_TO_COMMERCIAL, Event::DELIVERY_FEEDBACK, Event::OPERATIONAL]
    else
      [Event::GENERAL, Event::OPERATIONAL]
    end
  end

  def set_vehicle_subscription
    #test case 1 

    if @vehicle.present?
      if SidekiqWorker.is_worker_active?(VehicleSubscriptionWorker)
        Rails.logger.info("challan---VehicleSubscriptionWorker---")
        VehicleSubscriptionWorker.perform_async(v.id, attached_vehicle.service_provider_id, attached_vehicle.service_receiver_id)
      else
        Rails.logger.info("challan---vehicle_subscription---")
        vehicle.send_later(:vehicle_subscription, [service_provider_id, shipper_id]) if vehicle.present?
      end
    end
  end

  def sanitize_vehicle_number
    self.attr_vehicle_number = Vehicle.sanitize(attr_vehicle_number) if attr_vehicle_number.present?
  end

  def find_or_create_vehicle(number, hold_check_required = true)
    if number.present?
      v = Vehicle.where(registration_number: number).last
      subscribed_vehicle = v.subscribed_vehicles.where(company_id: shipper_id).last if v.present?
      raise ShipxException.new("Vehicle #{v.registration_number} is on Hold.", self) if subscribed_vehicle.present? && subscribed_vehicle.holds.present? && (new_record? || hold_check_required)
      requested_truck_category = requestable.try(:truck_category_id)
      v ? v : Vehicle.create!(registration_number: number, truck_category_id: requested_truck_category, company_id:shipper_id)
    end
  end

  def set_vehicle_and_availability
    v = find_or_create_vehicle(attr_vehicle_number, false)
    return if v.blank?

    # Update vehicle record and set vehicle in Challan
    v.assign_attributes(:owners_name => fleet_owner,
                        :permit_number => attr_permit_number,
                        :engine_number => attr_engine_number,
                        :chasis_number => attr_chasis_number,
                        :insurance_number => attr_insurance_number,
                        :insurance_with => attr_insurance_with)
    v.save if v.changed?
    self.vehicle = v

    add_attached_vehicle_id(v) if v.present?
  end

  def mark_vehicle_as_booked
    process_attached_vehicle if self.attached_vehicle_id.present?
    v = find_or_create_vehicle(attr_vehicle_number, false)
    return if v.blank?

    if v.vehicle_availability.present? && [VehicleAvailability::AVAILABLE, VehicleAvailability::GATE_CHECK_IN_ALLOWED].include?(v&.vehicle_availability&.status)
      v.record_availability!({status: VehicleAvailability::BOOKED})
    end
  end


#  def mark_spot_vehicle_if_adhoc
#    if  self.requestable.is_a?(Manifest) && self.requestable.adhoc?
#        toe = self.build_or_fetch_transport_order_extension({is_market_vehicle: true})
#        toe.save!
#    end
#  end

  def get_attached_vehicle_id(v=vehicle)
    return unless v.present?
    customer_id = self.customer_ids.first if self.customer_ids.count == 1
    return if customer_id.blank?

    v.active_attached_vehicle_for(self.service_provider_id, customer_id, attached_vehicle_order_date).first
  end

  def get_dynamic_avs_and_davs_for(v=vehicle)
    customer_id = self.customer_ids.first if self.customer_ids.count == 1

    facility_id = facility_ids_for_dynamic_attachments
    procurement_type = requestable_for_billing.procurement_type if requestable_for_billing.respond_to?(:procurement_type) 

    return [] if v.blank? || customer_id.blank? || service_provider.attached_vehicles.blank?
    avs = service_provider.attached_vehicles
            .where(service_receiver_id: customer_id, truck_category_id: truck_category_id, facility_id: facility_id)
            .where("? BETWEEN starts_at AND ends_at AND attached_vehicles.vehicle_id is NULL", attached_vehicle_order_date)

    avs = avs.where(trip_type: [nil, '', procurement_type].uniq)

    av  = avs.eager_load(:dynamic_attached_vehicles).where("dynamic_attached_vehicles.vehicle_id = ? AND attached_on = ?", v.id, attached_vehicle_order_date.to_date).sort_by {|av| av.trip_type.to_s}.last
    return [nil, av] if av.present? #Use same vehicle for Mutiple Challan within a day
    avs  = avs.where("NOT EXISTS (select '1' from dynamic_attached_vehicles where dynamic_attached_vehicles.attached_vehicle_id = attached_vehicles.id AND attached_on = ?)", attached_vehicle_order_date.to_date).all
    davs = avs.present? ? DynamicAttachedVehicle.where(attached_vehicle_id: avs).where("attached_on BETWEEN ? AND ? AND vehicle_id = ?", (attached_vehicle_order_date.to_date - 3.days), attached_vehicle_order_date.to_date, v.id) : []
    [avs, av, davs]
  end

  def facility_ids_for_dynamic_attachments
    facility_ids = []
    if (requestable_for_billing.is_a?(Lr) || requestable_for_billing.is_a?(VehicleOrder))
      facility_ids << requestable_for_billing.serving_facility_at_origin_id
    else
      facility_ids << requestable_for_billing.try(:origin_facility_id)
      facility_ids << requestable_for_billing.try(:final_destination_facility_id)
    end
    facility_ids.compact.uniq
  end

  def get_dynamic_attached_vehicle_id(v=vehicle)
    avs, av, davs = get_dynamic_avs_and_davs_for(v)
    return av if av.present? || davs.blank?
    
    dav = davs.sort_by{|dav| dav.try(:attached_vehicle).try(:trip_type).to_s }.last
              .attached_vehicle.dynamic_attached_vehicles.new(vehicle_id: v.id, attached_on: attached_vehicle_order_date.to_date)
    return dav.attached_vehicle if dav.save!
  end

  def check_or_add_dynamic_attached_vehicle_id(v=vehicle)
    avs, av, davs = get_dynamic_avs_and_davs_for(v)
    return av if av.present? || avs.blank?

    if davs.present?
      av = davs.sort_by{|dav| dav.try(:attached_vehicle).try(:trip_type).to_s }.last.attached_vehicle
    else
      potential_shipper_id = requestable_original_shipper_id
      avs = avs.select{ |av| av.trip_type.present? } + avs.select{ |av| av.trip_type.blank? }
      av = avs.detect{|av| av.dynamic_provided_vehicle_for(potential_shipper_id, attached_vehicle_order_date).present? }
      av = avs.detect{|av| av.dynamic_provided_vehicle_for(nil, attached_vehicle_order_date).blank? } if av.blank?
    end
    return nil if av.blank?
    dav = av.dynamic_attached_vehicles.new(vehicle_id: v.id, attached_on: attached_vehicle_order_date.to_date)
    return dav.attached_vehicle if dav.save!
  end

  def requestable_original_shipper_id
    if requestable_for_billing_is_manifest?
      requestable_for_billing.shipper_ids.size == 1 ? requestable_for_billing.shipper_ids.last : nil
    elsif requestable_for_billing_is_vehicle_order?
      requestable_for_billing.send(:requestable_original_shipper_id)
    else
      requestable_for_billing.try(:original_shipper).try(:id)
    end
  end

  def indent_reference_number
    return nil unless requestable.is_a?(Request)
    requestable.invoice_number
  end

  def original_shipper_name
    _shipper_id = requestable_original_shipper_id
    (_shipper_id.present? && Company.find_by_id(_shipper_id).try(:name)).presence ||
      (requestable.is_a?(Quote) && requestable.requester.try(:name)).presence ||
      (requestable.respond_to?(:shipper_name) && requestable.shipper_name).presence ||
      shipper_name
  end

  def original_shipper_code
    _shipper_id = requestable_original_shipper_id
    (_shipper_id.present? && Company.find_by_id(_shipper_id).try(:code)).presence ||
      (requestable.is_a?(Quote) && requestable.requester.try(:code)).presence ||
      (requestable.respond_to?(:shipper_code) && requestable.shipper_code).presence ||
      shipper_code
  end

  def add_attached_vehicle_id(v=vehicle)
    leased_vehicle = get_attached_vehicle_id(v)
    errors.add(:base, "Trip Type Mismatch") if leased_vehicle.present? &&
                                                 leased_vehicle.trip_type.present? && requestable.respond_to?(:procurement_type) &&
                                                 leased_vehicle.trip_type != requestable.procurement_type

    leased_vehicle = get_dynamic_attached_vehicle_id(v) if leased_vehicle.blank?
    self.attached_vehicle_id = leased_vehicle.id if leased_vehicle.present?
  end

  def check_or_add_attached_vehicle_id
    leased_vehicle = get_attached_vehicle_id(self.vehicle)
    errors.add(:base, "Trip Type Mismatch") if leased_vehicle.present? &&
                                                 leased_vehicle.trip_type.present? && requestable.respond_to?(:procurement_type) &&
                                                 leased_vehicle.trip_type != requestable.procurement_type

    leased_vehicle = check_or_add_dynamic_attached_vehicle_id(self.vehicle) if leased_vehicle.blank?
    self.attached_vehicle_id = leased_vehicle.try(:id) if self.attached_vehicle_id != leased_vehicle.try(:id)

    if self.attached_vehicle_id.blank?
      self.attached_vehicle_order_id = nil 
    elsif self.attached_vehicle_order_id.present? && self.attached_vehicle_id_changed? && (self.attached_vehicle_id_was.nil? || self.attached_vehicle_order.attached_vehicle_id != self.attached_vehicle_id)
      avo = self.attached_vehicle_order
      avo.destroy if avo.transport_orders.size <= 1
      self.attached_vehicle_order_id = nil
    end
  end

  def process_attached_vehicle
    Challan.transaction do
      check_or_add_attached_vehicle_id
      return unless attached_vehicle.present?

      if attached_vehicle_order_id.blank?
        avo = self.add_to_attached_vehicle_order(attached_vehicle, attached_vehicle_order_date)
        self.save!
      end
      process_provided_vehicle_for_lrs
      if SidekiqWorker.is_worker_active?(RecomputeDistanceAndHoursForChallanWorker)
        Rails.logger.info("Challan---process_attached_vehicle---RecomputeDistanceAndHoursForChallanWorker---")
        RecomputeDistanceAndHoursForChallanWorker.perform_async(self.id)
      else
        Rails.logger.info("Challan---process_attached_vehicle---DelayedJob---")
        self.send_later(:recompute_distance_and_hours)
      end
    end
  end

  def process_provided_vehicle_for_lrs(provided_vehicle_order=nil)
    Challan.transaction do
      lrs = self.parent_lrs.flatten
      return unless lrs.present?

      if provided_vehicle_order.present?
        provided_vehicle = provided_vehicle_order.attached_vehicle
      else
        provided_vehicle, provided_vehicle_order = get_provided_vehicle_and_order(lrs) 
      end
      return if provided_vehicle.blank?

      pvo_exists = provided_vehicle_order.present?

      if (pvo_exists || provided_vehicle.try(:contract_id).present?) && requestable_for_billing_is_manifest? && requestable_for_billing.trip_order_id.blank? #Ticket #7697
        requestable_for_billing.transfer_lrs_charges_to_trip_order!(dispatch_date)
        lrs << requestable_for_billing.trip_order
      end

      lrs.each do |lr|  
        lr.attached_vehicle_id = provided_vehicle.id unless lr.attached_vehicle_id.present?
        provided_vehicle_order = lr.add_to_attached_vehicle_order(provided_vehicle, attached_vehicle_order_date, provided_vehicle_order) unless lr.attached_vehicle_order_id.present?
        lr.save! if lr.changed?
      end
    end
  end

  def get_provided_vehicle_and_order(lrs)
    return if lrs.blank?  || lrs.map(&:shipper_id).compact.uniq.size != 1

    provided_vehicle = lrs.detect(&:attached_vehicle_id).try(:attached_vehicle)

    if provided_vehicle.present?
      provided_vehicle_order = lrs.detect(&:attached_vehicle_order_id).try(:attached_vehicle_order)
    else
      provided_shipper_id = lrs.map(&:shipper_id).compact.uniq.first
      provided_vehicle = provided_vehicle_for(provided_shipper_id)
      provided_vehicle_order = nil
    end
    [provided_vehicle, provided_vehicle_order]
  end

  def provided_vehicle_for(provided_shipper_id)
    return unless attached_vehicle.present? && shipper_id.present?
    pv = attached_vehicle.provided_vehicle_for(provided_shipper_id, attached_vehicle_order_date).try(:last).presence || vehicle.try(:active_attached_vehicle_for, self.shipper_id, provided_shipper_id, attached_vehicle_order_date).try(:first)
    pv = attached_vehicle.dynamic_provided_vehicle_for(provided_shipper_id, attached_vehicle_order_date).try(:last) if pv.blank?
    pv
  end

  def remove_from_attached_vehicle_order(action_side=BOTH_SIDE)
    remove_attached_vehicle(action_side)
  end

  def remove_attached_vehicle(action_side=BOTH_SIDE)
    Challan.transaction do
      #return if attached_vehicle.blank?

      if action_side == BUY_SIDE || action_side == BOTH_SIDE 
        self.attached_vehicle_id = nil
        avo = attached_vehicle_order
        self.transport_order_extension.present? && self.transport_order_extension.update_attributes!(compute_charges: true)
        if avo.present?
          self.attached_vehicle_order_id = nil
          added_distance = -1 * distance_ran.to_f
          added_hours = -1 * extra_hours.to_f
          avo.record_run(added_distance, transaction_date) if distance_ran.to_f > 0.0
          avo.record_additional_hours(added_hours, transaction_date) if extra_hours.to_f > 0.0
        end
        self.save!
        if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
          Rails.logger.info("challan---DeleteRecomputeChargesWorker---")
          DeleteRecomputeChargesWorker.perform_in(10.seconds, self.class.name, self.id)
          Rails.logger.info("challan---delete_and_recompute_charges---")
        else
          self.send_later(:delete_and_recompute_charges)
        end
      end
      remove_provided_vehicle_for_lrs if action_side == SELL_SIDE || action_side == BOTH_SIDE
    end
  end

  def remove_provided_vehicle_for_lrs
    Challan.transaction do
      lrs = self.parent_lrs.flatten
      return unless lrs.present?

      trip_order_exists = lrs.detect{|lr| lr.is_a?(TripOrder)}.present?

      provided_vehicle, provided_vehicle_order = get_provided_vehicle_and_order(lrs)
      return unless provided_vehicle.present?

      pvo_exists = provided_vehicle_order.present?

      lrs.each do |lr|
        lr.attached_vehicle_id = nil
        lr.attached_vehicle_order_id = nil
        lr.save! if lr.changed?
        if lr.is_a?(TripOrder) || !trip_order_exists
          lr.transport_order_extension.try(:update_attributes!, {compute_charges: true}) 
          if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
            Rails.logger.info("lrchallan---DeleteRecomputeChargesWorker---")
            DeleteRecomputeChargesWorker.perform_in(10.seconds, lr.class.name, lr.id)
            Rails.logger.info("lrchallan---delete_and_recompute_charges---")
          else
            lr.send_later(:delete_and_recompute_charges)
          end
        end
      end

      if !pvo_exists && provided_vehicle_order.present?
        added_distance = -distance_ran.to_f
        added_hours = -extra_hours.to_f
        provided_vehicle_order.record_run(added_distance, transaction_date) if distance_ran.to_f > 0.0
        provided_vehicle_order.record_additional_hours(added_hours, transaction_date) if extra_hours.to_f > 0.0
      end
    end
  end


  def set_number_if_required
    self.update_attributes!(number: self.id.to_s) if self.number.blank?
  end

  def change_vehicle_availability_if_state_changes
    if !new_record? && vehicle.present? && state_changed?
      case state
      when DELIVERED
        if vehicle.present? && vehicle.attached_vehicles.present?
          vehicle.record_availability!({service_provider_id: service_provider_id,
                                         creator_company_id: requestable.try(:service_provider_id) || service_provider_id,
                                         available_at_facility_id: consignee_address_id || serving_facility_at_destination_id,
                                         driver_name: driver_name,
                                         driver_mobile_number: driver_mobile_number,
                                         status: vehicle.active_challans.where("id != ?", self.id).present? ? VehicleAvailability::BOOKED : nil})
        end
      when CANCELED
        if vehicle.present? && vehicle.attached_vehicles.present?
          vehicle.record_availability!({service_provider_id: service_provider_id,
                                         creator_company_id: requestable.try(:service_provider_id) || service_provider_id,
                                         available_at_facility_id: consignor_address_id || serving_facility_at_origin_id,
                                         driver_name: driver_name,
                                         driver_mobile_number: driver_mobile_number,
                                         status: vehicle.active_challans.where("id != ?", self.id).present? ? VehicleAvailability::BOOKED : nil})
        elsif vehicle.present? && vehicle.vehicle_availability.present?
          vehicle.record_availability!
        end
      end
    end
  end

  def update_attached_vehicle_order_with_odometer_and_hours
    return if new_record? 
    return update_sell_side_distance if attached_vehicle_order.blank?
    avo = self.attached_vehicle_order
    provided_vehicle_avo = parent_lrs.map { |lr| lr.attached_vehicle_order }.compact.first
    if avo.present? || provided_vehicle_avo.present?
      if distance_ran_changed? && extra_hours_changed?
        if SidekiqWorker.is_worker_active?(RecomputeDistanceAndHoursForChallanWorker)
          Rails.logger.info("Challan---update_attached_vehicle_order_with_odometer_and_hours---RecomputeDistanceAndHoursForChallanWorker---")
          RecomputeDistanceAndHoursForChallanWorker.perform_async(self.id)
        else
          Rails.logger.info("Challan---update_attached_vehicle_order_with_odometer_and_hours---DelayedJob---")
          self.send_later(:recompute_distance_and_hours)
        end
      else
        if distance_ran_changed?
          if SidekiqWorker.is_worker_active?(RecomputeDistanceForChallanWorker)
            Rails.logger.info("Challan---update_attached_vehicle_order_with_odometer_and_hours---RecomputeDistanceForChallanWorker---")
            RecomputeDistanceForChallanWorker.perform_async(self.id)
          else
            Rails.logger.info("Challan---update_attached_vehicle_order_with_odometer_and_hours---DelayedJob---")
            self.send_later(:recompute_distance!)
          end
        end
        if extra_hours_changed?
          if SidekiqWorker.is_worker_active?(RecomputeHoursForChallanWorker)
            Rails.logger.info("Challan---update_attached_vehicle_order_with_odometer_and_hours---RecomputeHoursForChallanWorker---")
            RecomputeHoursForChallanWorker.perform_async(self.id)
          else
            Rails.logger.info("Challan---update_attached_vehicle_order_with_odometer_and_hours---DelayedJob---")
            self.send_later(:recompute_hours!)
          end
        end        
      end
    end
  end

  def recompute_distance_and_hours
    recompute_distance!
    recompute_hours!
  end

  def update_sell_side_distance
    return unless distance_ran_changed?
    _sell_side = requestable_for_billing
    _sell_side = requestable_for_billing.try(:trip_order) if requestable_for_billing_is_manifest?
    _sell_side.compute_rate_offline if _sell_side.try(:automatic_charge_computation_required?)
  end

  def recompute_distance!
    TransportOrder.transaction do
      provided_vehicle_avo = parent_lrs.detect(&:attached_vehicle_order).try(:attached_vehicle_order)
      apvos = [self.attached_vehicle_order, provided_vehicle_avo].compact.select(&:charges_only_at_vehicle_order?)
      apvos.map(&:recompute_distance!) if apvos.present?
    end
  end

  def recompute_hours!
    TransportOrder.transaction do
      provided_vehicle_avo = parent_lrs.detect(&:attached_vehicle_order).try(:attached_vehicle_order)
      apvos = [self.attached_vehicle_order, provided_vehicle_avo].compact.select(&:charges_only_at_vehicle_order?)
      if apvos.present?
        apvos.map(&:recompute_hours!)
      else
        chargeables = [self, requestable_for_billing_is_manifest? ? requestable_for_billing.try(:trip_order) : requestable_for_billing.is_a?(Lr) ? requestable_for_billing : nil].compact
        chargeables.map(&:compute_rate_and_save) if chargeables.map(&:charge_line_items).flatten.compact.detect{|cl| cl.description == TransportOrder::ADDITIONAL_HOURS_CHARGE[:description] && cl.rating_rule_id.present?}.present?
      end
    end
  end

  def update_trip_order_with_odometer_and_hours
    return unless requestable.is_a?(Manifest) && requestable.trip_order.present?
    requestable.trip_order.update_attributes({distance_ran: distance_ran,
                                              extra_hours: extra_hours}) if distance_ran_changed? || extra_hours_changed?
    requestable.trip_order.update_attributes({original_eta: original_eta,
                                              current_eta: current_eta}) if original_eta_changed? || current_eta_changed?
  end

  def check_for_vehicle_inspection
    errors.add(:attr_vehicle_number, "^Vehicle inspection failed") if rejected_vehicle?
    av    = vehicle.try(:attached_vehicles)
    _av   = get_attached_vehicle_service_provider(av) if av.present?
    errors.add(:vehicle, "Vehice is attached to #{_av.last.service_provider.name}") if av.present? && _av.present?
  end

  def extended_validation_on_create_challan
    ExtensionManager.call_extension(:validate_challan_on_create, participants, challan: self, user: get_current_user)
  end

  def get_attached_vehicle_service_provider(av)
    time = ready_for_pickup_at.presence || Time.current
    av.where(service_receiver_id: shipper_id).
      where("service_provider_id <> ?", service_provider_id).
      where('starts_at <= ? and ends_at > ?', time, time)
  end

  def get_current_user
    return unless Challan.respond_to?(:stamper_class) && Challan.stamper_class.respond_to?(:stamper)
    User.find_by_id(Challan.stamper_class.stamper) if Challan.stamper_class.stamper.present?
  end

  def compute_orig_eta(in_dispatch_date=nil)
    dispatched_at = in_dispatch_date.presence || dispatch_date.presence || Time.now
    transit_time = service_lane_transit_time
    (transit_time.present? && (dispatched_at + transit_time)) ||
       eta_from_requestable.presence ||
       (dispatched_at + 1.days)
  end

  def compute_current_eta(orig_eta)
    schedule_eta = requestable_for_billing.eta_by_schedule if requestable_for_billing.is_a?(Manifest)
    [orig_eta, schedule_eta].compact.max
  end

  def eta_from_requestable
    if requestable_for_billing.is_a?(Manifest) 
      requestable_for_billing.eta_by_schedule 
    elsif defined?(requestable_for_billing.original_eta)
      requestable_for_billing.original_eta
    end
  end

  def compute_pickup_expected_at(in_dispatch_date)
    requestable.respond_to?(:pickup_expected_at) && requestable.pickup_expected_at.presence ||
      in_dispatch_date.presence || dispatch_date.presence || Time.now
  end

  def get_own_service_lane
    service_lane.present? && service_lane.service_provider_id == service_provider_id ? service_lane : nil
  end

  def fetch_lane_service(lane)
     lane.presence &&
       lane.lane_services.preload(:lane_truck_types).detect { |ls| ls.provided_service_option_id == provided_service_option_id }
  end

  def service_lane_transit_time
    lane_service = fetch_lane_service(get_own_service_lane)
    transit_days, transit_hours = lane_service.transit_time_for(truck_category_id, self) if lane_service.present?
    transit_days, transit_hours = [transit_days.to_i, transit_hours.to_i]
    return nil if transit_days.zero? && transit_hours.zero?
    transit_days.zero? ? transit_hours.hours : transit_days.days
  end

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
