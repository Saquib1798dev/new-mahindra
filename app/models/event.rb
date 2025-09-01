require 'shipx/shipx_geo_coder'

class Event < ActiveRecord::Base
  include EventTypes
  include Xmlable
  # stampable

  EVENT_SEVERITIES            = ['HIGH', 'MEDIUM', 'LOW']
  ETA_COMPUTATIONAL_EVENTS    = [VEHICLE_LEFT, VEHICLE_REACHED, IN_TRANSIT]
  OPERATIONAL_EVENTS          = [OPERATIONAL, DELIVERY_ATTEMPT_FAILED, PICKUP_ATTEMPT]

  attr_accessor               :location_type, :seal_number, :event_location_vendor_facility_id, :dispatch_delay_reason_id, :operational_reason_code_id, :operational_reason_code_description, :seal_number2

  delegate                    :entity_type, :to => :event_master_record, allow_nil: true

  belongs_to                  :event_master_record
  belongs_to                  :eventable,                 :polymorphic => true
  belongs_to                  :event_location_facility,   :class_name  => 'Facility'
  has_many                    :operational_reasons, dependent: :destroy
  has_many                    :event_notification_audits, :dependent   => :destroy
  has_one                     :eta_computation_job, dependent: :destroy

  validates_presence_of       :event_master_record_id,  :message => '^Event type must be selected'
  validates_presence_of       :eventable_id
  validates_presence_of       :eventable_type
  validates_presence_of       :event_location,              :on => :create, :if => Proc.new { |e| e.at_city? }
  validates_presence_of       :event_location_facility_id,  :on => :create, :if => Proc.new { |e| e.at_facility? }
#  validates_presence_of       :event_location_vendor_facility_id,  :on => :create, :if => Proc.new { |e| e.at_vendor_facility? }

  validates_inclusion_of      :event_severity,  :in => EVENT_SEVERITIES, :allow_blank => true
  validates_presence_of       :event_type
  validate                    :eventable_specific_validations
  validate                    :extended_validate_event
  validate                    :validate_reached_destination_time, :if => Proc.new{|e| e.event_type == Event::REACHED_DESTINATION }
  validate                    :validate_pod_dispatched_date, :if => Proc.new{|e| e.event_type == Event::POD_DISPATCH_TO_COMMERCIAL }

  before_create               :set_occurred_at_if_nil
  before_create
  before_save                 :limit_description_size, :if => Proc.new{|e| e.description_changed? && e.description.to_s.size > 255 }
  before_save                 :limit_event_location, :if => Proc.new{|e|  e.event_location.to_s.size > 100 }
  before_save                 :get_event_description_for_operational_reason, :if => Proc.new{|e| e.operational_reason_code_id.present? && e.event_type == OPERATIONAL}
  before_validation           :set_event_type_and_is_notifiable, :on => :create
  before_validation           :occurred_at_should_be_valid
  before_validation           :set_location_appropriately, :on => :create
  before_validation           :set_lat_lng, :on => :create, :if =>  Proc.new{|e| e.lat.blank? && e.lng.blank? }
  after_create                :set_actual_arrival_time, :if => Proc.new{|e| [Event::VEHICLE_REACHED, Event::VEHICLE_PLACED].include?(e.event_type) } 
  after_create                :set_actual_departure_time, :if => Proc.new{|e| e.event_type == Event::VEHICLE_LEFT } 
  after_commit                :update_eventable_if_required, on: :create
  after_create                :create_operational_reason_obj, :if => Proc.new{|e| e.operational_reason_code_id.present? && OPERATIONAL_EVENTS.include?(e.event_type) }
  #validate                    :eventable_specific_validations
  validates_numericality_of   :temperature, :lat, :lng, allow_nil: true
  validate                    :validate_temperature
  # after_create                :mark_eventable_as_returned, if: Proc.new {|e| e.eventable.is_a?(Lr) && (e.event_type == Event::REQUEST_RTO)}
  # after_create                :create_child_lr_for_return_if_required, if: Proc.new { |e| e.event_type == Event::REQUEST_RTO }
  after_create                :extended_validation_after_create
  after_create                :trigger_pickup_eta_at_first_intransit_event

  # def to_xml(options = {})
  #   'super(options)'
  # end

  def can_send_gps_reached_destination?
    if eventable.is_a?(Manifest)
      return event_type == Event::VEHICLE_REACHED && (eventable.final_destination_facility_id == event_location_facility_id) && (eventable.final_destination_facility_id != eventable.origin_facility_id)
    end
    event_type == Event::REACHED_DESTINATION 
  end

  def self.tracking_event_description(event)
    return "" unless event.present?
    case event.event_type
    when Event::OUT_FOR_DELIVERY
      "Out for Delivery from #{event.event_location_display_name}"
    when Event::DISPATCHED
      "Dispatched from #{event.event_location_display_name}"
    when Event::VEHICLE_REACHED
      "Arrived at #{event.event_location_display_name}"
    when Event::VEHICLE_LEFT
      "Left from #{event.event_location_display_name}"
    when Event::IN_TRANSIT
      "At #{event.event_location_display_name}"
    when Event::CREATED
      event.entity_type == "Lr" ? "LR Created" : event.display_description
    when Event::GENERAL
      event.entity_type == 'ManifestLr' && event.description.include?('Unloaded') ?  "Unloaded at #{event.event_location_display_name}" : event.display_description
    when Event::OUT_FOR_PICKUP
      "Out for Pickup from #{event.event_location_display_name} (#{event.description})"
    when Event::PICKUP_ATTEMPT
      "Pickup Attempted - Reason: #{event.description}"
    else
      event.display_description
    end
  end

  def participants
    eventable.try(:participants) if eventable.respond_to?(:participants) && eventable.try(:participants).present?
  end

  def extended_validate_event
    if participants.present?
      if event_type == Event::DISPATCHED && eventable.respond_to?(:delivery_challan) && eventable.delivery_challan.present?
        participants << {delivery_challan_service_provider: eventable.try(:delivery_challan).try(:service_provider_id)}
      end
      ExtensionManager.call_extension(:validate_event_on_create, participants, event: self, user: get_current_user)
    end
  end

  def get_current_user
    return unless Event.respond_to?(:stamper_class) && Event.stamper_class.respond_to?(:stamper)
    User.find_by_id(Event.stamper_class.stamper) if Event.stamper_class.stamper.present?
  end

  # NOTE obj.class.name will give 'Quote'
  # NOTE obj.class.class_name will give 'Request'
  def self.event_type_list(eventable_obj, current_user)
    event_types = []
    if eventable_obj.present?
      event_types = eventable_obj.respond_to?(:selectable_event_types) ?
                      eventable_obj.selectable_event_types :
                      EventMasterRecord.selectable_by_type(eventable_obj.class.name)
    end
    event_types.select { |em| current_user.subscribed_creatable_event_types?(em.entity_type, em.name) }.compact.uniq.map { |em| [Event.humanized_for_drop_down(em.name), em.id] }.selectify('One')
  end

  def self.event_serverity_list
    EVENT_SEVERITIES.map { |s| [s.humanize, s ]}
  end

  def self.temperature_required?(event_type)
    TEMPERATURE_EVENT_TYPES.include?(event_type)
  end

  def self.humanized_for_drop_down(event_type)
    if event_type == ETA_MODIFIED
      "ETA Modified"
    elsif event_type == POD_COPY_RECEIVED
      "POD Copy Received"
    elsif event_type == EPOD_COPY_RECEIVED
      "EPOD Copy Received"
    elsif event_type == POD_COPY_RECEIVED_FOR_INVOICING
      "POD Copy Received for Invoicing"
    elsif event_type == EPOD_COPY_VERIFIED
      "EPOD Copy Verified"
    elsif event_type == POD_DISPATCH_TO_COMMERCIAL
      "POD Dispatched to Commercial"
    elsif event_type == DELIVERY_ATTEMPT_FAILED
      "Delivery Attempt Failed"
    elsif event_type == REQUEST_RTO
      "Request RTO"
    else
      event_type.humanize
    end
  end

  def humanized_event_type
    if event_type == ETA_MODIFIED
      "ETA Modified"
    elsif event_type == POD_COPY_RECEIVED
      "POD Copy Received"
    elsif event_type == EPOD_COPY_RECEIVED
      "EPOD Copy Received"
    elsif event_type == POD_COPY_RECEIVED_FOR_INVOICING
      "POD Copy Received for Invoicing"
    elsif event_type == EPOD_COPY_VERIFIED
      "EPOD Copy Verified"
    elsif event_type == POD_DISPATCH_TO_COMMERCIAL
      "POD Dispatched to Commercial"
    elsif event_type == DELIVERY_ATTEMPT_FAILED
      "Delivery Attempt Failed"
    elsif event_type == REQUEST_RTO
      "Request RTO"
    elsif event_type == RTO
      "RTO"
    else
      event_type.humanize
    end
  end

  def self.show_vendor_facility?(eventable_obj, event_type=nil)
    return false # significant perf issues. Disabling now
    event_type.blank? || event_type != DISPATCHED
  end

  def self.temperature_controlled?(eventable)
    eventable.respond_to?(:temperature_controlled?) && eventable.temperature_controlled?
  end

  def self.show_event_city_for_dispatched_lr?(eventable_obj, event_type=nil)
    event_type.present? && event_type == DISPATCHED && 
    (eventable_obj.is_a?(Manifest) || (eventable_obj.is_a?(Lr) && eventable_obj.try(:consignor_address_id).blank?))
  end

  def self.show_city_as_event_location?(eventable_obj, event_type=nil, current_user = nil)
    event_type != DISPATCHED || defined?(eventable_obj.can_dispatch_from_city?) && eventable_obj.can_dispatch_from_city? || (eventable_obj.is_a?(Manifest) && eventable_obj.can_trasloading_trip_dispacted_from_city(current_user))
  end

  def description
    d = read_attribute(:description)
    d.try(:gsub, "\n", "<br />")
  end

  def display_description
    description.presence || humanized_event_type
  end

  def eventable_customer_ids
    if eventable.present? && eventable.respond_to?(:customer_ids)
      eventable.customer_ids
    else
      []
    end
  end

  def eventable_service_provider_id
    if eventable.present? && eventable.respond_to?(:service_provider_id)
      eventable.service_provider_id
    end
  end

  def self.event_location_facility_list(eventable_obj, current_user, event_type=nil)
    return [] unless eventable_obj.present? && eventable_obj.respond_to?(:event_location_facility_list)
    eventable_obj.event_location_facility_list(current_user, event_type)
  end

  def self.event_location_vendor_facility_list(eventable_obj, current_user)
    from_coordinate = current_user.try(:primary_facility).try(:coordinate)
    current_user.employed_by.vendor_facility_list(from_coordinate)
  end

  def location(current_company=nil)
    if event_location_facility.present?
      #event_location_facility.show_name(current_company.try(:id))
      event_location_facility.full_name
    else
      event_location
    end
  end

  def get_lat_lng
    lat, lng = nil
    if event_location_facility.present?
      lat, lng = event_location_facility.try(:latlng)
    else
      city = City.city_for(event_location)
      return [nil, nil] if city.blank? 
      city.set_coordinate
      coordinate = city.coordinate if city.try(:coordinate).try(:lat).present?
      return nil if coordinate.blank?
      lat, lng = coordinate.try(:latlng)
    end
    [lat, lng]
  end

  def update_lat_lng_for_intransit
    return unless event_type == Event::IN_TRANSIT || event_type == Event::DISPATCHED
    lat, lng = get_lat_lng
    self.update_attributes(lat: lat, lng: lng) if lat.present? && lng.present?
  end

  def reported
    if reported_by.present?
      reported_by
    else
      self.creator&.name
    end
  end

  def recorded_by
    self.creator&.name
  end

  def notification_master_record
    if is_notifiable
      @notification_master_record ||= event_master_record.notification_master_record
    end
  end

  def update_eventable_if_required
    #after save callback
    eventable.xapian_mark_needs_index if eventable.respond_to?(:xapian_mark_needs_index)
    
    if SidekiqWorker.is_worker_active?(OfflineEventableWorker)
      Rails.logger.info("event---GeneratePdfSendMailWorker---")
      OfflineEventableWorker.perform_in(10.seconds, self.id)
    else
      Rails.logger.info("event---offline_eventable_updates---")
      send_later :offline_eventable_updates
    end
    return unless [POD_COPY_RECEIVED_FOR_INVOICING, EPOD_COPY_VERIFIED, POD_COPY_RECEIVED, POD_DISPATCH_TO_COMMERCIAL, EPOD_COPY_RECEIVED, DISPATCHED, READY_FOR_INVOICE, SKIP_MANIFEST_STOP, CLOSE, RECEIVED_BY_CONSIGNEE].include?(event_type)
    online_eventable_updates
  end

  def online_eventable_updates
    if eventable.is_a?(Manifest) && event_location_facility_id.present? && event_type == SKIP_MANIFEST_STOP
      eventable.skip_stop(event_location_facility_id, temperature.present?)
    elsif eventable.is_a?(Quote) && event_type == Event::CLOSE
      update_quote_status
    elsif [POD_COPY_RECEIVED_FOR_INVOICING, EPOD_COPY_VERIFIED, POD_COPY_RECEIVED, POD_DISPATCH_TO_COMMERCIAL, EPOD_COPY_RECEIVED ].include?(event_type) && eventable.respond_to?(:propagate_pod_event!)
      eventable.propagate_pod_event!(event_location_facility, creator_id, occurred_at, description, event_type)
    elsif event_type == RECEIVED_BY_CONSIGNEE && eventable.respond_to?(:propogate_received_by_consignee_event!)
      eventable.propogate_received_by_consignee_event!(event_location_facility, creator_id, occurred_at, description)
    end
  end

  def create_operational_reason_obj
    if eventable.present? && operational_reason_code_id.present?
      Event.transaction do
        case eventable
        when Manifest
          create_operational_reason_for_manifest(eventable)
        when Challan
          create_operational_reason_for_challan(eventable)
        when Lr
          create_operational_reason_for_lr(eventable)
        end
      end
    end
  end

  def create_operational_reason_for_challan(challan)
    challan_or = create_eventable_operational_reason(challan)
    return unless challan.requestable_for_billing.present?

    if SidekiqWorker.is_worker_active?(OfflineOperationalReasonCreationForChallanWorker)
      Rails.logger.info("Event---create_operational_reason_for_challan---OfflineOperationalReasonCreationForChallanWorker---")
      OfflineOperationalReasonCreationForChallanWorker.perform_async(id, self.class.name, challan.id, challan_or&.id, challan_or&.class&.name)
    else
      Rails.logger.info("Event---create_operational_reason_for_challan---DelayedJob---")
      send_later(:offline_operational_reason_creation_for_challan, challan, challan_or)
    end
  end


  def offline_operational_reason_creation_for_challan(challan, challan_or=nil)
    requestable = challan.requestable_for_billing
    case requestable
    when Manifest
      create_operational_reason_for_manifest(requestable, challan_or)
    when Lr
      create_operational_reason_for_lr(requestable, challan_or)
    end
  end

  def create_operational_reason_for_manifest(manifest, challan_or = nil)
    manifest_or = create_eventable_operational_reason(manifest, challan_or)
    challan_or_to_send = challan_or.present? ? challan_or : manifest_or
    if SidekiqWorker.is_worker_active?(OfflineOperationalReasonCreationForManifestWorker)
      Rails.logger.info("Event---create_operational_reason_for_manifest---OfflineOperationalReasonCreationForManifestWorker---")
      OfflineOperationalReasonCreationForManifestWorker.perform_async(id, self.class.name, manifest.id, challan_or_to_send&.id, challan_or_to_send&.class&.name)
    else
      Rails.logger.info("Event---create_operational_reason_for_manifest---DelayedJob---")
      send_later(:offline_operational_reason_creation_for_manifest_lrs, manifest, challan_or_to_send)
    end
  end

  def offline_operational_reason_creation_for_manifest_lrs(manifest, manifest_or=nil)
    manifest.manifest_lrs.each do |mlr|
      create_operational_reason_for_lr(mlr.lr, manifest_or) if ((mlr.loaded_at.presence || mlr.dispatched_at.presence || mlr.created_at) <= occurred_at) && (mlr.unloaded_at.blank? || occurred_at <= mlr.unloaded_at)
    end if manifest.present? && manifest.manifest_lrs.present?
  end

  def create_operational_reason_for_lr(lr, lr_or = nil)
    lr_op_rn = create_eventable_operational_reason(lr, lr_or) if lr.is_a?(Lr) && lr.operational_reasons.find_by_event_id(id).blank?
    lr_or_to_send = lr_or.present? ? lr_or : lr_op_rn

    if SidekiqWorker.is_worker_active?(OfflineOperationalReasonCreationWorker)
      Rails.logger.info("Event---create_operational_reason_for_lr---OfflineOperationalReasonCreationWorker---")
      OfflineOperationalReasonCreationWorker.perform_async(id, self.class.name, lr.id, lr_or_to_send&.id, lr_or_to_send&.class&.name)
    else
      Rails.logger.info("Event---create_operational_reason_for_lr---DelayedJob---")
      send_later(:offline_operational_reason_creation_for_outsourced_and_outsourced_from_lr, lr, lr_or_to_send)
    end
  end


  def offline_operational_reason_creation_for_outsourced_and_outsourced_from_lr(lr, lr_op_reason=nil)
    [lr.outsourced_lr, lr.outsourced_from_lr].compact.each do |l|
      create_eventable_operational_reason(l, lr_op_reason) if l.is_a?(Lr) && l.operational_reasons.find_by_event_id(id).blank?
    end
  end

  def create_eventable_operational_reason(evntable, ors=nil)
    evntable.operational_reasons.create!(
                event_id: id,
                reason_code: operational_reason_code_description.presence || ors.try(:reason_code),
                reason_code_id: operational_reason_code_id.presence || ors.try(:reason_code_id),
                creator_id: creator_id,
                occurred_at: occurred_at
                ) if operational_reason_code_id.present? || ors.try(:reason_code_id).present?
  end

  def update_quote_status
    status = eventable.all_lrs_delivered_or_canceled? ? Request::CLOSED : Request::CONSIGNMENTS_CREATED
    eventable.update_attributes!(:status => status)
    eventable.build_consignment_created_event if status == Request::CONSIGNMENTS_CREATED
  end

  
  def offline_eventable_updates
    Lr.transaction do
      create_eta_computation_job if ETA_COMPUTATIONAL_EVENTS.include?(event_type)

      if event_type == DISPATCHED
        all_attributes = self.attributes
        dispatch_attributes = {:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name("Lr", DISPATCHED).try(:id),
                               :description => all_attributes["description"],
                               :event_location_facility_id => all_attributes["event_location_facility_id"],
                               :event_location => all_attributes["event_location"],
                               :reported_by => all_attributes["reported_by"],
                               :creator_id  => creator_id,
                               :occurred_at => all_attributes["occurred_at"].to_time + 30.seconds}
        if eventable.is_a?(Manifest)
          eventable.dispatch!(dispatch_attributes)
          # eventable.send_later(:handle_outsourced_delivery, dispatch_attributes)
          if eventable.delivery?
            if SidekiqWorker.is_worker_active?(ReassignDeliveryBranchIfRequiredWorker)
              Rails.logger.info("Event---offline_eventable_updates---ReassignDeliveryBranchIfRequiredWorker---")
              eventable.lrs.each do |lr|
                ReassignDeliveryBranchIfRequiredWorker.perform_async(
                  lr.id,
                  eventable.id,
                  eventable.class.name
                )
              end
            else
              Rails.logger.info("Event---offline_eventable_updates---DelayedJob---")
              eventable.lrs.each { |lr| lr.send_later(:reassign_delivery_branch_if_required, eventable) }
            end
          end
          # CT: on a Trip's dispatch
          # outsourced delivery: individual tasks for each LR but no
          # task for the trip
          # normal delivery: a task for the trip as well sub tasks for
          # each LR
          # any other: a task for the trip
          if eventable.delivery? && eventable.outsourced_delivery?
            rule = Ct::TrackingRule.find_best_match(eventable)
            eventable.added_lrs.each { |lr|
              Ct::Task.setup_tracking(lr, dispatch_attributes[:occurred_at], rule)
            }
          elsif eventable.delivery?
            Ct::Task.setup_tracking(eventable, dispatch_attributes[:occurred_at])
            eventable.added_lrs.each { |lr|
              Ct::Task.setup_tracking(lr, dispatch_attributes[:occurred_at])
            }
          else
            Ct::Task.setup_tracking(eventable, dispatch_attributes[:occurred_at])
          end
        elsif eventable.is_a?(VehicleOrder) && !(eventable.delivered? || eventable.canceled?)
          [eventable.requestable, eventable.secondary_transport_orders].compact.flatten.uniq.each do |_to|
            (_to.is_a?(Manifest) && !_to.dispatched?) ? _to.dispatch(dispatch_attributes) : _to.dispatch!(dispatch_attributes)
          end
        elsif eventable.is_a?(Lr) && !(eventable.delivered? || eventable.canceled?)
          
          eventable.dispatch!(dispatch_attributes, create_event=false) if !eventable.dispatched? || eventable.dispatch_date.blank? || occurred_at.blank? || (eventable.dispatch_date - occurred_at).abs > 1.minute
          if eventable.manifests.count.zero?
            Ct::Task.setup_tracking(eventable, dispatch_attributes[:occurred_at])
          end
        end
        if (eventable.is_a?(Lr) || eventable.is_a?(Manifest)) && eventable.secondary_transport_orders.present?
          eventable.secondary_transport_orders.map(&:compute_rate_offline)
        end
      elsif event_type == READY_FOR_INVOICE && eventable.is_a?(Lr)
         eventable.update_attributes!(:pending_charge_updates => false)
         eventable.generate_invoice_offline
      elsif event_type == REACHED_DESTINATION  && eventable.is_a?(Lr)
        eventable.update_vehicle_arrived_at_destination_at(occurred_at)
        if eventable.challan.is_a?(Challan) && can_send_gps_reached_destination?
          if SidekiqWorker.is_worker_active?(TriggerGpsReachedDestinationEventWorker)
            Rails.logger.info("Event---offline_eventable_updates---TriggerGpsReachedDestinationEventWorker---")
            TriggerGpsReachedDestinationEventWorker.perform_async(eventable.challan.id, eventable.challan.class.name)
          else
            Rails.logger.info("Event---offline_eventable_updates---DelayedJob---")
            eventable.challan.send_later(:trigger_gps_reached_destination_event)
          end
        end
      end

      if eventable.is_a?(Manifest)
        lrs = event_type == DISPATCHED ? eventable.added_lrs : eventable.lrs
        if SidekiqWorker.is_worker_active?(UpdateLastEventAtWorker)
          Rails.logger.info("Event---offline_eventable_updates---TriggerGpsReachedDestinationEventWorker---")
          lrs.select { |lr| !lr.delivered? && !lr.canceled? }.each { |lr| UpdateLastEventAtWorker.perform_in(10.seconds, lr.id) }
        else
          Rails.logger.info("Event---offline_eventable_updates---DelayedJob---")
          lrs.select { |lr| !lr.delivered? && !lr.canceled? }.each { |lr| lr.send_later(:update_last_event_at!) }
        end
        eventable.update_last_event_details!

        if eventable.challan.is_a?(Challan)
          eventable.challan.trigger_analytics_job_for_analytics_challan
          if can_send_gps_reached_destination?
            if SidekiqWorker.is_worker_active?(TriggerGpsReachedDestinationEventWorker)
              Rails.logger.info("Event---offline_eventable_updates---TriggerGpsReachedDestinationEventWorker---")
              TriggerGpsReachedDestinationEventWorker.perform_async(eventable.challan.id, eventable.challan.class.name)
            else
              Rails.logger.info("Event---offline_eventable_updates---DelayedJob---")
              eventable.challan.send_later(:trigger_gps_reached_destination_event)
            end
          end
        end
        if event_type == "IN_TRANSIT" && reported_by == "Auto-tracking"
         if lat.present? && lng.present?
            coordinate = Coordinate.new(lat: lat.to_f, lng: lng.to_f)
          else
            loc  = ShipxGeoCoder.reverse_geocode(event_location, shipx_customer.try(:id))
           state = loc.state_name.presence || loc.state
           _event_location =  [loc.city, state].join(", ") if loc.present?
           coordinate = get_coordinate(_event_location)
           if coordinate.blank?
           _event_location = [loc.district, state].join(", ")
           coordinate = get_coordinate(_event_location)
           end
         end
           _event_location = _event_location.present? ? _event_location : event_location
           recompute_eta_if_required!(coordinate, occurred_at, _event_location)
        end
      elsif eventable.respond_to?(:update_last_event_at!)
        eventable.update_last_event_at!
      end

      if eventable.is_a?(Challan)
        eventable.trigger_analytics_job_for_analytics_challan
        if can_send_gps_reached_destination?
          if SidekiqWorker.is_worker_active?(TriggerGpsReachedDestinationEventWorker)
            Rails.logger.info("Event---offline_eventable_updates---TriggerGpsReachedDestinationEventWorker---")
            TriggerGpsReachedDestinationEventWorker.perform_async(eventable.id, eventable.class.name)
          else
            Rails.logger.info("Event---offline_eventable_updates---DelayedJob---")
            eventable.send_later(:trigger_gps_reached_destination_event)
          end
        end
      end

      if event_type.in?([VEHICLE_LEFT, IN_TRANSIT, VEHICLE_REACHED, OUT_FOR_DELIVERY, DELIVERED, NO_TRACE, NO_NEW_UPDATE])
        _trackable = case eventable
                     when Manifest then eventable
                     when Lr then eventable
                     when Challan then eventable.requestable_for_billing.presence || eventable.requestable
                     else nil
                     end
        auto_close_check = event_type != DELIVERED # do not check auto close for DELIVERED
        Ct::Task.auto_close_tracking_task(_trackable, auto_close_check) if _trackable.present?
      end

      _entity_type = case eventable&.class&.name
          when "ServiceProvider" then "Company"
          when "Shipper" then "Company"
          else eventable&.class&.name
          end
       generate_task_based_on_task_rules if TaskRule::SUPPORTED_ENTITIES.include?(_entity_type)
    end
  end

  def generate_task_based_on_task_rules
    selected_rules = eligible_task_rules
    return unless selected_rules.present?
    _eventable = eventable.class.name == 'Vehicle' ? eventable.subscribed_vehicle_for(creator.employed_by)  : eventable
    selected_rules.each do |selected_rule|
     hold = fetch_or_create_eventable_hold(selected_rule, _eventable) if auto_hold_required?(selected_rule, _eventable)
     create_ct_tasks(hold, selected_rule, _eventable)
    end
  end

  def eligible_task_rules
    _shipx_customer_id = shipx_customer&.id.presence || creator&.employed_by&.shipx_customer_id
    _entity_type = case eventable&.class&.name
          when "ServiceProvider" then "Company"
          when "Shipper" then "Company"
          else eventable&.class&.name
          end
    task_rules_by_activities = TaskRule.where(shipx_customer_id: _shipx_customer_id, event_type: event_type, entity_type: _entity_type).group_by(&:activity)
    task_rules_by_activities.map do |activity, task_rules|
      task_rules.sort_by(&:sequence).detect { |tr| tr.applicable?(self) }
    end.compact
  end

  def auto_hold_required?(selected_rule, _eventable)
    selected_rule&.auto_hold_type_id.present? && _eventable.respond_to?(:holds)
  end

  def fetch_or_create_eventable_hold(selected_rule, _eventable)
    hold = _eventable.class.name == 'Lr' ? _eventable.consignment_holds.where(hold_type: selected_rule.hold_type).last : _eventable.holds.where(hold_type_id: selected_rule&.auto_hold_type_id).last
    hold = put_eventable_on_hold(selected_rule, _eventable) if hold.blank?
    hold
  end

  def put_eventable_on_hold(selected_rule, _eventable)
    _entity_type = case _eventable&.class&.name
          when "ServiceProvider" then "Vendor"
          when "Shipper" then "Customer"
          else _eventable&.class&.name
          end
    event_master_record_id = EventMasterRecord.where(entity_type: _entity_type, name: Event::HOLD).first.try(:id)
    hold         = _eventable.class.name == 'Lr' ? _eventable.consignment_holds.create!(hold_type: selected_rule.hold_type) : _eventable.holds.create!(hold_type_id: selected_rule&.auto_hold_type_id)
    _description = _eventable.class.name == 'Lr' ? ConsignmentHold.hold_event_description(selected_rule&.hold_type) : HoldType.hold_event_description(selected_rule&.auto_hold_type_id)
    _eventable.events.create!(creator_id: creator_id,
                          event_type: Event::HOLD,
                          event_master_record_id: event_master_record_id,
                          occurred_at: Time.current,
                          event_location_facility_id: event_location_facility_id,
                          description: _description)
    hold
  end

  def create_ct_tasks(hold, selected_rule, _eventable)
    company_id             = selected_rule&.shipx_customer_id
    customer_id, vendor_id = company_ids_from_eventable(_eventable)
    group                  = Ct::Group.find_best_match(company_id, customer_id, vendor_id)
    assigned_to_facility   = selected_rule.get_task_assigned_to_facility(self, _eventable)
    _eventable = event_type == Event::MARKET_VEHICLE_REQUEST_CREATED ? _eventable.market_vehicle_auths.last : _eventable
    auto_close_after      = Time.current + selected_rule&.auto_close_after_hours&.minute if selected_rule.auto_closure_allowed? && event_type != Event::MARKET_VEHICLE_REQUEST_CREATED

    if group.present?
       task = _eventable.ct_tasks.create!({task_type_id: selected_rule.task_type_id,
                    start_no_earlier_than: Time.current,
                    task_priority: selected_rule&.task_type&.task_priority,
                    hold_id: hold&.id,
                    task_rule_id: selected_rule&.id,
                    location_id: assigned_to_facility&.id,
                    group_id: group&.id,
                    status: Ct::Task::OPEN,
                    creator_id: creator_id,
                    customer_id: customer_id,
                    transporter_id: vendor_id,
                    auto_close_after: auto_close_after,
                    notes: "" })

      if event_type == Event::MARKET_VEHICLE_REQUEST_CREATED
        _eventable.update_market_vehicle_auths(task)
      elsif eventable.class.name == "RevisionRequestHeader" && !eventable.entityable.is_a?(Contract)
        if eventable.auto_approve_or_reject.to_s.downcase == "approve"
          task.update_task({state: "approved" ,ct_task: {notes: "Auto Approved"}})
        elsif eventable.auto_approve_or_reject.to_s.downcase == "reject"
          task.update_task({state: "rejected" ,ct_task: {notes: "Auto Rejected"}})
        end
      end
    end
  end

  def company_ids_from_eventable(_eventable)
    _eventable = _eventable.is_a?(RevisionRequestHeader) ? _eventable.entityable : _eventable
    if ["Lr", "Manifest",].include?(_eventable.class.name)
      [_eventable.shipper_id, _eventable.service_provider_id]
    elsif _eventable.class.name == 'Contract'
      [_eventable.customer_id, _eventable.vendor_id]
    elsif _eventable.class.name == 'Quote'
      [_eventable.shipper_id, _eventable.service_provider_id]
    elsif _eventable.class.name == 'SupplementaryServiceOrder'
      [_eventable.customer_id, _eventable.service_provider_id]
    elsif _eventable.class.name == 'Invoice'
      [_eventable.customer_id, _eventable.vendor_id]
    elsif (_eventable.respond_to?(:requestable) && _eventable.requestable.present?) || (_eventable.respond_to?(:vendor_bill?) && _eventable.vendor_bill?)
      [_eventable.service_provider.id, _eventable.service_provider.id]
    elsif _eventable.class.name == 'Pod'
      [_eventable&.lr&.shipper_id, _eventable&.lr&.service_provider_id]
    else
      [nil, nil]
    end
  end


  def get_coordinate(event_loc)
    city = City.city_for(event_loc)
    city.set_coordinate if city.present?
    coordinate = city.coordinate if city.try(:coordinate).try(:lat).present?
    return nil if coordinate.blank?
    coordinate
  end

  def recompute_eta_if_required!(coordinate, event_time, event_loc)
    return if eventable.delivery?
    return unless eventable.auto_recompute_eta?
    if coordinate.blank?
      city = City.city_for(event_loc)
      city.set_coordinate if city.present?
      coordinate = city.coordinate if city.try(:coordinate).try(:lat).present?
    end
    eventable.recompute_eta_from_intransit(coordinate, event_time) if coordinate.try(:lat).present?
  end

  def shipx_customer
    @shipx_customer ||= eventable.shipx_customer
  end

  def sms_sender_id
    shipx_customer.try(:sms_sender_id)
  end

  def custom_notification_subject(company_role_type, channel)
    ExtensionManager.call_extension(:custom_notification_subject, participants,  event: self, company_role_type: company_role_type, channel: channel) if participants.present? && notification_master_record.present?
  end

  def notification_subject(company_role_type, channel)
    subject = custom_notification_subject(company_role_type, channel)
    subject = subject.first if subject.present?
    subject = notification_master_record.try(:subject_line, eventable, company_role_type) if subject.blank?
    subject
  end

  def email_subject(company_role_type)
    "#{TranstechHelper.email_prefix(eventable)} #{notification_subject(company_role_type, EMAIL)}"
  end

  def shipx_message_subject(company_role_type)
    "#{notification_subject(company_role_type, SHIPX_MESSAGE)}"
  end

  def sms_content(company_role_type)
    template, content_id = TemplateHelper.sms_template_with_content_id(template_base_name(company_role_type), template_priority_order(company_role_type), eventable.try(:shipx_customer).try(:id))
    errors.add(:base, 'Template not found') unless template.present?
    new_sms_xml = append_event_creator_details_xml(eventable.sms_xml(self))
    new_sms_xml = append_event_location_details_xml(new_sms_xml)
    return unless new_sms_xml.present?
    [ShipX::Xslt.new(template).apply_to(new_sms_xml), content_id] if template.present? && eventable.respond_to?(:sms_xml)
  end

  def email_content(company_role_type)
    #logger here 
    template = TemplateHelper.template(EMAIL, template_base_name(company_role_type), template_priority_order(company_role_type))
    #logger here
    errors.add(:base, 'Template not found') unless template.present?
    new_email_xml = append_event_creator_details_xml(eventable.email_xml(self))
    new_email_xml = append_event_location_details_xml(new_email_xml)
    return unless new_email_xml.present?
    ShipX::Xslt.new(template).apply_to(new_email_xml) if template.present? && eventable.respond_to?(:email_xml)
  end

  def shipx_message_content(company_role_type)
    template = TemplateHelper.template(SHIPX_MESSAGE, template_base_name(company_role_type), template_priority_order(company_role_type))
    errors.add(:base, 'Template not found') unless template.present?
    new_shipx_message_xml = append_event_creator_details_xml(eventable.shipx_message_xml(self))
    new_shipx_message_xml = append_event_location_details_xml(new_shipx_message_xml)
    return unless new_shipx_message_xml.present?
    ShipX::Xslt.new(template).apply_to(new_shipx_message_xml) if template.present? && eventable.respond_to?(:shipx_message_xml)
  end

  def append_event_creator_details_xml(eventable_email_xml)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('name', creator.try(:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('email', creator.try(:email)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('mobile-number', creator.try(:mobile_number)) }
    end

    creator_email_xml = to_xml(skip_instruct: true, only: {}, methods: nil, procs: procs, include: {}, root: 'event-creator')
    doc = Nokogiri::XML(eventable_email_xml).root
    doc.last_element_child.after(creator_email_xml)
    doc
  end

  def append_event_location_details_xml(eventable_email_xml)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('event-location', event_location)}
      a.push Proc.new { |op, rec| op[:builder].tag!('event-location-facility-name', event_location_facility&.name)}
      a.push Proc.new { |op, rec| op[:builder].tag!('event-location-facility-code', event_location_facility&.code)}
      a.push Proc.new { |op, rec| op[:builder].tag!('event-location-lat', lat.to_f)}
      a.push Proc.new { |op, rec| op[:builder].tag!('event-location-lng', lng.to_f)}
      a.push Proc.new { |op, rec| op[:builder].tag!('event-location-display-name', event_location_display_name)}
    end

    event_location_xml = to_xml(skip_instruct: true, only: {}, methods: nil, procs: procs, include: {}, root: 'event-location-detail')
    doc = Nokogiri::XML(eventable_email_xml.to_xml).root
    doc.last_element_child.after(event_location_xml)
    doc
  end

  def at_facility?
    at_own_facility? || at_vendor_facility?
  end

  def at_vendor_facility?
    location_type == 'vendor_facility'
  end

  def at_own_facility?
    location_type == 'event_facility'
  end

  def at_city?
    location_type == 'city'
  end

  def event_location_display_name
    event_location_facility.present? ? "#{event_location_facility.print_name}" : "#{event_location}"
  end

  def recorded_at
    created_at
  end

  def show_temperature
    temperature.present? ? "#{temperature}\u2103" : ""
  end

  def default_event_city(event_type)
    eventable.present? && defined?(eventable.default_event_city) && eventable.default_event_city(event_type).presence
  end

  def template_base_name(company_role_type)
    notification_master_record.try(:template_base_name, company_role_type) if is_notifiable
  end

  def set_actual_arrival_time 
    if event_location_facility.present?
      if SidekiqWorker.is_worker_active?(FetchAndSetActualArrivalTimeFromEventWorker)
        Rails.logger.info("Event---set_actual_arrival_time---FetchAndSetActualArrivalTimeFromEventWorker---")
        FetchAndSetActualArrivalTimeFromEventWorker.perform_async(self.id)
      else
        Rails.logger.info("Event---set_actual_arrival_time---DelayedJob---")
        self.send_later(:fetch_and_set_actual_arrival_time_from_event)
      end
    end
  end

  def set_actual_departure_time
    return unless eventable.is_a?(Manifest) && event_location_facility.present?
    dest_stop = eventable.planned_stops.last
    if dest_stop.try(:facility) == event_location_facility
      if SidekiqWorker.is_worker_active?(RecordClosureDataOnStopWorker)
        Rails.logger.info("Event---set_actual_departure_time---RecordClosureDataOnStopWorker---")
        RecordClosureDataOnStopWorker.perform_async(
          eventable.id,
          eventable.class.name,
          dest_stop.id,
          occurred_at,
          nil
        )
      else
        Rails.logger.info("Event---set_actual_departure_time---DelayedJob---")
        eventable.send_later(:record_closure_data_on_stop, dest_stop, occurred_at, nil)
      end
    end
  end

  def fetch_and_set_actual_arrival_time_from_event
    if eventable.is_a?(Manifest) || eventable.is_a?(TransportOrder)
      _obj = eventable.is_a?(Manifest) ? eventable : eventable.requestable
      return unless _obj.is_a?(Manifest)
      ps = _obj.fetch_valid_planned_stop(event_location_facility)

      return unless ps.present?
      _old_act_arr_time = ps.act_arrival_time
      if event_type == Event::VEHICLE_REACHED || _old_act_arr_time.blank?
        ps.record_act_arrival_time(occurred_at) 
        _obj.recompute_current_time(ps, Manifest::ARRIVAL_DELAY, _old_act_arr_time)
      end
    end
  end

  def notification_audit_header_details
    return {} if eventable.blank?
    case 
    when eventable.is_a?(Contract)
      {name: eventable.name, customer_name: eventable.try(:customer_name), vendor_name: eventable.try(:vendor_name)}  
    when eventable.is_a?(Company)
      {name: eventable.name} 
    when eventable.is_a?(Driver)
      {name: eventable.name, mobile_number: eventable.mobile_number, license: eventable.license} 
    when eventable.is_a?(Invoice)
      {"shipx_ref#".to_sym => eventable.id, "vendor_invoice_number#".to_sym => eventable.number, customer_name: eventable.customer.try(:name), vendor_name: eventable.vendor.try(:name),invoice_date: TranstechHelper.notify_date_without_time(eventable.invoice_date)} 
    when eventable.is_a?(Manifest)
      {"trip_number#".to_sym => eventable.number, date: TranstechHelper.notify_date_without_time(eventable.manifest_date), lane_name: eventable.lane.name} 
    when eventable.is_a?(Request)
      {"number#".to_sym => eventable.number, shipper_name: eventable.shipper.name, status: eventable.status} 
    when eventable.is_a?(Response)
      {"number#".to_sym => eventable.number, service_provider: eventable.service_provider.name} 
    when eventable.is_a?(TransportOrder)
      {eventable.type.to_sym  => eventable.number, summary: eventable.summary} 
    when eventable.is_a?(User)
      {user: eventable.name, facility_name: eventable.facility.try(:name)} 
    when eventable.is_a?(AttachedVehicle)
      field = eventable.vehicle_id.present? ? "number#" : "name"
      {field.to_sym => eventable.display_name, service_provider: eventable.service_provider.name, service_receiver: eventable.service_receiver.name}
    when eventable.is_a?(Vehicle)
      {"number#".to_sym => eventable.registration_number} 
    when eventable.is_a?(FileUpload)
      {file_name:  eventable.document_file_name}
    when eventable.is_a?(Pod)
      {"consignment#".to_sym => eventable&.lr&.number, status: eventable&.status.titleize, notes: eventable&.pod_notes&.titleize.presence || "", "clean".to_sym => eventable.clean_pod ? "Yes" : "No"}
    else
      eventable.respond_to?("number") ? {"number#".to_sym => eventable.try(:number)} : eventable.respond_to?("name") ? {name: eventable.try(:name)} : {}
    end
  end

  def primary_eventable_obj
    return @primary_eventable_obj if @primary_eventable_obj.present?
    @primary_eventable_obj = case
                             when eventable.is_a?(Manifest) then eventable
                             when eventable.is_a?(Lr)       then eventable
                             when eventable.is_a?(Challan)  then eventable.primary_requestable
                             end
  end

  def can_auto_recompute_eta?
    return false unless primary_eventable_obj.respond_to?(:can_eta_be_auto_recomputed?)
    primary_eventable_obj.can_eta_be_auto_recomputed? && primary_eventable_obj.automatic_eta_computation_required
  end

  def create_eta_computation_job
    return unless can_auto_recompute_eta?
    if pending_eta_job.present?
      return if occurred_at < pending_eta_job.event_time
      pending_eta_job.update_attributes(event_id: id, lat: lat, lng: lng, event_time: occurred_at)
    else
      self.create_eta_computation_job!(status:                  EtaComputationJob::STATUS_INITIAL,
                                       eta_computable_obj_id:   primary_eventable_obj.try(:id),
                                       eta_computable_obj_type: primary_eventable_obj.try(:class).try(:name),
                                       lat:                     lat,
                                       lng:                     lng,
                                       event_time:              occurred_at)
    end
  end

  def pending_eta_job
    EtaComputationJob.where(status:                  EtaComputationJob::STATUS_INITIAL,
                            eta_computable_obj_id:   primary_eventable_obj.try(:id),
                            eta_computable_obj_type: primary_eventable_obj.try(:class).try(:name)).last
  end

  def trigger_pickup_eta_at_first_intransit_event
    return unless event_type == IN_TRANSIT
    if eventable.is_a?(Manifest) && eventable.automatic_pickup_eta_computation_required && eventable.events.where(event_type: Event::IN_TRANSIT).count == 1 
      if SidekiqWorker.is_worker_active?(CalculateNextPickupDeliveryEtaBasedOnVehicleEventWorker)
        Rails.logger.info("Event---trigger_pickup_eta_at_first_intransit_event---CalculateNextPickupDeliveryEtaBasedOnVehicleEventWorker---")
        CalculateNextPickupDeliveryEtaBasedOnVehicleEventWorker.perform_async(self.id, true)
      else
        Rails.logger.info("Event---trigger_pickup_eta_at_first_intransit_event---DelayedJob---")
        send_later(:calculate_next_pickup_delivery_eta_based_on_vehicle_event, true)
      end
    end
  end

  def calculate_next_pickup_delivery_eta_based_on_vehicle_event(first_pickup=false)
    trip = eventable.is_a?(Lr) ? eventable.manifests.where(status: "active").last : eventable

    return unless trip.present? && trip.automatic_pickup_eta_computation_required
    trip.auto_generate_manifest_stops unless trip.manifest_stops.present?
    next_lrs = first_pickup ? trip.get_first_pickup_lrs : trip.get_next_lrs_based_on_vehicle_event(event_location_facility_id)
    if next_lrs.present?
      current_coordinate = Coordinate.new(lat: lat.to_f, lng: lng.to_f)
      next_lrs.each do |lr|
        if lr.dispatched?
          lr.recompute_eta_from_intransit(current_coordinate, occurred_at, trip.truck_category_id, [], true) #calculate delivery eta
        else
          lr.compute_pickup_eta(current_coordinate, occurred_at, trip.truck_category_id) #add this in delayed job
        end
      end
    end
  end

  def event_location_facility_for(company_ids)
    company_ids = [company_ids].flatten.compact
    return unless company_ids.present? && event_location_facility.present?
    event_location_facility if company_ids.include?(event_location_facility.company_id)
  end

  def latlng
    return nil if lat.nil? || lng.nil?
    [ShipX::round(lat, 7), ShipX::round(lng, 7)]
  end

  def is_gate_out_event?
    event_type == "GENERAL" && description == "Gate check-out Vehicle #{eventable&.vehicle_number}"
  end

  def extended_validation_after_create
    ExtensionManager.call_extension(:validate_event_after_create, participants, event: self, user: get_current_user)
  end

  private

  # def mark_eventable_as_returned
  #   Lr.transaction do
  #     [eventable, eventable.outsourced_from_lr, eventable.outsourced_lr].flatten.compact.each do |l|
  #       l.update_attributes(:state => Lr::REQUEST_RTO, :is_closed => true)
  #       l.save!
  #     end
  #   end
  # end

  # def create_child_lr_for_return_if_required
  #   if eventable.is_a?(Lr) && eventable.requires_child_for_return?
  #      Lr.transaction do
  #       eventable.create_child_return_lr
  #     end
  #   end
  # end

  def eventable_specific_validations
    return true unless eventable.present? && eventable.respond_to?(:event_validations)
    #event_validation should return an array of error messages (empty array if no errors)
    eventable.event_validations(self).map { |msg| errors.add(:base, msg) }.blank?
  end


  def template_priority_order(company_role_type)
    eventable.present? &&
      eventable.respond_to?(:event_template_priority_order) &&
      eventable.event_template_priority_order(company_role_type) ||
      []
  end

  def validate_reached_destination_time
    self.occurred_at = self.occurred_at.presence || Time.current
    if self.eventable.respond_to?(:dispatch_time) && self.occurred_at < self.eventable.dispatch_time
      errors.add(:base, 'Reached destination time cannot be earlier than dispatch time')
    end
  end

  def validate_pod_dispatched_date
    self.occurred_at = self.occurred_at.presence || Time.current
    if self.eventable.respond_to?(:pod) && self.eventable.pod.present? && self.eventable.pod.received_at_branch_date.present? && self.eventable.pod.received_at_branch_date > self.occurred_at
      errors.add(:base, 'POD Dispatched Date Cannot be eariler than the POD Received Date.')
    end
  end

  def set_occurred_at_if_nil
    self.occurred_at = Time.current if occurred_at.blank?
  end

  def occurred_at_should_be_valid
    return true if occurred_at.blank? || [Event::SCHEDULE_PICKUP].include?(event_type)
    if Event::VEHICLE_LEFT == self.event_type && self.eventable.is_a?(Manifest) && self.eventable.closed? &&
         (self.eventable.closed_event.occurred_at + 1.day) < self.occurred_at
      errors.add(:base, 'For closed trip events cannot be recorded after 24 hours from closure')
    elsif self.occurred_at > Time.current + 2.minutes
      errors.add(:base, 'Future Events cannot be recorded')
    elsif self.occurred_at < Time.now - 1.year
      errors.add(:base, 'Events older than a year not allowed')
    end
  end

  def set_location_appropriately
    self.event_location_facility_id = case
                                      when at_vendor_facility? then event_location_vendor_facility_id.presence
                                      when at_city? then nil
                                      else event_location_facility_id.presence
                                      end
  end

  def set_lat_lng
    return if lat.present? || event_location_facility_id.blank?
    self.lat, self.lng = event_location_facility&.latlng
  end

  def set_event_type_and_is_notifiable
    if event_master_record.present?
      self.event_type     = event_master_record.name
      self.is_notifiable  = event_master_record.notification_master_record.present?
      return true # previous line can return false, which makes validation fail
    end
  end

  def validate_temperature
    if event_type.present? && Event.temperature_required?(event_type) && 
        eventable.respond_to?(:temperature_controlled?) && eventable.temperature_controlled? &&
        temperature.blank?
      errors.add(:temperature, "Temperature can't be blank")
    end
  end

  def limit_description_size
    self.description = description[0..254]
  end

  def limit_event_location
    self.event_location = event_location[0..99]
  end

  def get_event_description_for_operational_reason
    self.operational_reason_code_description = CategoryCode.find_by_id(operational_reason_code_id).try(:name) if operational_reason_code_id.present?
    self.description = [operational_reason_code_description, description].reject(&:blank?).join(" - ") if operational_reason_code_description.present?
  end
end


class FakeEvent < OpenStruct

  EVENT_ATTRS = Event.column_names.map(&:to_sym)

  def location(current_company)
    event_location
  end

  def recorded_at
    created_at
  end

  def event_location_facility
    return nil if event_location_facility_id.blank?
    Facility.find_by_id(event_location_facility_id)
  end

  def event_location_display_name
    event_location_facility_id.present? ? "#{event_location_facility.try(:print_name)}" : "#{event_location}"
  end

  def to_xml(options)
    options[:indent] ||= 2
    xml = options[:builder] ||= Builder::XmlMarkup.new(:indent => options[:indent])
    xml.instruct! unless options[:skip_instruct]
    attrs = options[:methods].present? ? options[:methods] : EVENT_ATTRS
    xml.event do
      attrs.each do |attr|
        next unless respond_to?(attr)
        value = send(attr)
        value = value.send(:xmlschema) if value.respond_to?(:xmlschema)
        xml.tag!(attr.to_s.gsub("_", "-"), value) if respond_to?(attr)
      end
    end
  end

  # def to_xml(options = {})
  #   super(options)
  # end
 

  def as_json(options)
    attrs = options[:methods].present? ? options[:methods] : EVENT_ATTRS
    attr_hash = Hash.new.tap do |hash|
      attrs.each do |attr|
        hash[attr.to_sym] = send(attr)
      end
    end
    {event: attr_hash}
  end

  def display_description
    description.presence || event_type.try(:humanize)
  end
end

# == Schema Information
#
# Table name: events
#
#  id                         :integer          not null, primary key
#  eventable_type             :string(255)
#  eventable_id               :integer
#  description                :string(255)
#  event_severity             :string(255)
#  creator_id                 :integer
#  updater_id                 :integer
#  created_at                 :datetime
#  updated_at                 :datetime
#  event_type                 :string(50)
#  reported_by                :string(100)
#  event_location             :string(100)
#  occurred_at                :datetime
#  event_location_facility_id :integer
#  event_master_record_id     :integer
#  is_notifiable              :boolean          default(FALSE)
#  temperature                :float
#  lat                        :decimal(10, 7)
#  lng                        :decimal(10, 7)
#
# Indexes
#
#  index_events_on_eventable_id_and_eventable_type  (eventable_id,eventable_type)
#
