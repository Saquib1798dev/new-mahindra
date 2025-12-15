require 'zip'
require 'fcm'
require 'memoist'
class Manifest < ActiveRecord::Base
  # extend ActiveSupport::Memoizable
  extend Memoist
  include Notifiable
  include ExtendedProperties
  include Xmlable
  include WithScopeConcern
  # stampable
  # require_relative 'lr'

  ACTIVE                     = 'active'
  CLOSED                     = 'closed'
  COMPLETED                  = 'completed'
  ADHOC                      = 'adhoc'
  SCHEDULED                  = 'scheduled'
  ARRIVAL_DELAY              = 'arrival_delay'
  DEPARTURE_DELAY            = 'departure_delay'
  DOCK_DELAY                 = 'dock_delay'
  PROCUREMENT_TYPE_LIST      = [ADHOC,SCHEDULED,nil]
  INSPECTION_LOCATION_LIMIT  = 2
  NEGLIGABLE_TRANSPORT_DELAY = 0 #in minutes - for the time being initialized as o
  

  has_many   :manifest_lrs,               :dependent => :destroy
  has_many   :manifest_deps_packages,     :dependent => :destroy
  has_many   :manifest_lr_deps_images,    :dependent => :destroy
  has_many   :lrs,                        :through => :manifest_lrs
  has_many   :manifest_packages,          :through => :manifest_lrs
  # has_many   :manifest_stops,             :order => 'stop_sequence', :dependent => :destroy
  has_many :manifest_stops, -> { order(:stop_sequence) }, dependent: :destroy
  has_many   :events,                     :as => :eventable,   :dependent => :destroy
  has_many   :attachments,                :as => :attachable,  :dependent => :destroy, :class_name => '::Attachment'
  has_one    :procurement_request,        :as => :requestable, :dependent => :destroy, :class_name => 'Quote'
  has_many   :message_details,            :as => :messageable
  has_one    :booked_procurement_response, through: :procurement_request, source: :booked_responses, class_name: 'QuoteServiceProviderResponse'
  has_many   :secondary_transport_orders,  through: :procurement_request, source: :transport_orders, class_name: 'TransportOrder'
  has_many   :operational_reasons,        :as => :operationable,  :dependent => :destroy
  has_many   :consignment_scanning_audits, dependent: :destroy
  belongs_to :lane
  belongs_to :from_challan, class_name: 'Challan'
  belongs_to :service_provider
  belongs_to :truck_category
  belongs_to :service_option
  belongs_to :origin_facility,             :class_name => 'Facility'
  belongs_to :final_destination_facility,  :class_name => 'Facility'
  belongs_to :destination_vendor_facility, :class_name => 'Facility'
  belongs_to :destination_vendor,          :class_name => 'Company'
  has_many   :sub_manifests, dependent: :destroy
  has_many   :planned_stops, dependent: :destroy
  has_many   :dispatch_events, -> { where(event_type: Event::DISPATCHED)}, class_name: 'Event', as: :eventable
  has_many   :active_manifest_lrs, -> { where(status: ManifestLr::ACTIVE_STATUS_LIST)}, class_name: 'ManifestLr'
  has_many   :unloaded_manifest_lrs, -> { where(status: ManifestLr::UNLOADED_STATUS_LIST)}, class_name: 'ManifestLr'
  has_many   :added_lrs, class_name: 'Lr', through: :active_manifest_lrs, source: :lr
  has_many   :unloaded_lrs, class_name: 'Lr', through: :unloaded_manifest_lrs, source: :lr
  has_many   :visible_planned_stops, -> { where(visible: true)}, class_name: 'PlannedStop'
  belongs_to :delivery_user, class_name: 'User'
  belongs_to :trip_order, dependent: :destroy
  belongs_to :parent_trip, :class_name => "Manifest", :foreign_key => :parent_trip_id
  has_many   :child_trips, :class_name => "Manifest", :foreign_key => :parent_trip_id
  has_many   :deps_incidents, dependent: :destroy
  has_many   :eta_computation_jobs, as: :eta_computable_obj, dependent: :destroy
  has_many   :dock_records,  foreign_key: :trip_id, dependent: :destroy
  has_many   :supplementary_service_orders,   :as => :provided_for, :dependent => :destroy
  has_many   :ct_tasks, class_name: "Ct::Task", :as => :trackable,  :dependent => :destroy
  has_many   :holds, as: :entityable, dependent: :destroy

  #=============================================#

  accepts_nested_attributes_for :manifest_stops, :allow_destroy => true

  attr_accessor               :attr_destination_facility_id, :unloaded_at_facility_id, :provided_service_option_id, :unload_delay_reason_id, :force, :new_stop_facility_id, :subseqeuent_to_stop_id,
                              :country_code, :consignee_location_desc, :consignor_location_desc, :transloading_location, :event_notes, :unload_facility, :can_change_service
  before_create               :set_status_as_active
  before_validation           :set_origin_and_destination_facilities, :on => :create
  after_create                :set_number_if_empty
  after_create                :manifest_create_event
  before_validation           :set_service_option_if_empty, :on => :create
  after_update                :set_service_option, if: Proc.new{|m| m.provided_service_option_id.present? && m.can_change_service}
  after_validation            :set_estimated_and_current_time_from_manifest_date , :on => :update, :if => Proc.new{|m| !m.new_record? && m.manifest_date_changed?}
  #before_validation_on_create :set_final_destination_facility_if_empty
  validates_inclusion_of      :procurement_type, :in => Proc.new{|m| m.service_provider.get_trip_types}, :if => Proc.new{|m| m.procurement_type.present?}
  validates_presence_of       :origin_facility_id, :final_destination_facility_id, :manifest_date
  validate                    :reference_number_uniqueness
  validate                    :validate_for_generic_data
  validate                    :validate_lane_vehicle_request_enabled_and_lane_services_present, if: Proc.new { |l| l.new_record? }
  validate                    :extended_validation_on_create, on: :create
  validate                    :extended_validation_on_update, on: :update
  validates_presence_of       :number, unless: Proc.new { |l| l.new_record? }
  validates_uniqueness_of     :number, scope: [:service_provider_id], allow_blank: true, message: '^Manifest number must be unique'
  before_update               :create_changed_event, :if => Proc.new {|m| !m.id_changed? && (m.procurement_type_changed? || m.truck_category_id_changed? || m.manifest_date_changed? || m.direct_pickup_from_customer_changed?)}
  # validates_presence_of     :truck_category, :if => Proc.new { |m| m.procurement_request.present? }
  
  # after_validation          :update_procurement_type  #Commenting out - Seems like doesn't go with any scenario - Subash R

  acts_as_xapian :texts =>  [:number, :lane_name, :status, :pickup_vehicle_number, :lane_type, :stop_codes, :reference_number, :shipper_name,
                             :gps_identifier, :gps_enabled, :gps_service_provider_name, :gps_service_provider_code],
                 :terms =>  [[:shipper_id_to_s, "C", "customer"],
                             [:service_provider_id_to_s, "T", "service_provider"],
                             [:origin_facility_id_to_s, "E", "pickup_branch"],
                             [:final_destination_facility_id_to_s, "D", "delivery_branch"],
                            ]

  after_create               :create_planned_stops, :if => Proc.new{|m| !m.parent_trip_id.present? }
  after_save                 :send_later_analytics_jobs_for_related_models,  if: Proc.new { |m| m.number_changed? || m.status_changed? }

  extend_properties_with     :manifest_extended_properties, default: { package_scan_mandatory: false, can_add_new_pickup_consignments: true, 
                                                                      can_add_new_pickup_consignments_from_draft: true, product_dimension_mandatory: false, 
                                                                      product_dimension_unit: "cms", trip_mandatory_documents:[], trip_optional_documents:[], 
                                                                      lr_number_generation_type: Lr::LR_NUMBER_GENERATION_TYPE_MANUAL, 
                                                                      can_enter_payment_mode_for_new_consignments: true, can_change_payment_mode_for_draft_and_copied_consignments: true,
                                                                      pod_verification_tries: 0}, participants: :participants

  extend_properties_with     :eta_recomputation, default: { automatic_eta_computation_required: false, automatic_pickup_eta_computation_required: false, can_generate_pdf_for_whatsapp: false}, participants: :participants
  serialize              :device_tokens, Array

  # Deprecated method.
  def self.all_active(transporter_id)
    where(:service_provider_id => transporter_id, :status => ACTIVE).all
  end

  def self.tracking_events_for(lr_ids, external_tracking=false)
    return [] if lr_ids.blank?
    query = Event.joins("INNER JOIN manifest_lrs as mlr on events.eventable_type = 'Manifest' and events.eventable_id = mlr.manifest_id")
    query = query.joins("INNER JOIN transport_orders as lr on mlr.lr_id = lr.id")
    query = query.where('lr.id in (?)', lr_ids)
    # query = query.where('events.occurred_at > DATE_SUB(IFNULL(mlr.dispatched_at, mlr.created_at), interval 2 minute)')
    query = query.where('events.occurred_at > DATE_SUB(mlr.created_at, interval 2 minute)')
    query = query.where('(mlr.unloaded_at is null or events.occurred_at < DATE_SUB(mlr.unloaded_at, interval 1 minute))')
    event_types = [Event::DISPATCHED] #here need to add condition that trip dispatch event should not come on Lr level for kuber trip type
    event_types += external_tracking ? Lr::EXTERNAL_TRACKING_EVENT_TYPES : Lr::INTERNAL_TRACKING_EVENT_TYPES
    query = query.where(event_type: event_types)
  end

  def lane_name
    lane.try(:name)
  end

  def gps_enabled
    challan.try(:gps_enabled) if challan.is_a?(Challan)
  end

  def gps_identifier
    challan.try(:gps_identifier) if challan.is_a?(Challan)
  end

  def gps_service_provider_name
    challan.try(:gps_service_provider_name) if challan.is_a?(Challan)
  end

  def gps_service_provider_code
    challan.try(:gps_service_provider_code) if challan.is_a?(Challan)
  end

  def task_location
    _id, _desc = nil, nil
    if lane.try(:origin_facility_id).present? && (lane.single_pick? || lane.circular_route?)
      _id, _desc = lane.origin_facility_id, lane.origin_facility.try(:full_name)
    elsif lane.try(:destination_facility_id).present?
      _id, _desc = lane.destination_facility_id, lane.destination_facility.try(:full_name)
    elsif origin_facility.present?
      _id, _desc = origin_facility_id, origin_facility.try(:full_name)
    elsif final_destination_facility.present?
      _id, _desc = destination_facility_id, destination_facility.try(:full_name)
    end
    [_id, _desc]
  end

  def leading_zeros_for_lr_package_labels
    leading_zeros = "%s%0#{TranstechHelper.operational_parameter_for(self.service_provider_id, :package_label_length)}d"
    leading_zeros
  end

  def lane_type
    Array.new.tap do |_lane_type|
      _lane_type << "feeder" if feeder?
      _lane_type << "line_haul" if non_feeder_line_haul?
      _lane_type << "pickup" if pickup?
      _lane_type << "delivery" if delivery?
    end.join(", ")
  end

  def stop_codes
    planned_stops.map(&:facility).compact.map(&:code).compact.uniq.join(", ")
  end

  [:service_provider_id, :origin_facility_id, :final_destination_facility_id, :shipper_id].each do |s|
    define_method("#{s}_to_s") { send(s).to_s }
  end

  def provided_service_option
    self.service_provider.provided_service_options.where(service_option_id: self.service_option_id).first
  end

  def credit_or_debit_notes
    ssos = supplementary_service_orders.select{|sso| sso.is_credit_debit_service?}
    notes = ssos.map{|sso| sso.customer_supplementary_service_order_bill.present? ? sso.customer_supplementary_service_order_bill : sso.vendor_supplementary_service_order_bill}.map{|sobill| sobill.invoice}.sort_by(&:created_at)
  end 

  def all_eligible_lrs(include_arr=[], user=nil, add_after_dispatch = false)
    _drop_facilities = line_haul? ? remaining_drop_facilities : []
    _skipped_stop_facilities = planned_stops.select(&:is_skipped?).map(&:facility_id)
    _remaining_pickup_facilities = add_after_dispatch ? nil : remaining_pickup_facilities
    eligible_lrs = lane && lane.all_eligible_lrs(user, manifest_date, _remaining_pickup_facilities, _drop_facilities, _skipped_stop_facilities)
    eligible_lrs = Lr.where(id: eligible_lrs.map(&:id)).includes(include_arr) if eligible_lrs.present? && include_arr.present?
    cluster(eligible_lrs.presence || [])
  end

  def check_lane_config_and_update_lat_lng(lr_ids)
    return unless lane.destination_region?

      Manifest.transaction do
        lr_ids.compact.map do |lr_id|
          lr = Lr.find_by_id(lr_id)
          next if lr.consignee_address_id.present?
          next if lr.transport_order_extension.consignee_lat_lng.present?
          if SidekiqWorker.is_worker_active?(UpdateLatLngConsumerAddressWorker)
            Rails.logger.info("Manifest---check_lane_config_and_update_lat_lng---UpdateLatLngConsumerAddressWorker---")
            UpdateLatLngConsumerAddressWorker.perform_async(lr.id, true)
          else
            Rails.logger.info("Manifest---check_lane_config_and_update_lat_lng---DelayedJob---")
            lr.send_later(:update_lat_lng_consumer_address, true)
          end          
        end
      end
  end

  def add_lrs_with_exception(lr_ids, facility_id, exit_facility_id=nil, attrs=nil, is_direct_pickup_lr = false)
    return true if lr_ids.empty? && dispatched_from?(facility_id)
    check_lane_config_and_update_lat_lng(lr_ids)

    Manifest.transaction do
      lr_ids.compact.map do |lr_id|
        in_another_manifest = ManifestLr.in_another_manifest?(lr_id, self.id)
        if in_another_manifest
          raise ShipxException.new("Adding LR(s) to the Trip failed as the LR(s) might have already been added to some other Manifest.", self)
        elsif !ManifestLr.already_added?(self.id, lr_id)
          lr = Lr.find_by_id(lr_id)
          ExtensionManager.call_extension(:validate_addition_of_lr_to_trip, participants, manifest: self, user: get_current_user, lr: lr)
          raise ShipxException.new("Adding LR(s) to the Trip failed as the LR(s) might have already been procured", self) unless lr.blank? || lane.try(:can_lr_be_selected?, lr)
          raise ShipxException.new("Adding Lr(s) to the Trip failed as the LR(s) Consignor/Consignee Excluded on the Lane", self) unless lane.try(:can_lr_consignor_and_consignee_be_selected?, lr)
          sub_manifest = get_sub_manifest(lr, exit_facility_id, false, is_direct_pickup_lr) unless lr.blank?
          lr.blank? || manifest_lrs.create!(:lr_id                => lr.id,
                              :status                => ManifestLr::STATUS_ADDED,
                              :loaded_at_facility_id => sub_manifest.try(:entry_facility_id),
                              :loaded_at_location    => Facility.find_by_id(facility_id).try(:city_name),
                              :sub_manifest_id   => sub_manifest.try(:id)
                             )
          lr.create_general_event(attrs) if attrs.present? && attrs.is_a?(Hash)
        else
          true
        end
      end.all? { |mlr| mlr.present? }
    end
  end

  def find_eligible_lrs_and_add_to_manifest(lr_numbers, facility_id, user )
    _lrs_ids = all_eligible_lrs([], user).select{|lr| lr_numbers.include? lr.number}.map(&:id)
    _valid_lrs_ids = TransportOrder.where(id: _lrs_ids).select{|lr| user.can_add_lr_to_manifest?(self, lr) && !ManifestLr.in_another_manifest?(lr, self.id) && !ManifestLr.already_added?(self.id, lr)}

    add_lrs(_valid_lrs_ids, facility_id)
    return _valid_lrs_ids.count
  end

  def find_eligible_lrs_and_add_to_manifest_invoice_number_wise(lr_invoice_numbers, facility_id, user )
    _lrs_ids = all_eligible_lrs([], user).select{|lr| lr_invoice_numbers.include? lr.invoice_number}.map(&:id)
    _valid_lrs_ids = TransportOrder.where(id: _lrs_ids).select{|lr| user.can_add_lr_to_manifest?(self, lr) && !ManifestLr.in_another_manifest?(lr, self.id) && !ManifestLr.already_added?(self.id, lr)}
    add_lrs(_valid_lrs_ids, facility_id)
    return _valid_lrs_ids.count
  end

  def find_eligible_lrs_and_add_to_manifest_inventory_ref_wise(lr_inventory_ref, facility_id, user )
    _lrs_ids = all_eligible_lrs([], user).select{|lr| lr_inventory_ref.include? lr.contents.first.inventory_reference}.map(&:id)
    _valid_lrs_ids = TransportOrder.where(id: _lrs_ids).select{|lr| user.can_add_lr_to_manifest?(self, lr) && !ManifestLr.in_another_manifest?(lr, self.id) && !ManifestLr.already_added?(self.id, lr)}
    add_lrs(_valid_lrs_ids, facility_id)
    return _valid_lrs_ids.count
  end

  def find_eligible_lrs_and_add_to_manifest_do_number_wise(lr_do_number, facility_id, user )
    _lrs_ids = all_eligible_lrs([], user).select{|lr| lr_do_number.include? lr.consignment_invoice.first.delivery_order_number}.map(&:id)
    _valid_lrs_ids = TransportOrder.where(id: _lrs_ids).select{|lr| user.can_add_lr_to_manifest?(self, lr) && !ManifestLr.in_another_manifest?(lr, self.id) && !ManifestLr.already_added?(self.id, lr)}
    add_lrs(_valid_lrs_ids, facility_id)
    return _valid_lrs_ids.count
  end

  def add_lrs!(lr_ids, facility_id, exit_facility_id=nil)
    return true if lr_ids.empty? && dispatched_from?(facility_id)
    Manifest.transaction do
      add_lrs_with_exception(lr_ids, facility_id, exit_facility_id)
    end
  end

  def add_lrs(lr_ids, facility_id, exit_facility_id=nil)
    return true if lr_ids.empty? && dispatched_from?(facility_id)
    Manifest.shipx_transaction do
      add_lrs!(lr_ids, facility_id, exit_facility_id)
    end
  end

  def add_and_load_trailer_by_scan(lr, label, current_user, lat=nil, lng=nil, all=nil, pickedup_thru=nil )
    if all == "all"
      lr.generate_package_items if lr.package_items.count == 0
      load_all_packages(lr, current_user, loaded_by_mobile=true, create_event=false)
      if pickup?
        attrs = {lat: lat, lng: lng, description: "Mobile Scan Picked", pickedup_through: pickedup_thru.presence || 'Mobile2App'}
        lr.record_pickup_and_save(current_user, attrs)
      end
    else
      mlr = manifest_lrs.find_by_lr_id(lr.id)
      return if mlr.blank?
      loading_facility = mlr.sub_manifest.entry_facility.presence || origin_facility
      mp = load_package(label, loading_facility, current_user, loaded_by_mobile=true, create_event=false, mlr)
      if pickup? && mp.manifest_lr.reload.loaded?
        attrs = {lat: lat, lng: lng, description: "Mobile Scan Picked", pickedup_through: pickedup_thru.presence || 'Mobile2App'}
        lr.record_pickup_and_save(current_user, attrs)
      end
    end
  end

  def add_and_unload_trailer_by_scan(lr, current_user, label=nil, all=nil)
    if all == "all"
      lr.generate_package_items if lr.package_items.count == 0
      unload_all_packages(lr, current_user, true)
    else
      mlr = manifest_lrs.find_by_lr_id(lr.id)
      return if mlr.blank?
      unloading_facility = mlr.sub_manifest.exit_facility
      unload_package(label, unloading_facility, current_user, true, false, mlr)
    end
  end
  
  def record_pickup_attempt(lr_list, unloaded_at_facility, user=nil, force=false, lrs_with_discrepancy={}, unload_time=nil, can_remove_lr=true)
    Manifest.transaction do
      lr_list.each do |lr|
        flag = lr.record_pickup_attempt(user, get_unload_discrepancy(lr, lrs_with_discrepancy))
        can_remove_lr ? remove_lr(lr.id) : active_manifest_lrs.where(lr_id: lr.id).update_all(status: ManifestLr::STATUS_ATTEMPTED) if flag
      end
      close!(unload_time,nil,unloaded_at_facility.try(:id)) if manifest_lrs.all?(&:unloaded?) && auto_close_on_unload?(unloaded_at_facility.try(:id), force)
      true
    end
  end

  def action_based_unload_lrs(lr_list, unloaded_at_facility, user=nil, force=false, lrs_with_discrepancy={}, unload_time=nil, lrs_delivery_with_exception={}, _action='Unload', unload_delay_reason_id=nil, pickup_dates={}, unload_notes=nil, close_notes=nil,bulk_unload=nil)
    if ["Unload", "Pickup & Unload"].include?(_action)
      if _action == "Pickup & Unload"
        lr_list.map do |lr|
          pickup_time = pickup_dates[lr.id.to_s] if pickup_dates.present?
          pickup_time = pickup_time.presence && Time.zone.parse(pickup_time) || (Time.current - 1.minute)
          lr.record_pickup_and_save(user, {loading_finished_at: pickup_time, pickedup_through: 'Browser'})
        end
      end
      unload_lrs(lr_list, unloaded_at_facility, user, force, lrs_with_discrepancy, unload_time, lrs_delivery_with_exception, is_record_location=false,unloaded_by_mobile=false, unload_delay_reason_id, false, true, unload_notes, close_notes,bulk_unload)
    elsif _action == "Pickup Attempt"
      record_pickup_attempt(lr_list, unloaded_at_facility, user, force, lrs_with_discrepancy, unload_time)
    end        
  end

  def unload_lrs(lr_list, unloaded_at_facility, user=nil, force=false, lrs_with_discrepancy={}, unload_time=nil, lrs_delivery_with_exception={}, is_record_location=false,unloaded_by_mobile=false, unload_delay_reason_id=nil, complete=false, unload_reason_required=true, unload_notes=nil, close_notes=nil,bulk_unload=nil)
    return nil unless unloaded_at_facility.present?
    return nil if unload_reason_required && !force && is_unload_delay_reason_required?(unloaded_at_facility, unload_time, unload_delay_reason_id)
    Manifest.transaction do
      rto_exist = false
      time_now = unload_time.present? ? unload_time : Time.current
      time_now += 30.seconds if time_now < 30.seconds.since && self.pickup?
      lr_list = lr_list.presence || []
      lrs_with_discrepancy        = lrs_with_discrepancy.presence || {}
      lrs_delivery_with_exception = lrs_delivery_with_exception.presence || {}
      lr_list.each do |lr|
        discrepancy               = get_unload_discrepancy(lr, lrs_with_discrepancy)
        delivery_with_exception   = get_unload_delivery_with_exception(lr, lrs_delivery_with_exception)
        rto_exist                ||= lr.parent_lr.present? && (lr.parent_lr.request_rto? || lr.parent_lr.rto?)
        unload_lr(lr, discrepancy, unloaded_at_facility, time_now, user, delivery_with_exception,unloaded_by_mobile,unload_delay_reason_id,bulk_unload)
      end
      remove_attempted_lrs if is_out_for_pickup?
      planned_stop = visible_planned_stops.detect{|ps| ps.unload_pending == true && ps.facility_id == unloaded_at_facility.try(:id)}
      self.reload #If we don't do this deleted manifest_lrs might be still be available. :|
      unloaded_at_facility = lane.try(:destination_facility).presence || final_destination_facility.presence || unloaded_at_facility if rto_exist
      close!(unload_time, false, unloaded_at_facility.try(:id), complete,false,force, close_notes) if manifest_lrs.map(&:reload).all?(&:unloaded?) && auto_close_on_unload?(unloaded_at_facility.try(:id),force, complete)
      update_attributes!(is_scan_complete: true) if self&.deps_incidents.present? && manifest_lrs.map(&:reload).select{|mlr| mlr.unloaded_at_facility == unloaded_at_facility}.all?(&:unloaded?)
      unless is_record_location
        if SidekiqWorker.is_worker_active?(RecordPlannedStopArrivalAttributesWorker)
          Rails.logger.info("Manifest---unload_lrs---RecordPlannedStopArrivalAttributesWorker---")
          RecordPlannedStopArrivalAttributesWorker.perform_async(self.id, unloaded_at_facility&.id, unloaded_at_facility&.class&.name, unload_time, unload_delay_reason_id, unload_notes)
        else
          Rails.logger.info("Manifest---unload_lrs---DelayedJob---")
          self.send_later(:record_planned_stop_arrival_attributes, unloaded_at_facility, unload_time, unload_delay_reason_id, unload_notes)
        end      
      end
      if SidekiqWorker.is_worker_active?(UpdateSubManifestWeightAndVolumeWorker)
        Rails.logger.info("Manifest---unload_lrs---UpdateSubManifestWeightAndVolumeWorker---")
        UpdateSubManifestWeightAndVolumeWorker.perform_in(25.seconds, self&.id, planned_stop&.id)
      else
        Rails.logger.info("Manifest---unload_lrs---DelayedJob---")
        self.send_later(:update_sub_manifest_weight_and_volume, planned_stop)
      end
      true
    end
  end

   def unload_lrs_for_transloading(lr_list,  user=nil, attr_transloading_location)
    Manifest.transaction do
      time_now = Time.current
      lr_list = lr_list.presence || []
      lr_list.each do |lr|
         mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == lr.id }
         return unless mlr.present?

         status = ManifestLr::STATUS_UNLOADED

         mlr.update_attributes!({:unloaded_at_facility_id => nil,
                            :unloaded_at_location    => attr_transloading_location,
                            :status                  => status,
                            :unloaded_at             => time_now,
                            :updater_id              => user.try(:id) || self.class.try(:stamper_class).try(:stamper) || updater_id})
      end
      self.reload
      close!(time_now, false)
    end
  end

  def child_trip
     child_trips.first
  end

  def record_planned_stop_arrival_attributes(unload_fac, unload_time, unload_delay_reason_id, unload_notes=nil)
    stop = fetch_valid_planned_stop(unload_fac)
    if stop.present?
      vehicle_reached_event  = fetch_valid_vehicle_reached_event(stop, Event::VEHICLE_REACHED, unload_fac.try(&:id))
      vehicle_docked_event   = fetch_valid_vehicle_docked_event(stop, Event::DOCKED, unload_fac.try(&:id)) if vehicle_reached_event.blank?
      unload_time = vehicle_reached_event.try(&:created_at).presence || vehicle_docked_event&.created_at.presence || unload_time
      old_act_arrival_time = stop&.act_arrival_time
      stop.record_act_arrival_time(unload_time) if stop.act_arrival_time.blank?
      update_arrival_attributes_and_vehicle_availability(stop, challan.try(:vehicle), unload_fac) if stop.act_arrival_time.blank?
      stop.update_attributes(arrival_delay_reason_id: unload_delay_reason_id.to_i,
                             arrival_delay_reason_text: CategoryCode.find_by_id(unload_delay_reason_id.to_i).try(:name),
                             unload_notes: unload_notes)
      recompute_current_time(stop, ARRIVAL_DELAY) unless old_act_arrival_time == stop&.act_arrival_time
    end
  end

  def requires_eta_computation_for_unscheduled_trip?
    line_haul? && !is_trip_scheduled? && planned_stops.present? && planned_stops.first.try(:exp_arrival_time).blank? && auto_recompute_eta?
  end

  def recompute_current_time(stop, delay_type, last_recorded_time=nil)
    return unless stop.present?
    _tol = stop.tolerance_time(schedule_code)

    if last_recorded_time.present?
      delay_in_minutes = fetch_total_delay(stop.act_arrival_time, stop.curr_arrival_time, _tol, last_recorded_time)
    else
      delay_in_minutes = delay_type == ARRIVAL_DELAY ? fetch_total_delay(stop.curr_arrival_time, stop.act_arrival_time, _tol)
                                                     : fetch_total_delay(stop.curr_departure_time, stop.act_departure_time, _tol)
    end

    if delay_in_minutes != 0 && stop.can_update_curr_time_attrs?(delay_type) 
      stop.update_curr_time_attr(delay_type, delay_in_minutes, is_future_stop=false)
      stop.upcoming_stops.each do |_stop|
        _stop.update_curr_time_attr(delay_type, delay_in_minutes, is_future_stop=true)
      end
    end
  end

  def compute_eta_for_unscheduled_trip(current_coordinate, current_time)
    return unless requires_eta_computation_for_unscheduled_trip?
    return unless visible_planned_stops.present?

    avg_speed = service_provider.try(:average_kms_per_day, truck_category_id)
    return unless avg_speed.to_f > 0 && current_coordinate.present?

    compute_google_based_eta = service_provider.compute_google_based_eta?
    _current_time = current_time
    eta = nil

    if compute_google_based_eta
      _destination = challan&.destination_geo_vector
      destination = [_destination.try(:lat), _destination.try(:lng)]
      stop_points = visible_planned_stops.map(&:facility).map(&:coordinate).map(&:latlng) - [destination]
      _distance, trip_details = service_provider.google_api_distance(current_coordinate.try(:latlng), destination, stop_points)
      curvature = 1
    else
      curvature = service_provider.try(:curvature).try(:to_f)
      return unless curvature.to_f > 0
    end
   Manifest.transaction do
    visible_planned_stops.each_with_index do |s, index|
      _unloading_hours = s.try(:facility).try(:unloading_hours).presence || (shipper.present? && shipper.unloading_hours).presence ||
                        shipx_customer.unloading_hours.presence || 0
      if compute_google_based_eta
        distance = trip_details.try(:[], :trip_details).try(:[], index).try(:[], :distance).present? ? trip_details[:trip_details][index][:distance] / 1000 : 0
      else
        destination = s.try(:facility).try(:coordinate)
        distance = current_coordinate.p2p_distance_to(destination)
        current_coordinate = destination
      end

      delta = distance.to_f * curvature / avg_speed
      eta   = current_time + delta.to_f.days if delta.to_f > 0
      s.update_stop_exp_and_curr_arrival_depart_time(eta, _unloading_hours) if eta.present?
      current_time = eta + _unloading_hours.hours if eta.present?
    end
    challan.update_eta_from_intransit(eta, _current_time) if eta.present? && challan.present?
   end
 end

  def fetch_total_delay(time1, time2, tolerance, last_recorded_time=nil)
    accepted_delay = tolerance.to_i + NEGLIGABLE_TRANSPORT_DELAY
    delay_minutes = 0
    if last_recorded_time.present? && time1.present? && time2.present? 
      _curr_time     = (time2 + accepted_delay.minutes)
      if time1 <= _curr_time && last_recorded_time <= _curr_time
        delay_minutes = 0
      elsif time1 <= _curr_time && last_recorded_time > _curr_time
        delay_minutes = ((time1 - last_recorded_time)/60.0).to_i
      else
        last_recorded_time = (time1 > _curr_time && last_recorded_time <= _curr_time) ? _curr_time : last_recorded_time
        delay_minutes = ((time1 - last_recorded_time)/60.0).to_i
      end
    elsif last_recorded_time.blank?
      return 0 if time1.blank? || time2.blank? || time2 < (time1 + accepted_delay.minutes)
      delay_minutes = ((time2 - time1)/60.0).to_i - accepted_delay.to_i
    end
    delay_minutes
  end

  def fetch_valid_vehicle_reached_event(stop, e_type, f_id)
    prev_stop_dept_time = stop.previous_stop(self.id).try(&:act_departure_time)
    _events = events.where(event_type: e_type, event_location_facility_id: f_id)
    _events = _events.where('occurred_at > ?', prev_stop_dept_time) if stop.previous_stop(self.id).present? && prev_stop_dept_time.present?
    _events.last
  end

  def fetch_valid_vehicle_docked_event(stop, e_type, f_id)
    _events = events.where(event_type: e_type, event_location_facility_id: f_id)
    _events.last
  end

  def raise_seal_number_unload_events(is_seal_intact, is_seal_mismatch, actual_seal_number, unloaded_at_location, unload_time=Time.now,desc=nil,force=false, unload_notes=nil)
    Manifest.transaction do
      if !seal_number_required? || (is_seal_intact && !is_seal_mismatch)
        unload_notes_description = unload_notes.present? ? "(#{unload_notes})" : ""
          if desc == true
            description = "Unloaded at #{unloaded_at_location}#{unload_notes_description}"
          elsif force == true
            description = "Force unloaded at #{unloaded_at_location}#{unload_notes_description}"
          else
            description = "Closed at #{unloaded_at_location}"
          end
        description += ", #{event_seal_num}" if seal_number_required?
        #raise an event GENERAL for recording seal#
        self.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::GENERAL).try(:id),
                           :occurred_at => unload_time.presence || Time.current,
                           :event_location => unloaded_at_location,
                           #:reported_by => stamper?,
                           :description => description
                          )
      else
        if !is_seal_intact
          # raise an event
          self.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::SEAL_BROKEN).try(:id),
                             :occurred_at => unload_time.presence || Time.current,
                             :event_location => unloaded_at_location,
                             #:reported_by => stamper?,
                             :description => "Unloaded at #{unloaded_at_location}. #{event_seal_num} is broken"
                            )
        end
        if is_seal_mismatch
          # raise and event and also note the actual seal#
          self.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::SEAL_MISMATCH).try(:id),
                             :occurred_at => unload_time.presence || Time.current,
                             :event_location => unloaded_at_location,
                             #:reported_by => stamper?,
                             :description => "Unloaded at #{unloaded_at_location}. Seal# mismatch. Actual Seal# #{actual_seal_number}. Expected #{event_seal_num}"
                            )
        end
      end
    end
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :shipper, :company_id => shipper_id} if shipper_id.present?
      array << {:role => :service_provider, :company_id => service_provider_id}
    end
  end

  def remove_lr(lr_id)
    _mlrs = manifest_lrs.added_or_loaded.where(lr_id: lr_id)
    _mlrs.each(&:destroy)
    _mlrs.map(&:manifest_stop).compact.each(&:destroy)
  end

  def remove_active_lr(lr_id)
    _mlrs = manifest_lrs.where(lr_id: lr_id)
    _mlrs.each(&:destroy)
    _mlrs.map(&:manifest_stop).compact.each(&:destroy)
  end

  def remove_lrs(lr_ids)
    return if lr_ids.blank?
    lr_ids.each do |lr_id|
      remove_lr(lr_id)
    end
  end

  def lr_ids_grouped_by_destination_facility
    lrs.group_by { |lr| lr.serving_facility_at_destination_id }
  end

  def lr_ids_by_destination_facilities(facility_ids)
    lrs.where(:serving_facility_at_destination_id => facility_ids).all
  end

  def lr_ids_by_destination_facility(facility_id)
    lrs.where(:serving_facility_at_destination_id => facility_id).all
  end

  def not_attempted_active_manifest_lrs
    active_manifest_lrs.where("status not in (?)", [ManifestLr::STATUS_ATTEMPTED])
  end

  def unloadable_manifest_lrs_at(sp_facility_ids=[])
    unload_facility_ids = unload_pending_facilities(sp_facility_ids)
    return [] if unload_facility_ids.blank?

    _mlrs = not_attempted_active_manifest_lrs.eager_load([:sub_manifest, :lr])
    _mlrs = _mlrs.where(sub_manifests: { marked_as_direct_delvery: [nil, false] })

    unless unload_facility_ids.detect { |id| Facility.find_by_id(id).try(:is_trans_shipment_facility?) }.present?
      _mlrs = _mlrs.where(sub_manifests: { exit_facility_id: unload_facility_ids })
    end

    _mlrs
  end

  def has_partially_loaded_lrs(mlrs)
    has_partially_loaded_lrs = mlrs.select{ |mlr| mlr.status == ManifestLr::STATUS_BEING_LOADED}.present?
  end

  def unloadable_manifest_lrs_count_at(unload_facility_ids=[])
    _mlrs = not_attempted_active_manifest_lrs.eager_load(:sub_manifest)
    _mlrs = _mlrs.where(sub_manifests: { exit_facility_id: unload_facility_ids, marked_as_direct_delvery: [nil, false] }) if unload_facility_ids.present?
    _mlrs.count
  end

  def unloadable_action_based_manifest_lrs_at(sp_facility_ids=[], _action="Unload")
    _mlrs = unloadable_manifest_lrs_at(sp_facility_ids)
    return _mlrs unless is_out_for_pickup? || _action.blank?
    return _mlrs if _mlrs.blank?
    case _action
    when "Unload" then _mlrs.where("transport_orders.state = ?", Lr::PICKUP_RECORDED)
    else _mlrs.where("transport_orders.state in (?)", [Lr::CREATED, Lr::DISPATCHED])
    end
  end

  def overridable_manifest_lrs_for_facility(facility_id = nil)
    _mlrs = not_attempted_active_manifest_lrs.eager_load([:sub_manifest, :lr])
    _mlrs = _mlrs.where(sub_manifests: { exit_facility_id:  overridable_manifest_lrs_facilities.map(&:id)})
    return _mlrs if facility_id.blank?
    _mlrs = _mlrs.where(sub_manifests: { exit_facility_id: facility_id.to_i })
  end
    
  def overridable_manifest_lrs_facilities
    stops =  visible_planned_stops.where(" id != ?", next_planned_stop.id)
    facilities = stops.map(&:facility).uniq
  end

  def overridable_facilities(current_user =nil)
    stops = visible_planned_stops - [destination_stop]
    return [] if stops.blank?
    if current_user.has_privilege?(:search_consignment_across_facilities)
       stops.map(&:facility).uniq
    else
       subscribed_unload_facilities = current_user.facilities & stops.map(&:facility)
       subscribed_unload_facilities.uniq
    end
  end

  def closed?
    status == CLOSED
  end

  def completed?
    status == COMPLETED
  end

  def active?
    status == ACTIVE
  end

  def adhoc?
    procurement_type == ADHOC
  end
  def scheduled?
    procurement_type == SCHEDULED
  end

  def can_procure?
    show_procure = line_haul? && !ptl?
    actionable? && (show_procure || pickup? || can_procure_for_empty_trip? || manifest_lrs.present? || lane&.vehicle_request_only?)
  end

  def can_procure_for_empty_trip?
    lane.present? && (lane.circular_route? || (lane.single_pick? && lane.single_drop?))
  end

  def spot_authorization_required?
    return unless procurement_type.present?

    cc = CategoryCode.where(category: CategoryCode::TRIP_TYPE, name: procurement_type).where(company_id: CategoryCode.category_code_companies(self.shipx_customer)).last 
    cc.present? && cc.require_spot? && cc.require_spot_auth?
  end

  def only_spot_required?
    return unless procurement_type.present?

    cc = CategoryCode.where(category: CategoryCode::TRIP_TYPE, name: procurement_type).where(company_id: CategoryCode.category_code_companies(self.shipx_customer)).last 
    cc.present? && cc.require_spot?   
  end

  def is_spot_and_approved?
    spot_authorization_required?
  end

  def added_lrs_total_weight_in_tonnes
    total_weight_in_tonnes(added_lrs)
  end

  def added_lrs_total_chargable_weight_in_tonnes
    total_chargable_weight_in_tonnes(added_lrs)
  end

  def added_lrs_total_chargable_weight_in_Kgs
    total_chargable_weight_in_kgs(added_lrs)
  end

  def added_lrs_total_weight_in_kgs
    total_weight_in_kgs(added_lrs)
  end

  def added_lrs_total_volume_in_cft
    total_volume_in_cft(added_lrs)
  end

  def total_weight_in_tonnes(given_lrs=nil)
    given_lrs = given_lrs.nil? ? lrs : given_lrs
    given_lrs.inject(0.0) { |total_weight, lr| total_weight = total_weight + lr.weight_in_tonnes if lr && lr.weight; total_weight }
  end

  def actual_chargeable_weight_in_tonnes
    total_chargable_weight_in_tonnes
  end

  def actual_chargeable_weight_in_kgs
    total_chargable_weight_in_kgs
  end

  def actual_chargeable_weight_in_lbs
    total_chargable_weight_in_lbs
  end

  def total_chargable_weight_in_tonnes(given_lrs=nil)
    given_lrs = given_lrs.nil? ? lrs : given_lrs
    given_lrs.inject(0.0) { |total_chargable_weight, lr| total_chargable_weight = total_chargable_weight + lr.chargable_weight_in_tonnes if lr && lr.chargable_weight; total_chargable_weight }
  end

  def total_chargable_weight_in_kgs(given_lrs=nil)
    given_lrs = given_lrs.nil? ? lrs : given_lrs
    given_lrs.inject(0.0) { |total_chargable_weight, lr| total_chargable_weight = total_chargable_weight + lr.chargable_weight_in_kgs if lr && lr.chargable_weight; total_chargable_weight }
  end

  def chargable_weight_utilized_percentage(given_lrs=nil)
    given_lrs = given_lrs.nil? ? lrs : given_lrs
    given_lrs.inject(0.0) { |chargable_weight_utilized_percentage, lr| chargable_weight_utilized_percentage = chargable_weight_utilized_percentage + ((weight_capacity > 0.000) ? (lr.chargable_weight_utilized / weight_capacity * 100).round(2) : 0.0)  }
  end

  def total_chargable_weight_in_lbs(given_lrs=nil)
    given_lrs = given_lrs.nil? ? lrs : given_lrs
    given_lrs.inject(0.0) { |total_chargable_weight, lr| total_chargable_weight = total_chargable_weight + lr.chargable_weight_in_lbs if lr && lr.chargable_weight; total_chargable_weight }
  end

  def total_volumetric_weight_in_tonnes(given_lrs=nil)
    given_lrs = given_lrs.nil? ? lrs : given_lrs
    given_lrs.inject(0.0) { |total_chargable_weight, lr| total_chargable_weight = total_chargable_weight + lr.volumetric_weight_in_tonnes if lr && lr.chargable_weight; total_chargable_weight }
  end

  def total_weight_in_kgs(given_lrs=nil)
    given_lrs = given_lrs.nil? ? lrs : given_lrs
    given_lrs.inject(0.0) { |total_weight, lr| total_weight = total_weight + lr.weight_in_kgs if lr && lr.weight; total_weight }
  end

  def added_lrs_total_items
    total_items(added_lrs)
  end

  def total_items(given_lrs=nil)
    given_lrs = given_lrs.nil? ? lrs : given_lrs
    given_lrs.inject(0) { |total_items, lr| total_items = total_items.to_i + lr.try(:number_of_pieces).to_i }
  end

  def total_volume_in_cft(given_lrs=nil)
    given_lrs = given_lrs.nil? ? lrs : given_lrs
    given_lrs.inject(0.0) { |total_volume, lr| total_volume += lr.volume_in_cft if lr.try(:volume_in_cft); total_volume }
  end

  def number_of_packages_for(product_category_id)
    contents_for(product_category_id).map(&:units).compact.sum
  end

  def contents
    @contents ||= lrs.map(&:contents).flatten.compact
  end

  def contents_count
    contents.count
  end

  def contents_for(product_category_id)
    product_category_id.blank? ? contents : contents.select { |lrc| lrc.product_category_id == product_category_id }
  end

  def create_manifest_stops_automatically!
    # TODO do group based on lat-lng
    return [] if manifest_stops.empty?
    Manifest.transaction do
      sequence = 0

      # add pickup stops
      added_lrs.group_by { |lr| lr.group_by_column(:consignor) }.map do |key, lrs|
        lr = lrs.first
        sequence += 1
        manifest_stops.create!(:stop_sequence => sequence, :stop_area => lr.area_and_city(:consignor),
                               :stop_company => lr.consignor_company_name, :number_of_consignments => lrs.size,
                               :stop_type => ManifestStop::PICKUP, facility_id: lr.consignor_address_id)
      end

      # add drop stops
      added_lrs.group_by { |lr| lr.group_by_column(:consignee) }.map do |key, lrs|
        lr = lrs.first
        sequence += 1
        manifest_stops.create!(:stop_sequence => sequence, :stop_area => lr.area_and_city(:consignee),
                               :stop_company => lr.consignee_company_name, :number_of_consignments => lrs.size,
                               :stop_type => ManifestStop::DROP, facility_id: lr.consignee_address_id)
      end
    end
    manifest_stops
  end

  def number_of_stops
    manifest_stops.size
  end

# not being used. commenting out on Apr/11/2018
#  def group_by_column(lr, type=:consignor)
#    if lr.present?
#      if type == :consignor
#        "#{lr.try(:consignor_city)} #{lr.try(:consignor_company_name)}"
#      else
#        "#{lr.try(:consignee_city)} #{lr.try(:consignee_company_name)}"
#      end
#    end
#  end
#########

  def farthest_facility(to_facility, amongst_facilities)
      return nil if to_facility.blank? || amongst_facilities.blank?
      c = to_facility.coordinate
      #
      #Can be done in O(n)  by just going through thelist once.
      #This is not optimal by lazy Venky just did a sort.
      #
      # Commenting below piece for code
      # amongst_facilities.sort { |facility1,facility2| c.p2p_distance_to(facility2.coordinate) - c.p2p_distance_to(facility1.coordinate) }.first
      amongst_facilities.sort_by {|a| c.p2p_distance_to(a.coordinate)}.last
  end

  def farthest_origin_location(to_facility, lrs_in_trip)
    return nil if to_facility.blank? || lrs_in_trip.blank? 
    
    lr =  lrs.sort_by {|a| to_facility.coordinate.p2p_distance_to(a.origin_geo_vector)}.last
    origin_city_state = lr.consignor_city + ',' + lr.consignor_state
    origin_address_line3_and_pin = "#{lr.consignor_address_line3} [#{lr.consignor_pin}]"
    [origin_city_state, origin_address_line3_and_pin]
  end

  def farthest_destination_location(to_facility, lrs_in_trip)
    return nil if to_facility.blank? || lrs_in_trip.blank?

    lr =  lrs.sort_by {|a| to_facility.coordinate.p2p_distance_to(a.destination_geo_vector)}.last
    destination_city_state = lr.consignee_city + ',' + lr.consignee_state
    destination_address_line3_and_pin = "#{lr.consignee_address_line3} [#{lr.consignee_pin}]"
    [destination_city_state, destination_address_line3_and_pin]
  end

  def farthest_lr_consignee_lat_lng
    return nil if lane.origin_facility.blank? || lrs.all?(&:consignee_address_id)
    
    lr = lrs.sort_by {|a| lane.origin.coordinate.p2p_distance_to(a.destination_geo_vector)}.last
    lr.transport_order_extension.consignee_lat_lng.presence || (lr.consignee_lat.present? ? lr.consignee_lat.to_s + ',' + lr.consignee_lng.to_s : nil)
  end

  def farthest_lr_consignor_lat_lng
    return nil if lane.destination_facility.blank? || lrs.all?(&:consignor_address_id)

    lr = lrs.sort_by {|a| lane.destination.coordinate.p2p_distance_to(a.origin_geo_vector)}.last
    lr.transport_order_extension.consignor_lat_lng.presence || (lr.consignor_lat.present? ? lr.consignor_lat.to_s + ',' + lr.consignor_lng.to_s : nil)
  end

  def collect_addresses(type = :consignee)
    addresses = (type == :consignee) ?
                  lrs.map(&:consignee_address) :
                  lrs.map { |lr| consider_lr_current_location?(lr) && lr.current_location_facility.presence || lr.consignor_address }


    if addresses.compact.size != addresses.size
      logger.warn "Collected #{type} addresses for manifest are not all facilities"
      addresses = []
    end

    addresses.uniq
  end

  def requires_reprocurement?
    return false if closed_or_dispatched?
    return false if !procurement_request.present?
    lrs_added_since_last_procurement = manifest_lrs.select { |ml| ml.created_at > procurement_request.created_at }

    return true if lrs_added_since_last_procurement.size > 0

    origin_id, destination_id = determine_origin_and_destination
    return true if (procurement_request.origin_facility_id != origin_id or procurement_request.destination_facility_id != destination_id) && parent_trip.blank?

    weight, weight_measure = procurement_weight_and_measure
    return true if procurement_request.send("weight_in_#{weight_measure.downcase}") != weight

    return false
  end

  def determine_origin_and_destination

    pickups = drops = []
    numpickups = numdrops = 0
    overide_destination = overide_origin = nil
    origin_city_and_state = destination_city_and_state = nil
    origin_address_line3_and_pin = destination_address_line3_and_pin = nil

    if manifest_stops.size == 0

      destinations = collect_addresses(:consignee)
      origins = collect_addresses(:consignor)
      #create_manifest_stops_automatically! if create_manifest_stops_automatically?(origins, destinations)
    end

    if manifest_stops.present?
      manifest_stops = self.manifest_stops.sort do |s1, s2|
        diff = s1.stop_sequence - s2.stop_sequence
        diff = s1.id - s2.id if diff == 0
        diff
      end

      pickups = manifest_stops.select { |s1| s1.stop_type == ManifestStop::PICKUP}
      drops = manifest_stops.select { |s1| s1.stop_type == ManifestStop::DROP }
      numpickups = pickups.size
      numdrops = drops.size
    else
      numpickups = origins.size == 0 ? lrs.size : origins.size
      numdrops = destinations.size == 0 ? lrs.size : destinations.size
    end

    return [nil, nil, numpickups, numdrops] if self.is_generic_trip?
    if !lane&.single_pick? && !lane&.circular_route?
      if pickups.size == 0
        reference_loc = lane&.destination if lane&.single_drop?
        reference_loc ||= lrs.detect(&:consignee_address).try(:consignee_address).presence || lane&.destination
   
        overide_origin = farthest_facility(reference_loc, origins)

        unless lrs.all?(&:consignor_address_id)
          origin_city_and_state, origin_address_line3_and_pin = farthest_origin_location(reference_loc, lrs)
        end

      else
        first_stop = pickups.first
        first_lr = lrs.detect { |x|  x.consignor_address_id.present? && x.area_and_city(:consignor) == first_stop.stop_area && x.consignor_company_name == first_stop.stop_company }
        overide_origin = first_lr.try(:consignor_address)
      end
    end

    reference_loc = nil
    if !lane&.single_drop? && !lane&.circular_route?
      if drops.size == 0
        reference_loc = lane&.origin if lane&.single_pick?
        reference_loc ||= overide_origin.presence || lane&.origin

        overide_destination = farthest_facility(reference_loc, destinations)
       
        if overide_destination.nil? && destinations.blank? && !lrs.all?(&:consignee_address_id)
          destination_city_and_state, destination_address_line3_and_pin = farthest_destination_location(reference_loc, lrs)
        end

      else
        last_stop = drops.last
        last_lr = lrs.detect { |x| x.consignee_address_id.present? && x.area_and_city(:consignee) == last_stop.stop_area  && x.consignee_company_name == last_stop.stop_company }
        overide_destination = last_lr.try(:consignee_address)
      end
    end

    origin_id = overide_origin.try(:id).presence || lane&.origin_facility_id.presence || origin_facility_id
    destination_id = overide_destination.try(:id).presence || lane&.destination_facility_id.presence || final_destination_facility_id

    [origin_id, destination_id, numpickups, numdrops, origin_city_and_state, destination_city_and_state, origin_address_line3_and_pin, destination_address_line3_and_pin]
  end

  def build_new_procurement_request(determine_origin_required = true)
    # NOTE using current_location_facility instead of consignor_address_id


    consignor_consignee_array = lrs.map { |lr| [lr.consignor_company_id,  lr.consignee_company_id] }

    consignor_company_array = consignor_consignee_array.map { |a| a[0] }.uniq
    consignor_company_id = valid_uniq_value?(consignor_company_array) ? consignor_company_array.first : nil

    consignee_company_array = consignor_consignee_array.map { |a| a[1] }.uniq
    consignee_company_id = valid_uniq_value?(consignee_company_array) ? consignee_company_array.first : nil

    origin_id, destination_id, numpickups, numdropoffs, origin_city_state, destination_city_state, pickup_area, delivery_area = determine_origin_and_destination

    origin_city = origin_city_state if origin_city_state.present?
    origin_id = nil unless determine_origin_required 
    origin_id = nil if origin_city_state.present?

    destination_city = destination_city_state if destination_city_state.present?
    destination_id = nil if destination_city_state.present?

    weight, weight_measure = procurement_weight_and_measure
    pr = self.build_procurement_request(:additional_notes => "#{numpickups} " + "pickup".my_pluralize(numpickups) +" and #{numdropoffs} " + "delivery".my_pluralize(numdropoffs),
                                   :requester_id              => service_provider_id,
                                   :origin_facility_id        => origin_id,
                                   :destination_facility_id   => destination_id,
                                   :truck_category_id         => truck_category_id,
                                   :number_of_trucks_required => 1,
                                   :truck_size_id             => truck_category.try(:truck_size_id),
                                   :truck_type_id             => truck_category.try(:truck_type_id),
                                   :distance                  => distance,
                                   :weight                    => weight,
                                   :weight_measure            => weight_measure,
                                   :is_full_load              => is_full_load,
                                   :consignor_company_id      => consignor_company_id,
                                   :consignee_company_id      => consignee_company_id,
                                   :ready_for_pickup_at       => manifest_date,
                                   :service_option_id         => service_option_id,
                                   :creator_shipper_facility_id => origin_facility_id
                                  )
    unless pr.origin_facility_id
      pr.origin_input  = "#{self.trip_origin_city}, #{self.trip_origin_state}"   
      pr.pickup_area   = pickup_area.present? ? pickup_area : "#{self.trip_origin_city}, #{self.trip_origin_state}"
      if origin_city.present?
        pr.origin_input     = origin_city
      end
    end

    unless pr.destination_facility_id
      pr.destination_input  = "#{self.trip_destination_city}, #{self.trip_destination_state}"   
      pr.delivery_area      = delivery_area.present? ? delivery_area : "#{self.trip_destination_city}, #{self.trip_destination_state}"
      if destination_city.present?
        pr.destination_input  = destination_city
      end
    end

    pr
  end

  def valid_uniq_value?(array)
    array.size == 1 && !array.include?(nil)
  end

  def procurement_weight_and_measure
    in_kgs = ptl? && truck_category.try(:max_weight).to_f < 1.0 
    weight_measure = in_kgs ? Quote::KGS : Quote::TONNES
     
    if added_lrs.present?
      weight = in_kgs ? added_lrs_total_weight_in_kgs : added_lrs_total_weight_in_tonnes
    else
      weight = TranstechHelper.convert_weight(Quote::TONNES, procurement_weight_for_empty_manifest, weight_measure)
    end
    [weight, weight_measure]
  end

  def distance
    case
    when trip_distance.to_f > 0.0 then trip_distance
    when lane.try(:distance).to_f > 0.0 then lane.distance
    else distance_ran
    end
  end

  def facility_pair_distance
    if lane.consider_aggregate_stop_distance?
      return @facility_pair_distance if @facility_pair_distance.present?
      @facility_pair_distance = 0.0
      manifest_stops_coordinates.map(&:id).each_cons(2) do |id_pair|
        facility_pair = FacilityPair.where(origin_coordinate_id: id_pair.first, destination_coordinate_id: id_pair.last).first
        if id_pair.first == id_pair.last
          fp_distance = 0.0
        else
          return 0.0 unless facility_pair.present?
          fp_distance = facility_pair.map_distance.to_f
        end
        @facility_pair_distance += fp_distance
      end
    else
      @facility_pair_distance = challan.try(:actual_facility_pair_distance).presence
    end
    @facility_pair_distance
  end

  def geoarc_distance
    if lane.consider_aggregate_stop_distance?
      return @geoarc_distance if @geoarc_distance.present?
      @geoarc_distance = 0.0
      manifest_stops_coordinates.each_cons(2) do |cp|
        geo_vector_1 = ShipX::GeoVector.new({:lat => cp.first.lat.to_f, :lng => cp.first.lng.to_f})
        geo_vector_2 = ShipX::GeoVector.new({:lat => cp.last.lat.to_f, :lng => cp.last.lng.to_f})
        @geoarc_distance += ShipX::GeoArc.new(geo_vector_1, geo_vector_2).length
      end
    else
      @geoarc_distance = challan.arc.try(:length)
    end
    @geoarc_distance
  end

  def google_api_distance
    trip_distance
  end

  def distance_ran
    challan.try(:distance_ran).to_f
  end

  def manifest_stops_coordinates
    coordinates = [lane.origin_facility.try(:coordinate)]
    manifest_stops.sort_by(&:stop_sequence).each{|ms| coordinates << ms.facility.try(:coordinate)}
    coordinates.compact
  end

  def close_if_all_lrs_are_delivered!(close_location_id = nil)
     close!(lrs.map(&:delivered_at).compact.max) if lrs.all? { |lr| lr.delivered? || lr.canceled? || lr.is_closed}
  end

  def remove_attempted_lrs
    manifest_lrs.where(status: ManifestLr::STATUS_ATTEMPTED).delete_all
  end

  def close!(time=nil, recompute_sub_manifest_wt=true, close_location_id = nil, complete=false, canceled=false, force=false, close_notes=nil)
    return if closed?
    Manifest.transaction do
      visible_planned_stops.map { |ps| SidekiqWorker.is_worker_active?(UpdateSubManifestWeightAndVolumeWorker) ? UpdateSubManifestWeightAndVolumeWorker.perform_in(25.seconds, self&.id, ps&.id) : self.send_later(:update_sub_manifest_weight_and_volume, ps) } if recompute_sub_manifest_wt
      remove_attempted_lrs if is_out_for_pickup?
      device_tokens.clear if device_tokens.present? 
      auto_generate_manifest_stops if auto_generate_manifest_stops?
      if complete && manual_closure_required?
        update_attributes!(status: COMPLETED)
        create_trip_complete_event
      else
        update_attributes!(status: CLOSED, close_notes: close_notes)
        if challan.present? && !challan&.canceled?
          close_secondary_transport_order(time, close_location_id)
        elsif procurement_request.present?
          #If procurement request exists, it will be in created/booked. We need to cancel it.
          procurement_request.cancel_procurement_request
        end

        visible_planned_stops.map(&:close!)
        if canceled
          self.trip_order.destroy if trip_order.present?
        elsif trip_order.present? && child_trip.blank?
          trip_order.update_attributes!(state: TransportOrder::DELIVERED, delivered_at: time || Time.now)
        elsif trip_order.blank? && parent_trip.present? && parent_trip.trip_order.present?
          parent_trip.trip_order.update_attributes!(state: TransportOrder::DELIVERED, delivered_at: time || Time.now)
        end
        event_description = nil
        if canceled
          event_description = "Trip #{number} is canceled."
        elsif force
          event_description = "Trip #{number} force unloaded"
        end
        record_dock_out(nil, nil, close_location_id || final_destination_facility_id, true, time)
        event_description += "(#{close_notes})" if event_description.present? && close_notes.present?
        create_trip_close_event(time,close_location_id, event_description)
      end
      trip_order.record_cost_plus_charges_offline if trip_order.present?
      Ct::Task.auto_close_tracking_task(self, auto_close_check=false)
    end
  end

  def create_trip_complete_event
    events.create!(:creator_id => updater.try(:id),
                        :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::GENERAL).try(:id),
                        :occurred_at => Time.current,
                        :event_location_facility_id => final_destination_facility_id,
                        :description => "Trip ##{number} Completed!"
                          )
  end

  def create_trip_close_event(time,close_location_id = nil, event_description = nil)
    events.create!(creator_id: updater.try(:id),
                      event_type: Event::CLOSED,
                      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::CLOSED).try(:id),
                      occurred_at: time.presence || Time.current,
                      event_location_facility_id: close_location_id.presence || final_destination_facility_id,
                      event_location: final_destination_facility.try(:city_name),
                      description: event_description.presence || "Trip number #{number} is closed.#{self.close_notes}")
  end

  def create_stop_skip_event(stops, user = nil)
    events.create!(creator_id: user.try(:id).presence || updater.try(:id),
                      event_type: Event::SKIP_MANIFEST_STOP,
                      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::SKIP_MANIFEST_STOP).try(:id),
                      occurred_at: Time.current,
                      event_location_facility_id:  user&.facility_id&.presence || stops.map(&:facility).first&.id,
                      event_location: user&.facility&.city_name&.presence || stops.map(&:facility).first.try(:city_name),
                      temperature: 0.0,
                      description: "Stops #{stops.map(&:facility).map(&:name).to_sentence} Skipped.")
  end

  def close_secondary_transport_order(time=nil, close_location_id=nil)
    challan.try(:record_pod_and_update, challan_delivery_attrs(time, close_location_id))
    challan.secondary_transport_orders.map{|sto| sto.record_pod_and_update(challan_delivery_attrs(time, close_location_id))} if challan.is_a?(VehicleOrder)
  end

  def challan_delivery_attrs(time=nil, close_location_id=nil)
    hash = { "delivered_at" => time.presence || Time.current, "delivered_to_contact_name" => self.challan.is_a?(Lr) ? 'Hub/customer' : 'Trip Closed' }
    if challan.is_a?(Lr)
      closing_facility_name = close_location_id.present? && Facility.find_by_id(close_location_id) || final_destination_facility
      hash["delivered_at_location"] = closing_facility_name.full_name_with_code if closing_facility_name.respond_to?(:full_name_with_code)
    end
    hash
  end

  def cancel!
    raise ShipxException.new("Invoice is submitted for TripOrder/challan, cannot cancel Trip", self) if trip_order.try(:invoice).try(:uneditable?) || challan.try(:invoice).try(:uneditable?)
    if cancelable?
      Manifest.shipx_transaction do
        ManifestLr.where(:manifest_id => self.id).destroy_all
        close!(nil, true, nil, false, true)
      end
    end
  end

  def cancelable?(facility_ids=[])
    active? && !is_confirmed? && dispatch_event.blank? &&
      (facility_ids.blank? || facility_ids.include?(origin_facility_id)) &&
      challan.blank? &&
      manifest_lrs.all?(&:cancelable?)
  end

  def closed_or_dispatched?
   closed? || dispatch_event.present?
  end

  def dispatched?
    dispatch_event.present?
  end

  def actionable?
    !closed_or_dispatched?
  end

  def destination_facility_name
    if is_delivery_to_customer == true
      'Delivery to customer(s)'
    elsif destination_vendor_facility_id.present?
      destination_vendor.try(:name) + ', ' + destination_vendor_facility.try(:city_name)
    else
      final_destination_facility.try(:name)
    end
  end

  # TODO inefficient
  def line_item_unit_type
    if @unit_type.blank?
      types  = lrs.map { |c| c.line_item_unit_type }.uniq
      @unit_type   = types.size == 1 ? types.first : Lr::ITEMS
    end
    @unit_type
  end

  # TODO inefficient
  def number_of_packages
    @packages = contents.map(&:units).compact.sum
  end

  def number_of_package_labels
    @package_lables ||= contents.map(&:no_of_packages).compact.sum
  end

  def number_of_pieces
    if @pieces.blank?
      pieces ||= number_of_packages
      type    = 'Items'
      type    = pieces == 1 ? type.singularize : type
      @pieces = pieces.to_s + " " + type
    end
    @pieces
  end

  Request::ROAD_WEIGHT_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("weight_in_#{uom}") {
      if lrs.present?
        lrs.inject(0) { |sum, c| sum += c.send("weight_in_#{uom}").to_f }
      elsif challan.present?
        TranstechHelper.convert_weight(challan.weight_measure, challan.weight.to_f, to_measure)
      else
        BigDecimal(0)
      end
    }

    define_method("volumetric_weight_in_#{uom}") { |in_wt_per_cft = nil|
      if lrs.present?
        lrs.inject(0) { |sum, c| sum += c.send("volumetric_weight_in_#{uom}", in_wt_per_cft).to_f }
      elsif challan.present?
        TranstechHelper.convert_weight(Request::KGS, challan.volumetric_weight(in_wt_per_cft).to_f, to_measure)
      else
        BigDecimal(0)
      end
    }

    define_method("chargable_weight_in_#{uom}") { |in_wt_per_cft = nil|
      if lrs.present?
        lrs.inject(0) { |sum, c| sum += c.send("chargable_weight_in_#{uom}", in_wt_per_cft).to_f }
      else
        [send("weight_in_#{uom}"), send("volumetric_weight_in_#{uom}", in_wt_per_cft).to_f].max
      end
    }
  end

  Request::ROAD_VOLUME_MEASURES.each do |to_measure|
    uom = to_measure.downcase

    define_method("volume_in_#{uom}") {
      if lrs.present?
        lrs.inject(0) { |sum, c| sum += c.send("volume_in_#{uom}").to_f }
      elsif challan.present?
        v_measure = TranstechHelper.dimension_uom_for(challan.volume_measure)
        to_m = TranstechHelper.dimension_uom_for(to_measure)
        TranstechHelper.convert_volume(v_measure, challan.volume.to_f, to_m, shipx_customer&.use_acft)
      else
        BigDecimal(0)
      end
    }
  end

  def number_of_damaged_and_short_packages
    h = {Lr::DAMAGED => 0, Lr::SHORT => 0, Lr::DELIVERED_SAFELY => 0 }
    lrs.each do |lr|
      hash = lr.number_of_damaged_and_short_packages
      h[Lr::DAMAGED] = h[Lr::DAMAGED] + hash[Lr::DAMAGED]
      h[Lr::SHORT]   = h[Lr::SHORT]   + hash[Lr::SHORT]
      h[Lr::DELIVERED_SAFELY]  = h[Lr::DELIVERED_SAFELY]   + hash[Lr::DELIVERED_SAFELY]
    end
    h
  end

  def number_of_lrs_delivered
    lrs.map { |lr| lr.delivered? }.select { |s| s == true }.size
  end

  def number_of_lrs_damaged
    lrs.map { |lr| lr.delivered_without_damage_and_shortage? }.select { |s| s == false }.size
  end

  def number_of_lrs_pending_delivery
    lrs.map { |lr| lr.delivered? }.select { |s| s == false }.size
  end

  def number_of_delivery_feedback_events
    lrs.inject(0) { |sum, lr| sum = sum + lr.number_of_delivery_feedback_events }
  end

  def event_location_facility_list(user, event_type=nil, include_user_facilities=true)
    return dispatch_facility_list(user.try(:facility_ids)) if event_type == Event::DISPATCHED

    f_array = [origin_facility, final_destination_facility]
    f_array = f_array + visible_planned_stops.intermediate.map(&:facility)
    f_array = f_array + manifest_stops.map(&:facility)
    f_array = f_array + lane.unique_points(full_objects=true) if lane.present?
    f_array = f_array + Facility.find(user.try(:facility_list).map{|k,v| v}.uniq).to_a unless event_type == Event::SKIP_MANIFEST_STOP || !include_user_facilities
    f_array = event_type == Event::SKIP_MANIFEST_STOP ? f_array - [origin_facility, final_destination_facility, skipped_stops].flatten.uniq : f_array
    f_list = f_array.uniq.reject(&:blank?).map { |f| [f.show_name(user.try(:employed_by_id)), f.id]}
  end

  def skipped_stops
    f_array = []
    f_array = f_array + planned_stops.select(&:is_skipped).map(&:facility)
    f_array = f_array + manifest_stops.select(&:is_skipped).map(&:facility)
    f_array = lane.circular_route? ? f_array.uniq - unskippable_stops_for_round_trip : f_array
    f_array.uniq
  end

  def unskippable_stops_for_round_trip
    ps = planned_stops.group_by(&:facility)
    ms = manifest_stops.group_by(&:facility)
    unskippable_ps = []
    ps.each do |facility, _ps|
     _ps.count > 1 && _ps.select(&:is_skipped?).count == 1 ?  unskippable_ps << facility : nil
    end
    ms.each do |facility, _ms|
     _ms.count > 1 && _ms.select(&:is_skipped?).count == 1 ?  unskippable_ps << facility : nil
    end
    unskippable_ps.uniq
  end

  def set_unload_facility_id(facility_id=nil)
    self.unloaded_at_facility_id = (facility_id) ? facility_id : final_destination_facility_id # which is service provider's serving branch at destination
  end

  def charges
    if @charges.blank?
      @charges = {}
      lrs.each {|lr|
        lr.charges.each{|description, charge| @charges[description] = @charges[description].to_f + charge}
      }
    end
    @charges
  end

  def last_unload_date
    manifest_lrs.map{ |lr| lr.unloaded_at}.compact.try(:max)
  end

  def auto_close_on_unload?(unload_location_id=nil, force=false, complete=false)
    return false if manual_closure_required? && !complete
    return true if force
    dest_facility_id = destination_stop&.manually_added_stop? ? destination_stop.facility_id : lane&.destination_facility_id
    return true if lane && (!needs_unload_at_destination? || dest_facility_id == unload_location_id)
    return false    
  end

  def unload_empty_manifest_allowed_at(unload_location_id)
    added_lrs.blank? && (lane.destination_facility_id.blank? || unload_location_id == lane.destination_facility_id)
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

  def set_seal_number(seal_no,seal2_no)
    reload
    if challan.present?
      challan.seal_number = [seal_no, seal2_no].select(&:present?).join(",")
      challan.save!
      @seal_number = seal_no
    else
      raise ShipxException.new("Seal Number cannot be assigned before procuring vehicle", self)
    end
  end

  def seal_number_required?
    !skip_seal_number_validation? && seal_number_count > 0
  end

  def seal_number_count
    return @seal_number_count if @seal_number_count.present?
    tc_id = truck_category_id.presence || challan.try(:truck_category_id).presence
    serviced_tc = service_provider.serviced_truck_categories.find_by_truck_category_id(tc_id) if service_provider.present? && tc_id.present?
    @seal_number_count = serviced_tc.try(:seal_number_count).to_i
  end

  def skip_seal_number_validation?
    return true if lane&.is_seal_not_required?
    if shipper_ids.present? && shipper_ids.size == 1
      shipper = Shipper.find_by_id(shipper_ids.last)
      return true if shipper.try(:seal_number_not_required)
    end
  end

  def validate_loading_status(event_location_facility_id)
    has_loaded_lrs = manifest_lrs.eager_load(:sub_manifest).
                      where('sub_manifests.entry_facility_id = ?', event_location_facility_id).
                      where(status: [ManifestLr::STATUS_BEING_LOADED, ManifestLr::STATUS_LOADED]).present?
    has_partially_loaded_lrs = has_loaded_lrs && manifest_lrs.eager_load(:sub_manifest).
                                  where('sub_manifests.entry_facility_id = ?', event_location_facility_id).
                                  where('status != ?', ManifestLr::STATUS_LOADED).present?

    raise ShipxException.new("All consignments not loaded", self) if has_partially_loaded_lrs.present?
  end

  def validate_lr_procurements
    booked_service_provider_id = booked_procurement_response.try(:service_provider_id)
    wrongly_procured_lrs = added_lrs.where('exists (select 1 from transport_orders t, requests r where t.request_id = r.id and t.service_provider_id != ? and r.requestable_type = ? and r.requestable_id = transport_orders.id)', booked_service_provider_id, 'TransportOrder').includes(:provided_service, { secondary_transport_orders: :provided_service }).map(&:number)
    if wrongly_procured_lrs.present?
      wrong_lr_numbers = wrongly_procured_lrs.join(", ")
      raise ShipxException.new("Lrs #{wrong_lr_numbers} procured for different service provider", self)
    end
  end

  def is_trip_type_matched?
    return true unless challan.try(:attached_vehicle).present?
    avtt = challan.try(:attached_vehicle).trip_type
    avtt.blank? || procurement_type == avtt
  end
  
  def seal_ranges_for(facility_id=origin_facility_id)
    facility_id = Facility.find(facility_id).facility_for(service_provider_id, false).try(:id) if facility_id.present?
    seal_ranges = service_provider.seal_ranges.where(is_disabled: false, facility_id: facility_id) if facility_id.present?
    seal_ranges = service_provider.seal_ranges.where(is_disabled: false, facility_id: nil) if seal_ranges.blank?
    seal_ranges
  end

  def validate_seal_number_against_range(seal_numbers, origin_facility_id)
    seal_ranges = seal_ranges_for(origin_facility_id)
    seal_numbers = seal_numbers.compact

    if seal_numbers.present?
      seal_numbers.each do |seal_number|
        if seal_ranges.present? && !seal_ranges.detect{ |range| range.validate_number(seal_number)}
          raise ShipxException.new("Invalid Seal number #{seal_number}",self)
        end
      end
    end
  end

  def dispatch(event_hash)
    Rails.logger.info "Dispatch - Start: Trip# #{number}, PID: #{$$}, Event Hash: #{event_hash.inspect} ----> #{DateTime.now}"

    raise ShipxException.new("Trip is on Hold.", self) if holds.present?
    Rails.logger.info "Dispatch - No holds present"

    raise ShipxException.new("Trip Type Mismatch", self) unless is_trip_type_matched?
    Rails.logger.info "Dispatch - Trip type matched"

    if is_delay_reason_required?(event_hash) && event_hash.include?("dispatch_delay_reason_id") && event_hash[:dispatch_delay_reason_id].blank?
      Rails.logger.error "Dispatch - Delay reason missing"
      raise ShipxException.new("Delay reason should be selected", self)
    end

    if event_hash[:seal_number].blank? && seal_number_count > 0 && !skip_seal_number_validation?
      Rails.logger.error "Dispatch - Seal number missing"
      raise ShipxException.new("Seal Number cannot be blank.", self)
    end

    if event_hash[:seal_number2].blank? && seal_number_count > 1 && !skip_seal_number_validation?
      Rails.logger.error "Dispatch - Seal2 number missing"
      raise ShipxException.new("Seal2 Number cannot be blank.", self)
    end

    if event_hash[:seal_number2].presence && event_hash[:seal_number] == event_hash[:seal_number2] && !skip_seal_number_validation?
      Rails.logger.error "Dispatch - Seal numbers not unique"
      raise ShipxException.new("Seal Numbers should be unique", self)
    end

    Rails.logger.info "Dispatch - Validating seal numbers against range"
    validate_seal_number_against_range([event_hash[:seal_number], event_hash[:seal_number2]], event_hash[:event_location_facility_id])

    if !self.pickup? && self.lrs.select(&:created?).detect(&:unconfirmed?).present?
      Rails.logger.error "Dispatch - Not all consignments confirmed #{self.pickup?}---#{self.lrs.inspect} -- #{self.lrs.select(&:created?).detect(&:unconfirmed?).inspect}----#{self.lrs.select(&:created?)}"
      raise ShipxException.new("Not all consignments have been confirmed", self)
    end

    if check_gate_check_out_is_pending(event_hash[:event_location_facility_id].to_i)
      Rails.logger.error "Dispatch - Gate check out pending at #{vehicle_available_at_facility_name}"
      raise ShipxException.new("Gate Check Out pending in #{vehicle_available_at_facility_name}", self)
    end

    last_mile_lr_service_mismatch if self.requires_outsourced_delivery_lr? && secondary_service_provider.present?
    validate_lr_procurements if delivery?
    validate_loading_status(event_hash[:event_location_facility_id]) if event_hash[:event_location_facility_id].present?

    check_for_existing_active_challans unless dispatched?
    confirm_before_dispatch if self.can_be_confirm?

    to_be_picked_lrs = lrs.select { |x| x.to_be_picked? }.map(&:number).join(",")
    if to_be_picked_lrs.present?
      Rails.logger.error "Dispatch - Pick info not recorded for consignments: #{to_be_picked_lrs}"
      raise ShipxException.new("Pick info not recorded for consignment(s) #{to_be_picked_lrs}", self)
    end

    if manifest_lrs.where(status: ManifestLr::STATUS_BEING_UNLOADED).count.nonzero?
      Rails.logger.error "Dispatch - Some consignments are being unloaded"
      raise ShipxException.new("Some consignments are being unloaded", self)
    end

    Rails.logger.info "Dispatch - Passing all pre-dispatch validations"

    Manifest.transaction do
      event = self.events.build(event_hash)
      description = event.seal_number.present? ? "Seal# #{event.seal_number}." : "Trip# #{number}."
      description += ',' + "Seal2# #{event.seal_number2}." if event.seal_number2.present?
      event.description = event.description.present? ? "#{description} ( #{event.description} )" : description
      Rails.logger.info "Dispatch - Event description set: #{event.description}"

      event.save!
      Rails.logger.info "Dispatch - Event saved successfully: ID #{event.id}"

      if event.try(:event_location_facility).blank?
        Rails.logger.info "Dispatch - Updating lat/lng for in-transit event"
        event.update_lat_lng_for_intransit
      end

      if self.challan.present? && (self.challan.transport_order_extension.consignor_lat_lng.present? || self.challan.transport_order_extension.consignee_lat_lng.present?)
        Rails.logger.info "Dispatch - Updating farthest lat/lng for challan"
        self.challan.set_or_update_farthest_lat_lng
      end

      if event.seal_number.present? || event.seal_number2.present?
        Rails.logger.info "Dispatch - Setting seal numbers: #{event.seal_number}, #{event.seal_number2}"
        set_seal_number(event.seal_number, event.seal_number2)
      end

      if event.try(:event_location_facility).present?
        planned_stop = visible_planned_stops.where(dispatch_pending: true).where(facility_id: event.event_location_facility_id).first
        if planned_stop.present?
          Rails.logger.info "Dispatch - Processing planned stop ID #{planned_stop.id}"
          update_vehicle_utilization_for(planned_stop)
          planned_stop.dispatch(event.occurred_at)

          if SidekiqWorker.is_worker_active?(UpdatePlannedStopDepartureAttributesWorker)
            Rails.logger.info "Dispatch - Performing UpdatePlannedStopDepartureAttributesWorker async"
            UpdatePlannedStopDepartureAttributesWorker.perform_async(
              self.id, planned_stop.id, event.creator_id, event_hash[:dispatch_delay_reason_id].to_i,
              event.try(:event_location_facility)&.id, event.try(:event_location_facility)&.class&.name, event&.occurred_at
            )
          else
            Rails.logger.info "Dispatch - Performing send_later update for planned stop departure attributes"
            self.send_later(:update_planned_stop_departure_attributes, planned_stop, event.creator, event_hash[:dispatch_delay_reason_id].to_i, event.try(:event_location_facility), event&.occurred_at)
          end

          Rails.logger.info "Dispatch - Recording dock out for planned stop ID #{planned_stop.id}"
          self.record_dock_out(planned_stop, event.creator)
        end
      end

      if self.challan.present? && challan.request.present? && challan.request.spot_authorization_required?
        Rails.logger.info "Dispatch - Updating market vehicle authorizations"
        update_market_vehicle_auths
      end

      if !is_out_for_pickup?
        Rails.logger.info "Dispatch - Updating manifest LR status"
        update_manifest_lr_status(event.occurred_at)
      end

      Rails.logger.info "Dispatch - Completed successfully for Trip# #{number}"
      true
    end
  end


  def dispatch_old(event_hash)
    raise ShipxException.new("Trip is on Hold.", self) if holds.present?
    raise ShipxException.new("Trip Type Mismatch", self) unless is_trip_type_matched?
    raise ShipxException.new("Delay reason should be selected", self) if is_delay_reason_required?(event_hash) &&
                                                                         event_hash.include?("dispatch_delay_reason_id") &&
                                                                         event_hash[:dispatch_delay_reason_id].blank? 
    raise ShipxException.new("Seal Number cannot be blank.", self) if event_hash[:seal_number].blank? && seal_number_count > 0 && !skip_seal_number_validation?
    raise ShipxException.new("Seal2 Number cannot be blank.", self) if event_hash[:seal_number2].blank? && seal_number_count > 1 && !skip_seal_number_validation?
    raise ShipxException.new("Seal Numbers should be unique", self) if event_hash[:seal_number2].presence && event_hash[:seal_number] == event_hash[:seal_number2] && !skip_seal_number_validation?
    validate_seal_number_against_range([event_hash[:seal_number],event_hash[:seal_number2]], event_hash[:event_location_facility_id])
    raise ShipxException.new("Not all consignments have been confirmed", self) if !self.pickup? && self.lrs.select(&:created?).detect(&:unconfirmed?).present?
    raise ShipxException.new("Gate Check Out pending in #{vehicle_available_at_facility_name}", self) if check_gate_check_out_is_pending(event_hash[:event_location_facility_id].to_i)
    last_mile_lr_service_mismatch if self.requires_outsourced_delivery_lr? && secondary_service_provider.present?
    validate_lr_procurements if delivery?
    validate_loading_status(event_hash[:event_location_facility_id]) if event_hash[:event_location_facility_id].present?

    check_for_existing_active_challans unless dispatched?
    confirm_before_dispatch if self.can_be_confirm?
    to_be_picked_lrs = lrs.select { |x| x.to_be_picked? }.map(&:number).join(",")
    raise ShipxException.new("Pick info not recorded for consignment(s) #{to_be_picked_lrs}", self) if to_be_picked_lrs.present?
    raise ShipxException.new("Some consignments are being unloaded", self) if manifest_lrs.where(status: ManifestLr::STATUS_BEING_UNLOADED).count.nonzero?
    
    Manifest.transaction do
      event = self.events.build(event_hash)
      description = event.seal_number.present? ? "Seal# #{event.seal_number}." : "Trip# #{number}."
      description = description +','+"Seal2# #{event.seal_number2}." if event.seal_number2.present?
      event.description = event.description.present? ? "#{description} ( #{event.description} )" : description
      event.save!
      event.update_lat_lng_for_intransit if event.try(:event_location_facility).blank?
      self.challan.set_or_update_farthest_lat_lng if self.challan.present? && (self.challan.transport_order_extension.consignor_lat_lng.present? || self.challan.transport_order_extension.consignee_lat_lng.present?)

      set_seal_number(event.seal_number, event.seal_number2) if event.seal_number.present? || event.seal_number2.present?
      if event.try(:event_location_facility).present?
        planned_stop = visible_planned_stops.where(dispatch_pending: true).where(facility_id: event.event_location_facility_id).first
        if planned_stop.present?
          update_vehicle_utilization_for(planned_stop)
          planned_stop.dispatch(event.occurred_at) 
          if SidekiqWorker.is_worker_active?(UpdatePlannedStopDepartureAttributesWorker)
            Rails.logger.info("Manifest---dispatch---UpdatePlannedStopDepartureAttributesWorker---")
            UpdatePlannedStopDepartureAttributesWorker.perform_async(self.id, planned_stop.id, event.creator_id, event_hash[:dispatch_delay_reason_id].to_i, event.try(:event_location_facility)&.id, event.try(:event_location_facility)&.class&.name, event&.occurred_at)
          else
            Rails.logger.info("Manifest---dispatch---DelayedJob---")
            self.send_later(:update_planned_stop_departure_attributes, planned_stop, event.creator, event_hash[:dispatch_delay_reason_id].to_i, event.try(:event_location_facility), event&.occurred_at)
          end          
          self.record_dock_out(planned_stop, event.creator)
        end
      end
      
      update_market_vehicle_auths if  self.challan.present? && challan.request.present?  && challan.request.spot_authorization_required?

      update_manifest_lr_status(event.occurred_at) if !is_out_for_pickup?
      true
    end
  end


  def check_gate_check_out_is_pending(current_location_facility_id)
    vehicle = challan.try(:vehicle)
    return false unless vehicle.present?

    va = vehicle.vehicle_availability
    last_stop = last_dispatch_event&.event_location_facility
    return false unless last_stop.present?
    last_stop = Facility.find_by_id last_stop.id
    last_check_out_event = events.where('description like ?', "Gate check-out Vehicle #{vehicle.number}").where(event_location: [last_stop&.full_name, last_stop&.inventory_facility&.full_name])

    va.present? && va.is_check_in && last_stop.id != current_location_facility_id  && !last_check_out_event.present? && last_stop.inventory_facility.try(:manual_gate_check_out_mandatory)
  end

  def vehicle_available_at_facility_name
    last_stop = last_dispatch_event&.event_location_facility
    last_stop&.full_name if last_stop.present?
  end

  def record_dock_out(planned_stop = nil, user = nil, close_location_id = nil, dock_out_on_close_trip = false, dock_out_time = nil)
    if dock_out_on_close_trip
     dock_record = dock_records.where(status: DockRecord::DOCK_IN).last
    else
     dock_record = dock_records.where(facility_id: [planned_stop.try(:facility_id), planned_stop.try(:service_provider_facility_id)], status: DockRecord::DOCK_IN).last
    end
    return unless dock_record.present?

    dock_record.update_attributes!(status: DockRecord::DOCK_OUT)
    dock_out_facility_id = planned_stop.try(:facility_id).presence || close_location_id
    record_dock_out_event!(dock_record, planned_stop, dock_out_facility_id, user, dock_out_time)
  end

  def record_dock_out_event!(dock_record, planned_stop, dock_out_facility_id, user, dock_out_time = nil)
    Manifest.shipx_transaction do
      update_dock_out_time_on_stop(planned_stop, dock_out_facility_id, dock_out_time)
      self.events.create!(:creator_id => user.try(:id).presence || updater.try(:id),
                          :event_type => Event::DOCK_OUT,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::DOCK_OUT).try(:id),
                          :occurred_at => dock_out_time.presence || Time.current,
                          :reported_by => user.try(:name).presence || updater.try(:name),
                          :event_location_facility_id => dock_out_facility_id.presence || final_destination_facility_id,
                          :description => "Dock out at #{dock_record.location.try(:name)}"
                         )
    end
  end

  def record_dock_cancel_event(dock_record, user)
     Manifest.shipx_transaction do
      self.events.create!(:creator_id => user.try(:id).presence || updater.try(:id),
                          :event_type => Event::DOCK_ASSIGNMENT_CANCELED,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::DOCK_ASSIGNMENT_CANCELED).try(:id),
                          :occurred_at => Time.current,
                          :reported_by => user.try(:name).presence || updater.try(:name),
                          :event_location_facility_id => user.facility_id,
                          :description => "Dock assignment canceled at #{dock_record.location.try(:name)}"
                         )
    end
  end

  def update_planned_stop_departure_attributes(planned_stop, user, delay_reason_id, dispatched_loc, dispatched_time)
    if !planned_stop.previous_stop(self.id).present? && !planned_stop.act_arrival_time.present?
      update_arrival_time_for_origin_stop(planned_stop, user)
    end
    update_arrival_attributes_and_vehicle_availability(planned_stop, challan.try(:vehicle), dispatched_loc)
    unless planned_stop&.act_arrival_time.present?
      vehicle_reached_event  = fetch_valid_vehicle_reached_event(planned_stop, Event::VEHICLE_REACHED, dispatched_loc.try(&:id))
      vehicle_docked_event   = fetch_valid_vehicle_docked_event(planned_stop, Event::DOCKED, dispatched_loc.try(&:id))
     _act_arrival_time       = [vehicle_reached_event&.occurred_at, vehicle_docked_event&.occurred_at].compact.min.presence || dispatched_time
      planned_stop.record_act_arrival_time(_act_arrival_time)
    end
    recompute_current_time(planned_stop, ARRIVAL_DELAY)
    recompute_current_time(planned_stop, DEPARTURE_DELAY)
    recompute_weight_and_volume_for_stop(planned_stop) && planned_stop.update_delivery_delay_reason_for_stop(delay_reason_id, update_type="dispatch")
  end

  def update_arrival_attributes_and_vehicle_availability(planned_stop, vehicle, dispatched_or_unload_loc)
    va = vehicle.try(:vehicle_availability)
    return unless vehicle.present? && va.present?
    return unless is_gate_check_in_recorded_for_facility?(va, planned_stop)
    attrs = {}
    _previous_stop = planned_stop.previous_stop(self.id) if planned_stop.present?

    if _previous_stop.blank? || _previous_stop.act_departure_time.blank? || _previous_stop.act_departure_time < va.checkin_time
      attrs[:act_gate_in_time]  = va.checkin_time unless planned_stop.act_gate_in_time.present?
      attrs[:act_arrival_time]  = va.checkin_time if planned_stop.try(:act_arrival_time).blank? || planned_stop.try(:act_arrival_time) > va.checkin_time
    end

    planned_stop.update_attributes!(attrs) if planned_stop.present? && attrs.present?
    vehicle.record_availability!({status: VehicleAvailability::DISPATCHED})
  end

  def is_gate_check_in_recorded_for_facility?(va, planned_stop)
   [planned_stop.try(:facility_id), planned_stop.try(:service_provider_facility_id)].include?(va.available_at_facility_id.try(:to_i)) &&
   [VehicleAvailability::GATE_CHECK_IN_ALLOWED, VehicleAvailability::AVAILABLE, VehicleAvailability::BOOKED].include?(va.status)
  end

  def update_arrival_time_for_origin_stop(planned_stop, user)
    fetch_valid_vehicle_inspection_time(challan.try(:vehicle_id), planned_stop, user)
  end

  def fetch_valid_vehicle_inspection_time(v_id, _stop, user)
    sv = SubscribedVehicle.find_by_vehicle_id(v_id)
    return unless sv.present?

    insp_lat, insp_lng = (sv.last_inspected_lat.present? && sv.last_inspected_lng.present?) ? [sv.last_inspected_lat,sv.last_inspected_lng]
                                                                                            : user.try(&:primary_facility).try(&:latlng)
    sv_geo_vector = ShipX::GeoVector.new({:lat => insp_lat.to_f, :lng => insp_lng.to_f})

    if sv.last_inspected_at.present? && sv.last_inspected_at > (Time.now - 1.day) && sv_geo_vector.present? && 
         inspection_location_is_within_limit?(sv_geo_vector, _stop.facility.geo_location, INSPECTION_LOCATION_LIMIT) 
      _stop.record_act_arrival_time(sv.last_inspected_at)
    end
  end

  def inspection_location_is_within_limit?(location1, location2, limit)
    geoarc = ShipX::GeoArc.new(location1, location2)
    geoarc.present? && geoarc.length.present? && geoarc.length.round <= limit
  end

  def unskipped_prev_stop(stop)
    return nil if stop.nil?
    pre_stop = stop.previous_stop(self.id)
    return nil unless pre_stop.present?
    exit_sms, entry_sms = fetch_exit_and_entry_sub_manifests(pre_stop)
    if ([pre_stop.d_weight.to_f, pre_stop.d_chargeable_weight.to_f, pre_stop.d_volume.to_f].sum == 0.0) && exit_sms.blank? && entry_sms.blank?
      unskipped_prev_stop(pre_stop.previous_stop(self.id))
    else
      pre_stop
    end
  end

  def fetch_exit_and_entry_sub_manifests(stop)
    exit_sms  = self.sub_manifests.where(exit_facility_id: stop.facility_id).all
    entry_sms = self.sub_manifests.where(entry_facility_id: stop.facility_id).all
    [exit_sms, entry_sms]
  end

  def recompute_weight_and_volume_for_stop(planned_stop)
    return unless planned_stop.present?

    update_sub_manifest_weight_and_volume(planned_stop)
    set_dispatch_values_using_stops_and_sub_manifests(unskipped_prev_stop(planned_stop), planned_stop)
  end

  def set_dispatch_values_using_stops_and_sub_manifests(pre_stop, curr_stop)
    exit_sms, entry_sms = fetch_exit_and_entry_sub_manifests(curr_stop)

    if curr_stop.sequence == PlannedStop::DESTINATION_STOP_SEQUENCE
      d_weight = d_volume = d_chargeable_weight = 0.0
    elsif pre_stop.present?
      d_weight            = pre_stop.d_weight.to_f + entry_sms.map{|sm| sm.loaded_wt.to_f}.sum - exit_sms.map{|sm| sm.unloaded_wt.to_f}.sum
      d_volume            = pre_stop.d_volume.to_f + entry_sms.map{|sm| sm.loaded_vol.to_f}.sum - exit_sms.map{|sm| sm.unloaded_vol.to_f}.sum
      d_chargeable_weight = pre_stop.d_chargeable_weight.to_f + entry_sms.map{|sm| sm.loaded_ch_wt.to_f}.sum - exit_sms.map{|sm| sm.unloaded_ch_wt.to_f}.sum
    else
      d_weight            = entry_sms.map{|sm| sm.loaded_wt.to_f}.sum
      d_volume            = entry_sms.map{|sm| sm.loaded_vol.to_f}.sum
      d_chargeable_weight = entry_sms.map{|sm| sm.loaded_ch_wt.to_f}.sum
    end

    curr_stop.set_dispatch_weight_volume_and_chargeable_weight(d_weight, d_volume, d_chargeable_weight)
  end

  def update_sub_manifest_weight_and_volume(planned_stop)
    sm_entry_matching_ps     = sub_manifests.select{|sm| sm.entry_planned_stop_id == planned_stop.try(:id)}
    sm_exit_matching_ps      = sub_manifests.select{|sm| sm.exit_planned_stop_id == planned_stop.try(:id)}
    #here this line is giving error
    #here this line is giving error here reference was added in the code wuth the same arguments
    loaded_lrs   = SubManifest.where(id: sm_entry_matching_ps).includes(lrs: [:consignment_invoice, :lr_contents]).references(:lrs, :consignment_invoice, :lr_contents).map(&:lrs).flatten.uniq
    unloaded_lrs = SubManifest.where(id: sm_exit_matching_ps).includes(lrs: [:consignment_invoice, :lr_contents]).references(:lrs, :consignment_invoice, :lr_contents).map(&:lrs).flatten.uniq

    sm_entry_matching_ps.map{|sm| sm.update_attributes(loaded_wt: loaded_lrs.map{|lr| lr.weight.to_f if sm.lr_ids.include?(lr.id)}.compact.sum,
                                                       loaded_vol: loaded_lrs.map{|lr| lr.volume.to_f if sm.lr_ids.include?(lr.id)}.compact.sum,
                                                       loaded_ch_wt: loaded_lrs.map{|lr| lr.chargable_weight.to_f if sm.lr_ids.include?(lr.id)}.compact.sum)}

    sm_exit_matching_ps.map{|sm| sm.update_attributes(unloaded_wt: unloaded_lrs.map{|lr| lr.weight.to_f if sm.lr_ids.include?(lr.id)}.compact.sum,
                                          unloaded_vol: unloaded_lrs.map{|lr| lr.volume.to_f if sm.lr_ids.include?(lr.id)}.compact.sum,
                                          unloaded_ch_wt: unloaded_lrs.map{|lr| lr.chargable_weight.to_f if sm.lr_ids.include?(lr.id)}.compact.sum)}
  end

  def last_mile_lr_service_mismatch
    return unless challan.try(:service_provider).present?
    sp_ps = self.challan.service_provider.provided_service_options.compact.map(&:service_option_id).uniq
    lr_sp = self.lrs.map(&:provided_service_option).compact.map(&:service_option_id).uniq
    unsubcribed_services = (lr_sp - sp_ps)
    if unsubcribed_services.present?
      unsubcribed_service_names = ServiceOption.where(id: unsubcribed_services).map(&:full_name)
      raise ShipxException.new(self.challan.service_provider.name + ' is not subscribed to service:'+ unsubcribed_service_names.join(','), self)
    end
  end

  def circular_static_route?
    @circular_static_route ||= lane.present? && lane.circular_static_route?
  end

  def build_consignment_for_static_route
    return unless allow_lr_creation?
    current_user = User.find_by_id(User.stamper)
    lr = service_provider.lrs.build
    suggested_pickup_point = lane.try(:consider_pickup_points_only_consignor?) ? visible_pickup_points.first : nil
    suggested_drop_point = lane.try(:consider_drop_points_only_consignee?) ? visible_drop_points.last : nil
    lr.consignor_address_id = suggested_pickup_point.try(:id)
    lr.consignor_company_id = suggested_pickup_point.try(:company_id)
    lr.consignee_address_id = suggested_drop_point.try(:id)
    lr.consignee_company_id = suggested_drop_point.try(:company_id)
    lr.payment_mode = Lr::TO_BILL # default should be to bill
    lr
  end

  def pickup_points(full_objects=false)
    manually_added_facility_ids = visible_planned_stops.select(&:manually_added_stop?).map(&:facility_id)
    origin = full_objects ? origin_facility : origin_facility_id
    ([origin] + (lane&.pickup_points(full_objects) || []) + manually_added_facility_ids).compact.uniq
  end

  def drop_points(full_objects=false)
    manually_added_facility_ids = visible_planned_stops.select(&:manually_added_stop?).map(&:facility_id)
    dest = full_objects ? final_destination_facility : final_destination_facility_id
    ([dest] + lane.drop_points(full_objects) + manually_added_facility_ids).compact.uniq
  end

  def pickup_point_list
    @pickup_point_list ||= lane.pickup_point_list
  end

  def drop_point_list
    @drop_point_list ||= lane.drop_point_list
  end

  def needs_secondary_lr
    return @needs_secondary_lr if @needs_secondary_lr
    destination = lane.destination if lane
    #will need a secondary lr if the final part is done by another SP
    @needs_secondary_lr = !is_delivery_to_customer || !destination.is_a?(Facility) || destination.company_id != service_provider_id
  end

  def challans_with_weighting_for(lr)
    return [] unless procurement_request
    Array.new.tap do |challans|
      factor = (weight_in_kgs.to_f > 0) ?  lr.weight_in_kgs / weight_in_kgs : 0.0
      procurement_request.transport_orders.each { |to| challans << [to, factor] if !to.canceled? && to.total_charge.to_f > 0 } if factor > 0
    end
  end

  def pickup_vehicle_number
    vehicle_number.presence || procurement_request.try(:transport_order).try(:pickup_vehicle_number).presence
  end

  alias :vehicle_no :pickup_vehicle_number

  def can_reassign_procurement?
    actionable? && procurement_request.try(:is_booked)
  end

  def procurement_request_booked?
    procurement_request.try(:is_booked) || from_challan.try(:request).try(:is_booked)
  end

  def procurement_response
    procurement_request.try(:booked_response) || from_challan.try(:request).try(:booked_response)
  end

  def secondary_service_provider
    procurement_response.try(:service_provider)
  end

  def secondary_service_provider_name
    secondary_service_provider.try(:name)
  end

  def secondary_service_provider_code
    secondary_service_provider.try(:code)
  end

  def secondary_service_provider_id
    secondary_service_provider.try(:id)
  end

  def challan
    @challan ||= from_challan.presence || procurement_request.try(:transport_order)
  end

  def delivery_challan
    @delivery_challan ||= delivery? ? challan : nil
  end

  # def from_challan
  #   return nil unless from_challan_id.present?
  #   Challan.find_by_id(from_challan_id)
  # end

  def shipx_customer
    @shipx_customer ||= service_provider.try(:shipx_customer)
  end

  def max_weight_in_tonnes
    truck_category.try(:max_weight).to_f
  end

  def max_volume_in_cft
    truck_category.try(:volume_limit).to_f
  end

  def weight_percentage
    (max_weight_in_tonnes > 0.000) ? (added_lrs_total_weight_in_tonnes / max_weight_in_tonnes * 100).round(2) : 0.0
  end

  def lrs_weight_percentage
    (max_weight_in_tonnes > 0.000) ? (total_weight_in_tonnes / max_weight_in_tonnes * 100).round(2) : 0.0
  end

  def volume_percentage
    (max_volume_in_cft > 0.000) ? (added_lrs_total_volume_in_cft / max_volume_in_cft * 100).round(2) : 0.0
  end

  def lrs_volume_percentage
    (max_volume_in_cft > 0.000) ? (total_volume_in_cft / max_volume_in_cft * 100).round(2) : 0.0
  end

  def added_lrs_chargable_weight_utilized_percentage
    (max_weight_in_tonnes > 0.000) ? (added_lrs_total_chargable_weight_in_tonnes / max_weight_in_tonnes * 100).round(2) : 0.0
  end

  def ftl?
    service_option.try(:is_full_load_service?)
  end

  def ptl?
    service_option.try(:is_part_load_service?)
  end

  def update_vehicle_number_for_ftl_lrs(new_vehicle_id, new_truck_category_id=nil)
    new_truck_category_id.present? ? self.lrs.map{|lr| lr.update_attributes!(vehicle_id: new_vehicle_id, truck_category_id: new_truck_category_id) if lr.is_full_load } :
    self.lrs.map{|lr| lr.update_attributes!(vehicle_id: new_vehicle_id) if lr.is_full_load }
  end

  def load_lr(lr, loaded_at_facility, loaded_by_user,loaded_by_mobile = false)
    Manifest.transaction do
      mlr = manifest_lrs.added_or_being_loaded.where(lr_id: lr.try(:id)).last
      mlr.load!(Time.current, loaded_at_facility, loaded_by_user,loaded_by_mobile) if mlr
    end
  end

  def product_details_print_template(current_company = nil)
    'product_details_print'
  end

  def picklist_print_template(current_company = nil)
    'manifest_picklist_print'
  end

  def trip_print_template(current_company=nil)
   'trip_print'
  end

  def form_19_print_template(current_company=nil)
    'form_19_print'
  end

  def eway_bills_details_print_template(current_company=nil)
    'eway_bills_details_print'
  end

  def manifest_print_template(current_company=nil)
   delivery? ? ( pickup? ? 'pickup_and_delivery_manifest_print' : 'delivery_manifest_print') : pickup? ? 'pickup_manifest_print' : 'line_haul_manifest_print'
  end

  def loading_sheet_print_template(current_company=nil)
   delivery? ? ( pickup? ? 'pickup_and_delivery_loading_sheet_print' : 'delivery_loading_sheet_print') : pickup? ? 'pickup_loading_sheet_print' : 'line_haul_loading_sheet_print'
  end

  def unloading_sheet_print_template(current_company=nil)
   delivery? ? 'delivery_unloading_sheet_print' : pickup? ? 'pickup_unloading_sheet_print' : 'line_haul_unloading_sheet_print'
  end

  def unload_summary_print_template(current_company=nil)
   delivery? ? 'delivery_unload_summary_print' : pickup? ? 'pickup_unload_summary_print' : 'line_haul_unload_summary_print'
  end

  def lrs_label_print_template(current_company=nil)
   'lrs_label_print'
  end

  def crossdock_print_template(current_company=nil)
   'manifest_crossdock_print'
  end

  def trip_print_xml
    _challan_proc = Proc.new do |op, rec1|
      op[:builder].tag!('freight-charge', TranstechHelper.notify_price(rec1.freight_charge))
      op[:builder].tag!('total-charge', TranstechHelper.notify_price(rec1.total_charge))
      op[:builder].tag!('other-charge', TranstechHelper.notify_price(rec1.other_charge))
      op[:builder].tag!('service-tax', TranstechHelper.notify_price(rec1.service_tax))
      op[:builder].tag!('total-advance-paid', TranstechHelper.notify_price(rec1.total_advance_paid))
      op[:builder].tag!('advance-hire-amount', TranstechHelper.notify_price(rec1.advance_hire_amount))
      op[:builder].tag!('total-balance-payable', TranstechHelper.notify_price(rec1.total_balance_payable))
    end

    _planned_stops_proc = Proc.new do |op, rec|
      op[:builder].tag!('facility-name', rec.facility&.name)
      op[:builder].tag!('facility-code', rec.facility&.code)
      op[:builder].tag!('facility-short-address', rec.facility&.short_address)
      op[:builder].tag!('facility-phone-number', rec.facility&.phone_number)
      op[:builder].tag!('unload-notes', rec&.unload_notes)
    end

    _proc = Proc.new do |op, rec|
      op[:builder].tag!('lane',lane.try(:name))
      op[:builder].tag!('depature-date',TranstechHelper.notify_date_without_time(last_dispatch_time))
      op[:builder].tag!('depature-time',TranstechHelper.notify_date_only_time(last_dispatch_time))
      op[:builder].tag!('VHC',challan.try(:number))
      op[:builder].tag!('driver-name',challan.try(:driver_name))
      op[:builder].tag!('driver-mobile-number',challan.try(:driver_mobile_number))
      op[:builder].tag!('logo',service_provider.try(:logo))
      op[:builder].tag!('service-provider-name',service_provider.try(:name))
      op[:builder].tag!('service-provider-address-text',service_provider.try(:address_text))
      planned_stops.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_planned_stops_proc])
      challan.to_xml(only: {}, builder: op[:builder], skip_instruct: true, procs:[_challan_proc]) if challan.present?
    end
    methods = [:number, :barcode_url,:secondary_service_provider_name, :seal_number, :pickup_vehicle_number, 
               :dispatch_from_last_facility_name, :reference_number, :status, :cod_amount, :balance_to_pay_amount, :chargable_weight_utilized_percentage, :chargable_weight_in_kgs, :operation_type, :close_notes]
    sub_manifest_methods = [:display_number, :lrs_count, :lrs_total_weight, :lrs_total_items, :status, :origin, :destination]
    to_xml(only:{}, methods: methods, include: {sub_manifests: {only:{}, methods: sub_manifest_methods}}, procs: [_proc], root: 'trip')
  end


  def form_19_print_xml(current_user=nil, print_type=:dispatch, type=:added)
    _lr_content_proc = Proc.new do |op, rec2|
      rec2.additional_ref_with_config.each do |key, values| 
        op[:builder].tag!(key.gsub(/[ ,_\/]/, '-'), values["value"])
      end
      ci = rec2.try(:delivery_order_number).present? ? ConsignmentInvoice.where(lr_id: rec2.try(:lr_id), delivery_order_number: rec2.try(:delivery_order_number)).first : nil
      if ci.present?
        op[:builder].tag!("invoice-date", TranstechHelper.notify_date_without_time(ci.try(:invoice_date)))
        op[:builder].tag!("invoice-number", ci.try(:invoice_number))
        op[:builder].tag!("eway-bill-number", ci.try(:eway_bill_number))
      end
    end

    lr_methods = [:number, :weight, :number_of_packages, :consignor_company_name, :consignor_company_code, :consignor_city, :consignor_pin, :consignor_address_line1,
                  :consignor_address_line2, :consignor_address_line3, :consignor_city, :consignor_pin, :consignor_name, :consignor_phone,
                  :consignor_facility_code, :consignor_facility_name, :consignee_company_name, :consignee_address_line1,
                  :consignee_address_line2, :consignee_address_line3, :consignee_city, :consignee_facility_code, :consignee_facility_name,
                  :consignee_pin, :consignee_name, :consignee_phone, :weight_in_tonnes, :weight_in_kgs, :volumetric_weight,
                  :volumetric_weight_in_kgs, :ref1, :ref2, :invoice_number, :volumetric_weight_in_tonnes, :chargable_weight_in_kgs,
                  :chargable_weight_in_tonnes, :weight_per_cft, :weight_per_cft_from_contract, :cod_amount, :balance_to_pay_amount,
                  :delivery_order_numbers, :original_shipper_name, :serving_facility_code, :is_in_direct_delivery_sub_manifest, :serving_facility_at_origin_name,
                  :serving_facility_at_destination_name, :serving_facility_at_origin_code, :serving_facility_at_destination_code, :display_original_eta_with_time, :total_charge]

    
    lr_content_methods = [:product_name, :units, :unit_type, :units_delivered, :product_id, :length, :width, :height, :actual_product_name, :product_description, :uom, :inventory_reference, :delivery_order_number, :secondary_service_provider]

   _lr_proc = Proc.new do |op, rec|
     delivered_time = rec.events.detect{|e| e.event_type == Event::DELIVERED}.try(:occurred_at)
     reached_dest_time = rec.events.detect{|e| e.event_type == Event::REACHED_DESTINATION}.try(:occurred_at)
     category_codes = CategoryCode.where("category = 'Facility' and  reference_1='SYIR' ").map(&:id)
     consignor_facility_code = rec&.consignor_company&.branches.where('name like ? or code like ?', "%#{ rec&.consignor_address.try(:name)}%", "%#{rec&.consignor_company_name}%").pluck(:facility_category_id)
     consignee_facility_code = rec&.consignee_company&.branches.where('name like ? or code like ?', "%#{ rec&.consignee_address.try(:name)}%", "%#{rec&.consignee_company_name}%").pluck(:facility_category_id)
    if (category_codes.any? { |element| consignor_facility_code.include?(element) || consignee_facility_code.include?(element) }) && delivered_time.present?
      op[:builder].tag!('delivery-date', TranstechHelper.notify_date_without_time(delivered_time))
      op[:builder].tag!('delivery-time', (delivered_time&.strftime("%H:%M:%S")))
      op[:builder].tag!('delivery-date-format', delivered_time&.strftime("%d%m%y"))
      op[:builder].tag!('secondary-service-provider-code',secondary_service_provider.try(:code))
      op[:builder].tag!('vehicle-number',vehicle_number)
      op[:builder].tag!('truck-category-name', truck_category_name)
    end

      if reached_dest_time.present?
        op[:builder].tag!('reached-dest-date', TranstechHelper.notify_date_without_time(reached_dest_time))
        op[:builder].tag!('reached-dest-time', (reached_dest_time&.strftime("%H:%M:%S")))
      end
      origin = rec&.origin_coordinate
      destination = rec&.destination_coordinate
      tc_id = rec&.truck_category_id || rec&.manifests&.first&.truck_category_id || rec&.manifests&.first&.challan&.truck_category_id
      stop_points=[]
      destination_latlng = [destination.try(:lat).try(:to_f), destination.try(:lng).try(:to_f)] 
      origin_latlng = origin.try(:latlng)
      stop_points -= destination_latlng
      company = rec&.service_provider
      distance, trip_details = company&.google_api_distance(origin_latlng, destination_latlng, stop_points)
      op[:builder].tag!('distance-in-kms', distance)
      op[:builder].tag!('lr-inventory-reference', rec&.contents&.first&.inventory_reference)
      op[:builder].tag!('products-count', rec.try(:display_lr_contents)&.count)
      op[:builder].tag!('product-name', rec&.lr_contents&.first&.product&.name)
      op[:builder].tag!('product-description', rec&.lr_contents&.first&.product&.description)
      op[:builder].tag!('product-category', rec&.lr_contents&.first&.product&.product_category&.name)
      op[:builder].tag!('consignor-comp-name', rec&.consignor_address.try(:name))
      op[:builder].tag!('consignor-code', rec&.consignor_address.try(:code))
      op[:builder].tag!('consignor-address1',  "#{rec&.consignor_address_line1} #{rec&.consignor_city}-#{rec&.consignor_pin}, #{rec&.consignor_state}")
      op[:builder].tag!('consignee-comp-name', rec&.consignee_address.try(:name))
      op[:builder].tag!('consignee-code', rec&.consignee_address.try(:code))
      op[:builder].tag!('consignee-address1',  "#{rec&.consignee_address_line1}, #{rec&.consignee_city}-#{rec&.consignee_pin}, #{rec&.consignee_state}")
      rec.display_lr_contents.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: lr_content_methods, procs:[_lr_content_proc])
   end

   _mnf_proc = Proc.new do |op, rec|
      op[:builder].tag!('manifest-dispatch-date',TranstechHelper.notify_date(rec&.events.where(event_type: "DISPATCHED").last&.occurred_at))
      op[:builder].tag!('manifest-date',TranstechHelper.notify_date_without_time(manifest_date))
      op[:builder].tag!('date',TranstechHelper.notify_date(Time.current))
      op[:builder].tag!('date-ts',Time.current&.iso8601)
      op[:builder].tag!('manifest-date-format', manifest_date&.strftime("%d%m%y"))
      op[:builder].tag!('lane',lane.try(:name))
      op[:builder].tag!('VHC',challan.try(:number))
      op[:builder].tag!('VHC-date',TranstechHelper.notify_date(challan.try(:created_at)))
      op[:builder].tag!('driver-name',challan.try(:driver_name))
      op[:builder].tag!('fleet-owner-name',challan.try(:fleet_owner))
      op[:builder].tag!('fleet-owner-contact',challan.try(:fleet_owner_contact))
      op[:builder].tag!('driver-mobile-number',challan.try(:driver_mobile_number))
      op[:builder].tag!('odometer-start',challan.try(:odometer_start))
      op[:builder].tag!('odometer-end',challan.try(:odometer_end))      
      op[:builder].tag!('service-provider-name',service_provider.try(:name))
      op[:builder].tag!('service-provider-code',service_provider.try(:code))
      op[:builder].tag!('service-provider-address-text',service_provider.try(:address_text))
      op[:builder].tag!('is-ecom-out-for-text',is_out_for_pickup?)
      op[:builder].tag!('logo-small',service_provider.try(:logo, :small))
      op[:builder].tag!('logo-thumb',service_provider.try(:logo, :thumb))
      op[:builder].tag!('scheduled-arrival-date',TranstechHelper.notify_date(planned_stops&.find_by_facility_id(current_user&.facility)&.exp_departure_time))
      op[:builder].tag!('actual-arrival-date', TranstechHelper.notify_date_without_time(planned_stops&.find_by_facility_id(current_user&.facility)&.act_arrival_time))
      op[:builder].tag!('actual-arrival-time', (planned_stops&.find_by_facility_id(current_user&.facility)&.act_arrival_time)&.strftime("%H:%M:%S"))
   end

    methods = [:number, :barcode_url, :secondary_service_provider_name, :secondary_service_provider_code, :pickup_vehicle_number, :dispatch_event_status, :dispatch_event_description, :contents_count,
               :reference_number, :cod_amount, :balance_to_pay_amount, :operation_type, :vehicle_number, :truck_category_name]
    to_xml(only:{}, methods: methods, include: {lrs: {only:{}, methods: lr_methods, procs: [_lr_proc]}}, procs: [_mnf_proc], root: 'manifest')
  end



  def sub_manifests_for_user(current_user=nil, type=:entry)
    # f_ids = current_user.try(:facility_ids).to_a + current_user.try(:subscribed_customer_facility_ids).to_a
    f_ids = current_user.try(:all_my_subscribed_facility_ids)
    #f_ids = current_user.try(:primary_and_customer_facilities).map(&:id).presence
    query_column = type == :exit ? 'exit_facility_id in (?)' : 'entry_facility_id in (?)'
    sub_manifests.where(query_column, f_ids).includes(lrs: {provided_service_option: :provided_service})
                                            .references(lrs: {provided_service_option: :provided_service})
  end

  def product_details_print_xml(current_user=nil, print_type=:dispatch, type=:added)

    _lr_content_proc = Proc.new do |op, rec2|
      rec2.additional_ref_with_config.each do |key, values| 
        op[:builder].tag!(key.gsub(/[ ,_\/]/, '-'), values["value"])
      end
      ci = rec2.try(:delivery_order_number).present? ? ConsignmentInvoice.where(lr_id: rec2.try(:lr_id), delivery_order_number: rec2.try(:delivery_order_number)).first : nil
      if ci.present?
        op[:builder].tag!("invoice-date", TranstechHelper.notify_date_without_time(ci.try(:invoice_date)))
        op[:builder].tag!("invoice-number", ci.try(:invoice_number))
        op[:builder].tag!("eway-bill-number", ci.try(:eway_bill_number))
      end
    end

    lr_methods = [:number, :weight, :number_of_packages, :consignor_company_name, :consignor_company_code, :consignor_city, :consignor_pin, :consignor_address_line1,
                  :consignor_address_line2, :consignor_address_line3, :consignor_city, :consignor_pin, :consignor_name, :consignor_phone,
                  :consignor_facility_code, :consignor_facility_name, :consignee_company_name, :consignee_address_line1,
                  :consignee_address_line2, :consignee_address_line3, :consignee_city, :consignee_facility_code, :consignee_facility_name,
                  :consignee_pin, :consignee_name, :consignee_phone, :weight_in_tonnes, :weight_in_kgs, :volumetric_weight,
                  :volumetric_weight_in_kgs, :ref1, :ref2, :invoice_number, :volumetric_weight_in_tonnes, :chargable_weight_in_kgs,
                  :chargable_weight_in_tonnes, :weight_per_cft, :weight_per_cft_from_contract, :cod_amount, :balance_to_pay_amount,
                  :delivery_order_numbers, :original_shipper_name, :serving_facility_code, :is_in_direct_delivery_sub_manifest, :serving_facility_at_origin_name,
                  :serving_facility_at_destination_name, :serving_facility_at_origin_code, :serving_facility_at_destination_code, :display_original_eta, :total_charge]

    
    lr_content_methods = [:product_name, :units, :unit_type, :units_delivered, :product_id, :length, :width, :height, :actual_product_name, :product_description, :uom, :inventory_reference, :delivery_order_number, :secondary_service_provider]

#    _lr_proc = Proc.new do |op, rec|
#      delivered_time = rec.events.detect{|e| e.event_type == Event::DELIVERED}.try(:occurred_at)
#      reached_dest_time = rec.events.detect{|e| e.event_type == Event::REACHED_DESTINATION}.try(:occurred_at)
#      #company = company = Company.where(code: "FESOB").last || company = Company.where(code: "MGTL").last
#      #last_facility_with_category = company&.facilities&.joins(:facility_category).where(category_codes: { name: "FES_RSY" }).order('facilities.created_at DESC').first || company&.facilities&.joins(:facility_category).where(category_codes: { name: "MGTL_RSY" }).order('facilities.created_at DESC').first
#      company_codes = ["FESOB", "MGTL", "DEALER_FESOB", "DEALER_MGTL"]
#      company = Company.where(code: company_codes)
#      consignor_facility = Facility.where(address_line1: rec.consignor_address_line1).last if company.present?
#      consignee_facility = Facility.where(address_line1: rec.consignee_address_line1).last if company.present?
#      consignor_facility_code = consignor_facility&.try(:code)
#      consignee_facility_code = consignee_facility&.try(:code)
#      consignor_facility_code_split = consignor_facility_code.split("_").last
#      consignee_facility_code_split = consignee_facility_code.split("_").last
#      consignor_facility_category = Facility.where(code: consignor_facility_code_split).last.facility_category
#      consignee_facility_category = Facility.where(code: consignee_facility_code_split).last.facility_category
#      if consignor_facility.present? && consignor_facility_code.present? && consignor_facility_category.present?
#        facility_code = consignor_facility_category&.try(:name)
#      elsif consignee_facility.present? && consignee_facility_code.present? && consignee_facility_category.present?
#        facility_code = consignee_facility_category&.try(:name)
#      else
#        facility_code = nil
#      end
#      op[:builder].tag!('logo-small',service_provider.try(:logo, :small))
#      if delivered_time.present? && rec&.try(:state) == "delivered" && %w[FES_RSY MGTL_RSY].include?(facility_code)           # last_facility_with_category.present? && manifest_lrs&.try(:last)&.try(:status) == "delivered"
#        op[:builder].tag!('delivery-date', TranstechHelper.notify_date_without_time(delivered_time))
#        op[:builder].tag!('delivery-time', (delivered_time&.strftime("%H:%M:%S")))
#        op[:builder].tag!('delivery-date-format', delivered_time&.strftime("%d%m%y"))
#        op[:builder].tag!('secondary-service-provider-code',secondary_service_provider.try(:code))
#        op[:builder].tag!('vehicle-number',vehicle_number)
#        op[:builder].tag!('truck-category-name', truck_category_name)
#        #op[:builder].tag!('logo-small',service_provider.try(:logo, :small))
#      else
#        if delivered_time.present? && rec.original_shipper_name != ("FARM EQUIPMENT SECTOR" || "GROMAX AGRI EQUIPMENT LTD" || "DEALER_FESOB" || "DEALER_MGTL")
#          op[:builder].tag!('delivery-date', TranstechHelper.notify_date_without_time(delivered_time))
#          op[:builder].tag!('delivery-time', (delivered_time&.strftime("%H:%M:%S")))
#          op[:builder].tag!('delivery-date-format', delivered_time&.strftime("%d%m%y"))
#          op[:builder].tag!('secondary-service-provider-code',secondary_service_provider.try(:code))
#          op[:builder].tag!('vehicle-number',vehicle_number)
#          op[:builder].tag!('truck-category-name', truck_category_name)
#        end
#      end
#      if reached_dest_time.present? && rec&.try(:state) == "delivered" && %w[FES_RSY MGTL_RSY].include?(facility_code)        # && last_facility_with_category.present? && manifest_lrs&.try(:last)&.try(:status) == "delivered"
#        op[:builder].tag!('reached-dest-date', TranstechHelper.notify_date_without_time(reached_dest_time))
#        op[:builder].tag!('reached-dest-time', (reached_dest_time&.strftime("%H:%M:%S")))
#      else
#        if reached_dest_time.present? && rec.original_shipper_name != ("FARM EQUIPMENT SECTOR" || "GROMAX AGRI EQUIPMENT LTD" || "DEALER_FESOB" || "DEALER_MGTL")
#          op[:builder].tag!('reached-dest-date', TranstechHelper.notify_date_without_time(reached_dest_time))
#          op[:builder].tag!('reached-dest-time', (reached_dest_time&.strftime("%H:%M:%S")))
#        end
#      end
#      op[:builder].tag!('products-count', rec.try(:display_lr_contents)&.count)
#      rec.display_lr_contents.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: lr_content_methods, procs:[_lr_content_proc])
#    end
#    _mnf_proc = Proc.new do |op, rec|
#      op[:builder].tag!('manifest-date',TranstechHelper.notify_date_without_time(manifest_date))
#      op[:builder].tag!('date',TranstechHelper.notify_date(Time.current))
#      op[:builder].tag!('date-ts',Time.current&.iso8601)
#      op[:builder].tag!('manifest-date-format', manifest_date&.strftime("%d%m%y"))
#      op[:builder].tag!('lane',lane.try(:name))
#      op[:builder].tag!('VHC',challan.try(:number))
#      op[:builder].tag!('VHC-date',TranstechHelper.notify_date(challan.try(:created_at)))
#      op[:builder].tag!('driver-name',challan.try(:driver_name))
#      op[:builder].tag!('fleet-owner-name',challan.try(:fleet_owner))
#      op[:builder].tag!('fleet-owner-contact',challan.try(:fleet_owner_contact))
#      op[:builder].tag!('driver-mobile-number',challan.try(:driver_mobile_number))
#      op[:builder].tag!('odometer-start',challan.try(:odometer_start))
#      op[:builder].tag!('odometer-end',challan.try(:odometer_end))
#      op[:builder].tag!('service-provider-name',service_provider.try(:name))
#      op[:builder].tag!('service-provider-code',service_provider.try(:code))
#      op[:builder].tag!('service-provider-address-text',service_provider.try(:address_text))
#      op[:builder].tag!('is-ecom-out-for-text',is_out_for_pickup?)
#      op[:builder].tag!('logo-small',service_provider.try(:logo, :small))
#      op[:builder].tag!('logo-thumb',service_provider.try(:logo, :thumb))
#      op[:builder].tag!('scheduled-arrival-date',TranstechHelper.notify_date(planned_stops&.find_by_facility_id(current_user&.facility)&.exp_departure_time))
#      op[:builder].tag!('actual-arrival-date', TranstechHelper.notify_date_without_time(planned_stops&.find_by_facility_id(current_user&.facility)&.act_arrival_time))
#      op[:builder].tag!('actual-arrival-time', (planned_stops&.find_by_facility_id(current_user&.facility)&.act_arrival_time)&.strftime("%H:%M:%S"))
#    end

   _lr_proc = Proc.new do |op, rec|
     delivered_time = rec.events.detect{|e| e.event_type == Event::DELIVERED}.try(:occurred_at)
     reached_dest_time = rec.events.detect{|e| e.event_type == Event::REACHED_DESTINATION}.try(:occurred_at)
     category_codes = CategoryCode.where("category = 'Facility' and  reference_1='SYIR' ").map(&:id)
     consignor_facility_code = rec&.consignor_company&.branches.where('name like ? or code like ?', "%#{ rec&.consignor_address.try(:name)}%", "%#{rec&.consignor_company_name}%").pluck(:facility_category_id)
     consignee_facility_code = rec&.consignee_company&.branches.where('name like ? or code like ?', "%#{ rec&.consignee_address.try(:name)}%", "%#{rec&.consignee_company_name}%").pluck(:facility_category_id)
    if (category_codes.any? { |element| consignor_facility_code.include?(element) || consignee_facility_code.include?(element) }) && delivered_time.present?
      op[:builder].tag!('delivery-date', TranstechHelper.notify_date_without_time(delivered_time))
      op[:builder].tag!('delivery-time', (delivered_time&.strftime("%H:%M:%S")))
      op[:builder].tag!('delivery-date-format', delivered_time&.strftime("%d%m%y"))
      op[:builder].tag!('secondary-service-provider-code',secondary_service_provider.try(:code))
      op[:builder].tag!('vehicle-number',vehicle_number)
      op[:builder].tag!('truck-category-name', truck_category_name)
    end

     #if delivered_time.present?
       #op[:builder].tag!('delivery-date', TranstechHelper.notify_date_without_time(delivered_time))
       #op[:builder].tag!('delivery-time', (delivered_time&.strftime("%H:%M:%S")))
       #op[:builder].tag!('delivery-date-format', delivered_time&.strftime("%d%m%y"))
     #end
     #if reached_dest_time.present?
       #op[:builder].tag!('reached-dest-date', TranstechHelper.notify_date_without_time(reached_dest_time))
       #op[:builder].tag!('reached-dest-time', (reached_dest_time&.strftime("%H:%M:%S")))
     #end
     if reached_dest_time.present?
       op[:builder].tag!('reached-dest-date', TranstechHelper.notify_date_without_time(reached_dest_time))
      op[:builder].tag!('reached-dest-time', (reached_dest_time&.strftime("%H:%M:%S")))
     end
     op[:builder].tag!('products-count', rec.try(:display_lr_contents)&.count)
     rec.display_lr_contents.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: lr_content_methods, procs:[_lr_content_proc])
   end

   _mnf_proc = Proc.new do |op, rec|
      op[:builder].tag!('manifest-date',TranstechHelper.notify_date_without_time(manifest_date))
      op[:builder].tag!('date',TranstechHelper.notify_date(Time.current))
      op[:builder].tag!('date-ts',Time.current&.iso8601)
      op[:builder].tag!('manifest-date-format', manifest_date&.strftime("%d%m%y"))
      op[:builder].tag!('lane',lane.try(:name))
      op[:builder].tag!('VHC',challan.try(:number))
      op[:builder].tag!('VHC-date',TranstechHelper.notify_date(challan.try(:created_at)))
      op[:builder].tag!('driver-name',challan.try(:driver_name))
      op[:builder].tag!('fleet-owner-name',challan.try(:fleet_owner))
      op[:builder].tag!('fleet-owner-contact',challan.try(:fleet_owner_contact))
      op[:builder].tag!('driver-mobile-number',challan.try(:driver_mobile_number))
      op[:builder].tag!('odometer-start',challan.try(:odometer_start))
      op[:builder].tag!('odometer-end',challan.try(:odometer_end))      
      op[:builder].tag!('service-provider-name',service_provider.try(:name))
      op[:builder].tag!('service-provider-code',service_provider.try(:code))
      op[:builder].tag!('service-provider-address-text',service_provider.try(:address_text))
      op[:builder].tag!('is-ecom-out-for-text',is_out_for_pickup?)
      op[:builder].tag!('logo-small',service_provider.try(:logo, :small))
      op[:builder].tag!('logo-thumb',service_provider.try(:logo, :thumb))
      op[:builder].tag!('scheduled-arrival-date',TranstechHelper.notify_date(planned_stops&.find_by_facility_id(current_user&.facility)&.exp_departure_time))
      op[:builder].tag!('actual-arrival-date', TranstechHelper.notify_date_without_time(planned_stops&.find_by_facility_id(current_user&.facility)&.act_arrival_time))
      op[:builder].tag!('actual-arrival-time', (planned_stops&.find_by_facility_id(current_user&.facility)&.act_arrival_time)&.strftime("%H:%M:%S"))
   end

    methods = [:number, :barcode_url, :secondary_service_provider_name, :secondary_service_provider_code, :pickup_vehicle_number, :dispatch_event_status, :dispatch_event_description, :contents_count,
               :reference_number, :cod_amount, :balance_to_pay_amount, :operation_type, :vehicle_number, :truck_category_name]
    to_xml(only:{}, methods: methods, include: {lrs: {only:{}, methods: lr_methods, procs: [_lr_proc]}}, procs: [_mnf_proc], root: 'manifest')
  end

  def picklist_print_xml(current_user=nil, print_type=:dispatch, type=:added)

    _lr_content_proc = Proc.new do |op, rec2|
      op[:builder].tag!('product-description', rec2.try(:product).try(:display_name) == rec2.try(:product_name) ? rec2.try(:product).try(:description) : rec2.try(:product_name))
      op[:builder].tag!('product-name', rec2.try(:product).try(:name))
      op[:builder].tag!('unit-type', rec2.try(:product).try(:unit_type))
      ci = rec2.try(:delivery_order_number).present? ? ConsignmentInvoice.where(lr_id: rec2.try(:lr_id), delivery_order_number: rec2.try(:delivery_order_number)).first : nil
      if ci.present?
        op[:builder].tag!("invoice-date", TranstechHelper.notify_date_without_time(ci.try(:invoice_date)))
        op[:builder].tag!("invoice-number", ci.try(:invoice_number))
        op[:builder].tag!("eway-bill-number", ci.try(:eway_bill_number))
      end
    end

    _lr_proc = Proc.new do |op, rec1|
      manifest_lr = manifest_lrs.where(lr_id: rec1.id).first
      op[:builder].tag!('is-outbound', rec1.is_outbound_for?(lane))
      op[:builder].tag!('request-number', rec1.request.try(:number))
      op[:builder].tag!('lr-added-at',TranstechHelper.notify_date(manifest_lr.created_at))
      op[:builder].tag!('lr-pickup-stop-sequence', pickup_stop_sequence_for(rec1))
      op[:builder].tag!('lr-delivery-stop-sequence', drop_stop_sequence_for(rec1))
      op[:builder].tag!('lr-distance-travelled-for-pickup', pickup_distance_for(rec1))
      op[:builder].tag!('lr-distance-travelled-for-drop', drop_distance_for(rec1))
      op[:builder].tag!('lr-pickup-expected-at', pickup_expected_for(rec1))
      op[:builder].tag!('lr-drop-expected-at', drop_expected_for(rec1))
      op[:builder].tag!('ready-for-pickup-at', TranstechHelper.notify_date_without_time(rec1.ready_for_pickup_at))
      op[:builder].tag!('lr-arrival-date', TranstechHelper.notify_date_without_time(rec1.arrival_time_at_current_facility))
      op[:builder].tag!('billable-weight', rec1.chargable_weight_in_kgs)
      op[:builder].tag!('unload-location', manifest_lr.try(:sub_manifest).try(:exit_facility).try(:code))
      op[:builder].tag!('freight-charge', rec1.freight_charge)
      op[:builder].tag!('service-tax', rec1.service_tax)
      op[:builder].tag!('payment-mode', rec1.payment_mode)
      op[:builder].tag!('is-pickup-from-door', rec1.is_pickup_from_door)
      op[:builder].tag!('is-drop-to-door', rec1.is_drop_to_door)
      op[:builder].tag!('units-unloaded', manifest_lr&.units_unloaded)
      op[:builder].tag!('units-damaged', manifest_lr&.units_damaged)
      op[:builder].tag!('unloaded-time', TranstechHelper.notify_date(manifest_lr&.unloaded_at))
      op[:builder].tag!('units-short', manifest_lr&.units_short)
      op[:builder].tag!('unloaded-user-name', manifest_lr&.unloaded_by&.name)
      rec1.display_lr_contents.each do |content|
        content.to_xml(only: {}, methods: [:units, :inventory_reference, :delivery_order_number], builder: op[:builder], skip_instruct: true, procs:[_lr_content_proc])
      end
    end

    lr_methods = [:number, :weight, :number_of_packages, :consignor_company_name, :consignor_company_code, :consignor_city, :consignor_pin, :consignor_address_line1,
                  :consignor_address_line2, :consignor_address_line3, :consignor_city, :consignor_pin, :consignor_name, :consignor_phone,
                  :consignor_facility_code, :consignor_facility_name, :consignee_company_name, :consignee_address_line1,
                  :consignee_address_line2, :consignee_address_line3, :consignee_city, :consignee_facility_code, :consignee_facility_name,
                  :consignee_pin, :consignee_name, :consignee_phone, :weight_in_tonnes, :weight_in_kgs, :volumetric_weight,
                  :volumetric_weight_in_kgs, :ref1, :ref2, :invoice_number, :volumetric_weight_in_tonnes, :chargable_weight_in_kgs,
                  :chargable_weight_in_tonnes, :weight_per_cft, :weight_per_cft_from_contract, :cod_amount, :balance_to_pay_amount,
                  :delivery_order_numbers, :original_shipper_name, :serving_facility_code, :is_in_direct_delivery_sub_manifest, :serving_facility_at_origin_name,
                  :serving_facility_at_destination_name, :serving_facility_at_origin_code, :serving_facility_at_destination_code, :display_original_eta, :total_charge]

    _sub_mnf_proc = Proc.new do |op, rec|
       lr_list = type == :added ? rec.added_lrs : type == :unloaded ? rec.unloaded_lrs : rec.lrs
       sorted_lrs_print(lr_list, print_type).each do |lr|
        op[:builder].tag!('request-number', lr.try(:request).try(:number))
        lr.to_xml(only: {}, methods: lr_methods, builder: op[:builder], skip_instruct: true, procs:[_lr_proc])
      end
    end
    
    sub_manifest_methods = [:display_number, :lrs_count, :lrs_total_weight, :lrs_total_chargable_weight, :lrs_total_volumetric_weight, 
                            :lrs_total_items, :origin, :origin_code, :destination, :destination_code, :is_delivery_sub_manifest, 
                            :unloaded_lrs_count, :unloaded_lrs_total_weight, :unloaded_lrs_total_chargable_weight, :unloaded_lrs_total_volumetric_weight, :unloaded_lrs_total_items, :unloaded_lrs_total_chargable_weight_in_kgs]
    sub_manifest_type = print_type == :unload ? :exit : :entry

    _mnf_proc = Proc.new do |op, rec|
      op[:builder].tag!('manifest-date',TranstechHelper.notify_date_without_time(manifest_date))
      op[:builder].tag!('date',TranstechHelper.notify_date(Time.current))
      op[:builder].tag!('date-ts',Time.current&.iso8601)
      op[:builder].tag!('lane',lane.try(:name))
      op[:builder].tag!('VHC',challan.try(:number))
      op[:builder].tag!('VHC-date',TranstechHelper.notify_date(challan.try(:created_at)))
      op[:builder].tag!('driver-name',challan.try(:driver_name))
      op[:builder].tag!('fleet-owner-name',challan.try(:fleet_owner))
      op[:builder].tag!('fleet-owner-contact',challan.try(:fleet_owner_contact))
      op[:builder].tag!('driver-mobile-number',challan.try(:driver_mobile_number))
      op[:builder].tag!('odometer-start',challan.try(:odometer_start))
      op[:builder].tag!('odometer-end',challan.try(:odometer_end))      
      op[:builder].tag!('service-provider-name',service_provider.try(:name))
      op[:builder].tag!('service-provider-address-text',service_provider.try(:address_text))
      op[:builder].tag!('is-ecom-out-for-text',is_out_for_pickup?)
      op[:builder].tag!('logo-small',service_provider.try(:logo, :small))
      op[:builder].tag!('logo-thumb',service_provider.try(:logo, :thumb))
      op[:builder].tag!('vehicle-max-weight', challan&.vehicle&.truck_category&.max_weight.to_f)
      op[:builder].tag!('scheduled-arrival-date',TranstechHelper.notify_date(planned_stops&.find_by_facility_id(current_user&.facility)&.exp_departure_time))
      op[:builder].tag!('actual-arrival-date',TranstechHelper.notify_date(planned_stops&.find_by_facility_id(current_user.facility)&.act_arrival_time))
      op[:builder].tag!('delay-reason',planned_stops&.find_by_facility_id(current_user&.facility)&.arrival_delay_reason_text)
      op[:builder].tag!('procurement-type', procurement_type.try(:humanize))
      op[:builder].tag!('unload-notes',planned_stops&.find_by_facility_id(current_user&.facility)&.unload_notes)
      last_vehicle_inspection_response&.check_list_details.to_xml(builder: op[:builder], skip_instruct: true, only: {},  root: 'check_list_entries') if last_vehicle_inspection_response.present?
      sub_manifests_for_user(current_user, sub_manifest_type).to_xml(builder: op[:builder], skip_instruct: true, only:{}, methods: sub_manifest_methods, procs:[_sub_mnf_proc])
    end

    methods = [:number, :barcode_url, :secondary_service_provider_name, :pickup_vehicle_number, :dispatch_event_status, :dispatch_event_description, :contents_count,
               :reference_number, :cod_amount, :balance_to_pay_amount, :operation_type]
    to_xml(only:{}, methods: methods, procs: [_mnf_proc], root: 'manifest')
  end

  def manifest_print_xml(current_user=nil, print_type=:dispatch, type=:added)

    _lr_content_proc = Proc.new do |op, rec2|
      op[:builder].tag!('product-description', rec2.try(:product).try(:display_name) == rec2.try(:product_name) ? rec2.try(:product).try(:description) : rec2.try(:product_name))
      op[:builder].tag!('product-name', rec2.try(:product).try(:name))
      op[:builder].tag!('unit-type', rec2.try(:product).try(:unit_type))
    end

    _lr_proc = Proc.new do |op, rec1|
      manifest_lr = manifest_lrs.where(lr_id: rec1.id).first
      op[:builder].tag!('is-outbound', rec1.is_outbound_for?(lane))
      op[:builder].tag!('request-number', rec1.request.try(:number))
      op[:builder].tag!('lr-added-at',TranstechHelper.notify_date(manifest_lr.created_at))
      op[:builder].tag!('lr-pickup-stop-sequence', pickup_stop_sequence_for(rec1))
      op[:builder].tag!('lr-delivery-stop-sequence', drop_stop_sequence_for(rec1))
      op[:builder].tag!('lr-distance-travelled-for-pickup', pickup_distance_for(rec1))
      op[:builder].tag!('lr-distance-travelled-for-drop', drop_distance_for(rec1))
      op[:builder].tag!('lr-pickup-expected-at', pickup_expected_for(rec1))
      op[:builder].tag!('lr-drop-expected-at', drop_expected_for(rec1))
      op[:builder].tag!('ready-for-pickup-at', TranstechHelper.notify_date_without_time(rec1.ready_for_pickup_at))
      op[:builder].tag!('lr-arrival-date', TranstechHelper.notify_date_without_time(rec1.arrival_time_at_current_facility))
      op[:builder].tag!('billable-weight', rec1.chargable_weight_in_kgs)
      op[:builder].tag!('unload-location', manifest_lr.try(:sub_manifest).try(:exit_facility).try(:code))
      op[:builder].tag!('freight-charge', rec1.freight_charge)
      op[:builder].tag!('service-tax', rec1.service_tax)
      op[:builder].tag!('payment-mode', rec1.payment_mode)
      op[:builder].tag!('is-pickup-from-door', rec1.is_pickup_from_door)
      op[:builder].tag!('is-drop-to-door', rec1.is_drop_to_door)
      op[:builder].tag!('units-unloaded', manifest_lr&.units_unloaded)
      op[:builder].tag!('units-damaged', manifest_lr&.units_damaged)
      op[:builder].tag!('unloaded-time', TranstechHelper.notify_date(manifest_lr&.unloaded_at))
      op[:builder].tag!('units-short', manifest_lr&.units_short)
      op[:builder].tag!('unloaded-user-name', manifest_lr&.unloaded_by&.name)
      rec1.display_lr_contents.each do |content|
        content.to_xml(only: {}, methods: [:units, :inventory_reference], builder: op[:builder], skip_instruct: true, procs:[_lr_content_proc])
      end
    end

    lr_methods = [:number, :weight, :number_of_packages, :consignor_company_name, :consignor_city, :consignor_pin, :consignor_address_line1,
                  :consignor_address_line2, :consignor_address_line3, :consignor_city, :consignor_pin, :consignor_name, :consignor_phone,
                  :consignor_facility_code, :consignor_facility_name, :consignee_company_name, :consignee_address_line1,
                  :consignee_address_line2, :consignee_address_line3, :consignee_city, :consignee_facility_code, :consignee_facility_name,
                  :consignee_pin, :consignee_name, :consignee_phone, :weight_in_tonnes, :weight_in_kgs, :volumetric_weight,
                  :volumetric_weight_in_kgs, :ref1, :ref2, :invoice_number, :volumetric_weight_in_tonnes, :chargable_weight_in_kgs,
                  :chargable_weight_in_tonnes, :weight_per_cft, :weight_per_cft_from_contract, :cod_amount, :balance_to_pay_amount,
                  :delivery_order_numbers, :original_shipper_name, :serving_facility_code, :is_in_direct_delivery_sub_manifest, :serving_facility_at_origin_name,
                  :serving_facility_at_destination_name, :serving_facility_at_origin_code, :serving_facility_at_destination_code, :display_original_eta, :total_charge]

    _sub_mnf_proc = Proc.new do |op, rec|
       lr_list = type == :added ? rec.added_lrs : type == :unloaded ? rec.unloaded_lrs : rec.lrs
       sorted_lrs_print(lr_list, print_type).each do |lr|
        op[:builder].tag!('request-number', lr.try(:request).try(:number))
        lr.to_xml(only: {}, methods: lr_methods, builder: op[:builder], skip_instruct: true, procs:[_lr_proc])
      end
    end

    sub_manifest_methods = [:display_number, :lrs_count, :lrs_total_weight, :lrs_total_chargable_weight, :lrs_total_volumetric_weight, 
                            :lrs_total_items, :origin, :origin_code, :destination, :destination_code, :is_delivery_sub_manifest, 
                            :unloaded_lrs_count, :unloaded_lrs_total_weight, :unloaded_lrs_total_chargable_weight, :unloaded_lrs_total_volumetric_weight, :unloaded_lrs_total_items, :unloaded_lrs_total_chargable_weight_in_kgs]
    sub_manifest_type = print_type == :unload ? :exit : :entry

    _mnf_proc = Proc.new do |op, rec|
      op[:builder].tag!('manifest-date',TranstechHelper.notify_date_without_time(manifest_date))
      op[:builder].tag!('date',TranstechHelper.notify_date(Time.current))
      op[:builder].tag!('date-ts',Time.current&.iso8601)
      op[:builder].tag!('lane',lane.try(:name))
      op[:builder].tag!('VHC',challan.try(:number))
      op[:builder].tag!('VHC-date',TranstechHelper.notify_date(challan.try(:created_at)))
      op[:builder].tag!('driver-name',challan.try(:driver_name))
      op[:builder].tag!('fleet-owner-name',challan.try(:fleet_owner))
      op[:builder].tag!('fleet-owner-contact',challan.try(:fleet_owner_contact))
      op[:builder].tag!('driver-mobile-number',challan.try(:driver_mobile_number))
      op[:builder].tag!('odometer-start',challan.try(:odometer_start))
      op[:builder].tag!('odometer-end',challan.try(:odometer_end))      
      op[:builder].tag!('service-provider-name',service_provider.try(:name))
      op[:builder].tag!('service-provider-address-text',service_provider.try(:address_text))
      op[:builder].tag!('is-ecom-out-for-text',is_out_for_pickup?)
      op[:builder].tag!('logo-small',service_provider.try(:logo, :small))
      op[:builder].tag!('logo-thumb',service_provider.try(:logo, :thumb))
      op[:builder].tag!('vehicle-max-weight', challan&.vehicle&.truck_category&.max_weight.to_f)
      op[:builder].tag!('scheduled-arrival-date',TranstechHelper.notify_date(planned_stops&.find_by_facility_id(current_user&.facility)&.exp_departure_time))
      op[:builder].tag!('actual-arrival-date',TranstechHelper.notify_date(planned_stops&.find_by_facility_id(current_user.facility)&.act_arrival_time))
      op[:builder].tag!('delay-reason',planned_stops&.find_by_facility_id(current_user&.facility)&.arrival_delay_reason_text)
      op[:builder].tag!('procurement-type', procurement_type.try(:humanize))
      op[:builder].tag!('unload-notes',planned_stops&.find_by_facility_id(current_user&.facility)&.unload_notes)
      last_vehicle_inspection_response&.check_list_details.to_xml(builder: op[:builder], skip_instruct: true, only: {},  root: 'check_list_entries') if last_vehicle_inspection_response.present?
      sub_manifests_for_user(current_user, sub_manifest_type).to_xml(builder: op[:builder], skip_instruct: true, only:{}, methods: sub_manifest_methods, procs:[_sub_mnf_proc])
    end

    methods = [:number, :barcode_url, :secondary_service_provider_name, :pickup_vehicle_number, :dispatch_event_status, :dispatch_event_description, :contents_count,
               :reference_number, :cod_amount, :balance_to_pay_amount, :operation_type, :close_notes]
    to_xml(only:{}, methods: methods, procs: [_mnf_proc], root: 'manifest')
  end

  def eway_bills_details_print_xml(current_user=nil, print_type=:dispatch, type=:added)

    lr_methods = [:number, :consignee_city,:consignee_pin, :consignee_state]
    ci_methods = [:invoice_number, :eway_bill_number, :invoice_value]
    _sub_mnf_proc = Proc.new do |op, rec|
       lr_list = type == :added ? rec.added_lrs : rec.lrs
       sorted_lrs_print(lr_list, print_type).each do |lr|
        lr.master_lr.consignment_invoice.each do |ci|
          _ci_proc = Proc.new do |op, rec|
            op[:builder].tag!('invoice-date',TranstechHelper.notify_date_without_time(ci.try(:invoice_date)))
            op[:builder].tag!('eway-bill-expiry-date',TranstechHelper.notify_date_without_time(ci.try(:eway_bill_expiry_date)))
            op[:builder].tag!('part-b-status', ci.part_b_status )
            op[:builder].tag!('ewaybill-status', ci.eway_bill_status.to_s.gsub(/^required_/,"").try(:humanize) )          
          ci.to_xml(only: {}, methods: ci_methods, builder: op[:builder], skip_instruct: true)
          end
        lr.to_xml(only: {}, methods: lr_methods, builder: op[:builder], skip_instruct: true, procs:[_ci_proc])
        end
      end
    end

    sub_manifest_methods = [:display_number, :lrs_count, :lrs_total_weight, :lrs_total_items, :origin, :origin_code, :destination, :destination_code]
    
    sub_manifest_type = print_type == :unload ? :exit : :entry

    eway_klass = service_provider.eway_bill_integration_impl
    transporter_gstin_from_integration = eway_klass.present? && eway_klass.respond_to?(:location_params) ? eway_klass.location_params(origin_facility.state).try(:[], :gstin) : nil
    eway_bill_count = lrs.map(&:master_lr).map(&:consignment_invoice).flatten.compact.map(&:eway_bill_number).compact.reject { |e| e.empty? }.count

    _mnf_proc = Proc.new do |op, rec|
      op[:builder].tag!('manifest-date',TranstechHelper.notify_date_without_time(manifest_date))
      op[:builder].tag!('date',TranstechHelper.notify_date(Time.current))
      op[:builder].tag!('lane',lane.try(:name))
      op[:builder].tag!('transporter-gstin', transporter_gstin_from_integration)
      op[:builder].tag!('eway-bill-count', eway_bill_count)
      sub_manifests_for_user(current_user, sub_manifest_type).to_xml(builder: op[:builder], skip_instruct: true, only:{}, methods: sub_manifest_methods, procs:[_sub_mnf_proc])
    end

    methods = [:number, :barcode_url, :secondary_service_provider_name, :pickup_vehicle_number]
    to_xml(only:{}, methods: methods, procs: [_mnf_proc], root: 'manifest')
  end

  def lrs_print_groups
    added_lrs_group = Hash.new { |h, k| h[k] = [] }
    unloaded_lrs_group = Hash.new { |h, k| h[k] = [] }
    manifest_lrs.each do |mlr|
      added_lrs_group[mlr.sub_manifest_number] << mlr.lr if mlr.added? || mlr.being_loaded? || mlr.loaded?
      unloaded_lrs_group[mlr.sub_manifest_number] << mlr.lr if mlr.unloaded? || mlr.being_unloaded?
    end
    [added_lrs_group, unloaded_lrs_group, sub_manifests]
  end

  def generate_barcode
    TranstechHelper.generate_barcode(barcode_base_name, number)
  end

  def barcode_url
    TranstechHelper.barcode_url(barcode_base_name)
  end

  def pickup?
    lane.try(:is_pickup_lane?)
  end

  def line_haul?
    lane.try(:is_line_haul_lane?)
  end

  def delivery?
    lane.try(:is_delivery_lane?)
  end

  def feeder?
    lane.try(:is_feeder_lane?)
  end

  def non_feeder_line_haul?
    line_haul? && !feeder?
  end

  def line_haul_or_feeder?
    line_haul? || feeder?
  end

  def outsourced_delivery?
    lane.try(:is_outsourced_delivery_lane).present?
  end

  def is_out_for_pickup?
    return @is_out_for_pickup if @is_out_for_pickup.present?
    @is_out_for_pickup = pickup? && !lane.try(:operate_from_pickup_location)
  end

  def last_dispatch_event
    dispatch_events.sort_by(&:occurred_at).last
  end

  def first_dispatch_event
    @first_dispatch_event ||= dispatch_events.first
  end

  alias :dispatch_event :first_dispatch_event

  def dispatch_event_status
     last_dispatch_event.present? ? last_dispatch_event.event_type.try(:titleize) : nil
  end

  def dispatch_event_description
    last_dispatch_event.present? ? last_dispatch_event.description : nil
  end

  def dispatch_time
    dispatch_event.present? ? dispatch_event.occurred_at : nil
  end

  def last_dispatch_time
    last_dispatch_event.try(:occurred_at)
  end

  def dispatch_from_last_facility_name
    last_dispatch_event.try(:event_location_facility).try(:name)
  end

  def dispatch_from_last_facility_id
    last_dispatch_event.try(:event_location_facility).try(:id)
  end

  def dispatched_from?(facility_id)
    dispatch_event_for(facility_id).present?
  end

  def dispatch_event_for(facility_id)
    dispatch_events.detect { |e| e.event_location_facility_id == facility_id }
  end

  def can_be_confirm?
     show_disptach = !is_full_load ? challan.present? ? true : false : false
    !is_confirmed? && first_dispatch_date.blank? && (show_disptach || pickup_vehicle_number)
  end

  def can_be_dispatched?(sp_facility_ids=[])
    return false if requires_outsourced_delivery_lr? && can_enter_lr_number_manualy? && lrs.detect { |mlr| mlr.secondary_transport_order.blank? }.present?
    (provided_service_option.try(:is_self_pickup?) ||
      (!is_full_load && lrs.count > 0 && lrs.detect { |lr| !lr.outsourced? }.blank?) ||
      ((!is_full_load || pickup_vehicle_number || vehicle_order_check) && challan.present?)) &&
    (can_dispatch_from_city? ||
      dispatch_pending_facilities(sp_facility_ids).present?)
  end

  def vehicle_order_check
    challan.is_a?(VehicleOrder) && challan.secondary_transport_orders.present?
  end

  def can_be_unloaded?(sp_facility_ids=[])
    return false unless dispatched?
    unload_facilities = unload_pending_facilities(sp_facility_ids)

    unload_facilities.present? &&
      unloadable_manifest_lrs_count_at(unload_facilities) > 0
  end

  def can_be_closed?(sp_facility_ids=[])
    return false unless sp_facility_ids.present? &&
          sp_facility_ids.include?(final_destination_facility_id)

    dispatched? &&
      not_attempted_active_manifest_lrs.count.zero? &&
      (!line_haul? || line_haul_can_be_closed?(sp_facility_ids))
  end

  def can_be_close_trip?
    not_attempted_active_manifest_lrs.count.zero?
  end

  def line_haul_can_be_closed?(sp_facility_ids=[])
    return false unless visible_planned_stops.size == 1

    last_stop = visible_planned_stops.last

    !last_stop.dispatch_pending? &&
      last_stop.unload_pending? &&
      sp_facility_ids.include?(last_stop.service_provider_facility_id)
  end

  def can_print_product_details?(user)
    user.has_privilege?(:can_print_product_details) && manifest_lrs&.size > 0
    #user.has_privilege?(:can_print_product_details) && manifest_lrs&.size == 1
  end

  def can_print_pickup_list?(user)
    active? && active_manifest_lrs.size > 0 && sub_manifests_for_user(user).present?
  end

  def can_print_trip?(user)
    dispatch_event.present?
  end

  def can_from_19_trip?(user)
    dispatch_event.present? && service_option.try(:service).try(:name).in?("TRI_P-CONV_OY")
  end

  def can_print_manifest?(user)
    lrs.size > 0 && sub_manifests_for_user(user).present?
  end

  def can_print_loading_sheet?(user)
    active? && active_manifest_lrs.size > 0 && sub_manifests_for_user(user).present?
  end

  def can_print_unloading_sheet?(user)
    active? && active_manifest_lrs.size > 0 && sub_manifests_for_user(user, :exit).present?
  end

  def can_print_unload_summary?(user)
    unloaded_manifest_lrs.size > 0  && sub_manifests_for_user(user, :exit).present?
  end

  def can_print_crossdock_print?(user)
    active? && active_manifest_lrs.size > 0 && sub_manifests_for_user(user).present? && line_haul?
  end

  def can_print_lrs_label_print?(user)
    active? && active_manifest_lrs.size > 0 && sub_manifests_for_user(user).present?
  end

  def can_print_eway_bills_details_print?(user)
    lrs.size > 0 && sub_manifests_for_user(user).present?
  end

  def annotate?
    line_haul? && added_lrs.detect { |lr| lr.current_eta.present? && lr.current_eta <= Date.current.end_of_day }.present?
  end

  def fetch_manifest_lr_and_package_by_label(label)
    lr = Lr.fetch_by_package_label(label, service_provider_id)
    manifest_lr = manifest_lrs.find_by_lr_id(lr.id) if lr.present?
    manifest_lr = manifest_lrs.find_by_lr_id(lr.parent_lr_id) if manifest_lr.blank? && lr.respond_to?(:parent_lr_id) && lr.parent_lr_id.present?
    manifest_package = ManifestPackage.find_by_manifest_lr_id_and_label(manifest_lr.id, label) if manifest_lr.present?
    [manifest_lr, manifest_package]
  end


  def update_loaded_and_unloaded_by_mobile
    manifest_lrs.each do |mlr|
      mpkg = mlr.manifest_packages.first
      if mpkg.try(:loading_facility_id).present?
        mlr.loaded_by_mobile = true
      end
      if mpkg.try(:unloading_facility_id).present?
        mlr.unloaded_by_mobile = true
      end
      mlr.save if mlr.changes.present?
    end
  end

  def fetch_manifest_lr_and_package_by_label_1(label, mps)
    lr = Lr.fetch_by_package_label(label, service_provider_id)
    manifest_lr = manifest_lrs.find_by_lr_id(lr.id) if lr.present?
    manifest_package = mps.select{|a| (a.manifest_lr_id == manifest_lr.id) && (a.label == label)}.first if manifest_lr.present?
    [manifest_lr, manifest_package]
  end


  def package_loaded?(label)
    manifest_lr, manifest_package = fetch_manifest_lr_and_package_by_label(label)
    manifest_package.present? && manifest_package.loaded_at.present? && (!manifest_package.unloaded_at.present? || (manifest_package.loaded_at > manifest_package.unloaded_at))
  end

  def package_unloaded?(label)
    manifest_lr, manifest_package = fetch_manifest_lr_and_package_by_label(label)
    manifest_package.present? && manifest_package.unloaded_at.present? && 
    (!(manifest_package.unloaded_at.present? && manifest_package.loaded_at.present?) || (manifest_package.unloaded_at > manifest_package.loaded_at))
  end

  def load_all_packages(lr,user,loaded_by_mobile=false, create_event=true)
    Manifest.transaction do
      labels = lr.package_labels
      mlr = manifest_lrs.find_by_lr_id(lr.id)
      return if mlr.blank?
      facility = mlr.sub_manifest.entry_facility.presence || origin_facility
      if labels.blank?
        mlr.update_loading_status_by_packages!(facility, user, loaded_by_mobile, create_event)
      else
        manifest_packages = mlr.manifest_packages
        if manifest_packages.blank?
          mlr.with_lock do
            sql = "INSERT INTO manifest_packages (`label`, `manifest_lr_id`, `loaded_at`, `loader_id`, `loading_facility_id`, `created_at`, `updated_at`) VALUES "

            sql_values = []
            labels.map(&:first).each do |label|
              sql_values << "('#{label}', #{mlr.id}, '#{Time.now.strftime("%Y-%m-%d %H:%M:%S")}', #{user.id}, #{facility.try(:id)}, '#{Time.now.strftime("%Y-%m-%d %H:%M:%S")}', '#{Time.now.strftime("%Y-%m-%d %H:%M:%S")}')"
            end

            sql += sql_values.join(", ")
            ActiveRecord::Base.connection.insert_sql(sql)
            mlr.update_loading_status_by_packages!(facility, user,loaded_by_mobile, create_event)
          end
        else
          labels.each do |label, item_id, reference|
            manifest_package = manifest_packages.detect { |mp| mp.label == label }
            if manifest_package.nil? || manifest_package.loaded_at.blank? || manifest_package.loader_id.blank?
              load_package(label, facility, user, loaded_by_mobile, create_event, mlr)
            end
          end
        end
      end
    end
  end

  def unload_all_packages(lr, user, loaded_by_mobile=false, create_event=true)
    Manifest.transaction do
      labels = lr.package_labels
      mlr = manifest_lrs.find_by_lr_id(lr.id)
      return if mlr.blank?
      facility = mlr.sub_manifest.exit_facility
      if labels.blank? && mlr.package_unload_complete? # zero package manifest lrs
          mlr.update_unloading_status_by_package!(facility, user, loaded_by_mobile, create_event)
      else
        manifest_packages = mlr.manifest_packages
        if manifest_packages.blank?
          sql = "INSERT INTO manifest_packages (`label`, `manifest_lr_id`, `created_at`, `updated_at`) VALUES "
          sql_values = []
          labels.map(&:first).each do |label|
            sql_values << "('#{label}', #{mlr.id}, '#{Time.now.strftime("%Y-%m-%d %H:%M:%S")}', '#{Time.now.strftime("%Y-%m-%d %H:%M:%S")}')"
          end
          sql += sql_values.join(", ")
          ActiveRecord::Base.connection.insert_sql(sql)
        end
        mlr.reload
        manifest_packages = mlr.manifest_packages
        labels.each do |label, item_id, reference|
          manifest_package = manifest_packages.detect { |mp| mp.label == label }
          if manifest_package.nil? || manifest_package.unloaded_at.blank? || manifest_package.unloader_id.blank?
            unload_package(label, facility, user, loaded_by_mobile, create_event, mlr)
          end
        end
      end
    end
  end

  def load_package(label, facility, user,loaded_by_mobile=false, create_event=true, manifest_lr=nil)
    if manifest_lr.present?
      manifest_package = manifest_lr.manifest_packages.where(label: label).last
    else
      manifest_lr, manifest_package = fetch_manifest_lr_and_package_by_label(label)
    end
    return unless manifest_lr.present?
    Manifest.transaction do
      manifest_lr.with_lock do
        if manifest_package.blank? && manifest_lr.present?
          label = manifest_lr.lr&.display_package_items&.detect{|l|l.label.to_s.downcase == label.to_s.downcase}.try(:label)
          manifest_package ||= ManifestPackage.create!(manifest_lr_id: manifest_lr.id, label: label)
        end
        if manifest_package.present?
          manifest_package.update_attributes!(loaded_at: Time.current, loader_id: user.id, loading_facility_id: facility.try(:id))
          manifest_lr.update_loading_status_by_packages!(facility, user,loaded_by_mobile, create_event)
        end
      end
    end
    manifest_package
  end

  def load_package_1(label, facility, user, m_pkgs)
    manifest_lr, manifest_package = fetch_manifest_lr_and_package_by_label_1(label, m_pkgs)
    Manifest.transaction do
      manifest_package ||= ManifestPackage.create!(manifest_lr_id: manifest_lr.id, label: label) if manifest_lr.present?
      if manifest_package.present?
        manifest_package.update_attributes!(loaded_at: Time.current, loader_id: user.id, loading_facility_id: facility.try(:id))
        # manifest_lr.update_loading_status_by_packages!(facility, user)
      end
    end
    manifest_package
  end

  def unload_package(label, facility, user,unloaded_by_mobile=false, create_event=true, manifest_lr=nil)
    if manifest_lr.present?
      manifest_package = manifest_lr.manifest_packages.where(label: label).last
    else
      manifest_lr, manifest_package = fetch_manifest_lr_and_package_by_label(label)
    end
    return unless manifest_lr.present?
    Manifest.transaction do
      manifest_lr.with_lock do
        if manifest_package.blank? && manifest_lr.present?
          label = manifest_lr.lr&.display_package_items&.detect{|l|l.label.to_s.downcase == label.to_s.downcase}.try(:label)
          manifest_package ||= ManifestPackage.create!(manifest_lr_id: manifest_lr.id, label: label)
        end
        if manifest_package.present?
          manifest_package.update_attributes!(unloaded_at: Time.current, unloader_id: user.id, unloading_facility_id: facility.try(:id))
          manifest_package.destroy if manifest_lr.sub_manifest.entry_facility_id == manifest_package.unloading_facility_id
          manifest_lr.update_unloading_status_by_package!(facility, user, unloaded_by_mobile, create_event)
        end
      end
    end
    update_attributes!(is_scan_complete: true) if self&.deps_incidents.present? && manifest_lrs.map(&:reload).all?(&:unloaded?)
    close!(Time.current,nil,facility.try(:id)) if self.reload.manifest_lrs.map(&:status).uniq == ['unloaded'] && auto_close_on_unload?(facility.try(:id))
    manifest_package
  end

  def unload_package_1(label, facility, user, m_pkgs)
    manifest_lr, manifest_package = fetch_manifest_lr_and_package_by_label_1(label, m_pkgs)
    return nil if manifest_lr.blank?
    Manifest.transaction do
      if manifest_package.present? && 
            (manifest_lr.sub_manifest.try(:entry_facility_id) == facility.try(:id) || manifest_package.loading_facility_id == facility.try(:id))
        manifest_package.destroy
      elsif manifest_package.present?
        manifest_package.update_attributes!(unloaded_at: Time.current, unloader_id: user.id, unloading_facility_id: facility.try(:id))
      else
        manifest_package = ManifestPackage.create!(manifest_lr_id: manifest_lr.id, label: label, unloaded_at: Time.current, unloader_id: user.id, unloading_facility_id: facility.try(:id))
      end
    end
    manifest_package
  end

  def fits_in?(truck_category)
    truck_category.max_weight >= added_lrs_total_weight_in_tonnes && (truck_category.max_volume.to_f.zero? || truck_category.max_volume >= total_volume_in_cft)
  end

  def allow_lr_creation?
    !completed? && !closed? && !lane&.vehicle_request_only? && (is_generic_trip? || !lane.try(:consider_pickup_points_only_consignor?) || visible_pickup_points.present?) && !(is_confirmed? && first_dispatch_date.blank?)
  end

  def visible_pickup_points_list
    @visible_pickup_points_list ||= visible_pickup_points.map { |f| [f.full_name, f.id, {"data-company_id" => f.company_id}] }.selectify('Origin')
  end

  def visible_drop_points_list
    @visible_drop_points_list ||= visible_drop_points.map { |f| [f.full_name, f.id, {"data-company_id" => f.company_id}] }.selectify('Destination')
  end

  def visible_pickup_points
    !closed? && pickup_points.present? &&
        planned_stops.where(facility_id: pickup_points, visible: true).sort_by(&:sequence).delete_if{|ps| lane.origin_radius? && ps.origin? }.map(&:facility).uniq || []
  end

  def visible_drop_points
    !closed? && drop_points.present? &&
        planned_stops.where(facility_id: drop_points, visible: true).sort_by(&:sequence).delete_if{|ps| lane.destination_radius? && ps.destination? }.map(&:facility).uniq || []
  end

  def unload_facility_list(sp_facility_ids=[])
    facility_list = Facility.where(id: unload_pending_facilities(sp_facility_ids)).map do |f|
      ps = fetch_valid_planned_stop(f)
      [f.name, f.id, {"data-curr_arr_time" => (ps.try(:curr_arrival_time).presence || 0) + ps.try(:tolerance_time, schedule_code).to_i.minutes}]
    end
    if facility_list.blank? && active_manifest_lrs.blank?
      fac = final_destination_facility.presence || origin_facility.presence
      facility_list << [fac.name, fac.id]
    end
    facility_list.selectify('Facility')
  end

  def skippable?
    skippable_stops.present?
  end

  def skip_stop(facility_id, skipped_already = false)
    return if skipped_already
    skippable_stop          = skippable_stops.detect { |stop| stop.facility_id == facility_id }
    skippable_manifest_stop = skippable_manifest_stops.detect  { |stop| stop.facility_id == facility_id }
    if skippable_stop.present? && (manifest_stops.blank? || skippable_manifest_stop.present?)
      skippable_stop.skip
      skippable_manifest_stop.update_attributes(is_skipped: true) if skippable_manifest_stop.present?
    end
  end

  def event_validations(event)
    return [] if event.blank?
    Array.new.tap do |msgs|
      if event.event_type == Event::SKIP_MANIFEST_STOP
        if skippable_stops.blank?
          msgs.push("Skip cannot be recorded for this trip")
        elsif event.event_location_facility_id.blank?
          msgs.push("Skip location should be selected")
        end
      end
    end
  end

  def can_be_force_unloaded?(current_user)
    active? && dispatched? && current_user.has_privilege?(:can_force_unload_trip)
  end

  def can_be_force_loaded?(current_user)
    active? && current_user.has_privilege?(:can_force_load_consignment_or_packages_to_trip)
  end

  def can_be_force_undo_loaded?(current_user, lr)
    return false unless active? && current_user.has_privilege?(:can_force_undo_loaded_consignment_or_packages_to_trip)
    _mlr = manifest_lrs.detect{|mlr| mlr.lr_id == lr.id &&  [ManifestLr::STATUS_LOADED, ManifestLr::STATUS_BEING_LOADED].include?(mlr.status) }
    return false if _mlr.blank?
    return true unless dispatched?
    _facility_id = dispatch_pending_facilities(current_user.facility_ids).first
    _mlr.loaded_at_facility_id.present? ? _mlr.loaded_at_facility_id == _facility_id : _mlr.manifest_packages.to_a.detect{|mp| mp.loading_facility_id == _facility_id}.present?
  end

  def can_be_force_unload_consignment_from_trip?(current_user)
    active? && current_user.has_privilege?(:can_force_unload_consignment_from_trip) && can_be_unloaded?(current_user.facility_ids)
  end

  def unloadable_trip_lrs(current_user)
    manifest_lrs.select{|mlr| !mlr.unloaded?  && current_user.facility_ids.include?(mlr.exit_facility_id)}
  end

 def can_override_destination_facility(current_user, sp_facility_ids=[])
    return false unless line_haul? && active? && dispatched?
    return false unless current_user.has_privilege?(:can_override_destination_facility)

    stops = visible_planned_stops - [destination_stop]
    unload_facilities = stops.map(&:facility)
    unload_facilities = current_user.facilities & unload_facilities if unload_facilities.present? && !current_user.has_privilege?(:search_consignment_across_facilities)

    unload_facilities.present? && active_manifest_lrs.size > 0
  end

  def force_unload!(unloaded_at_facility, user=nil, unload_time=Time.now, unload_delay_reason_id=nil, unload_notes=nil, close_notes=nil)
    return unless unloaded_at_facility.present?
    raise ShipxException.new("Trip not dispatched", self) unless dispatched?
    raise ShipxException.new("Delay Reason is mandatory", self) if is_unload_delay_reason_required?(unloaded_at_facility, unload_time, unload_delay_reason_id)
    active_manifest_lrs.count == 0 ? close!(unload_time,nil,unloaded_at_facility.try(:id),false,false,true,close_notes) :
        unload_lrs(added_lrs, unloaded_at_facility, user, force=true, lrs_with_discrepancy={}, unload_time, lrs_delivery_with_exception={}, false,false, nil, false, true, unload_notes, close_notes)
  end

  def complete_trip!(unloaded_at_facility, user=nil)
    return unless unloaded_at_facility.present?
    remove_attempted_lrs if is_out_for_pickup?
    manifest_lrs.each{ |mlr| mlr.delete if !mlr.lr.is_pickup_recorded && mlr.lr.unconfirmed? }
    update_attributes!(status: COMPLETED)
    create_trip_complete_event
    # active_manifest_lrs.count == 0 ? close!(Time.current,nil,unloaded_at_facility.try(:id), complete=true) :
    #   unload_lrs(added_lrs, unloaded_at_facility, user, force=true, lrs_with_discrepancy={}, Time.current, {}, false, false, nil, complete=true)
  end

  def number_of_consignments_to_deliver
    # added_lrs.count
    # Keeping nil for backward compatability.
    active_manifest_lrs.where(purpose: [ManifestLr::PURPOSE_FLAG_DELIVERY, ManifestLr::PURPOSE_FLAG_PICKUP_AND_DELIVERY, nil]).count
  end

  def number_of_packages_to_deliver
    added_lrs.includes(:outsourced_from_lr).map(&:number_of_pieces).map(&:to_i).sum
  end

  def number_of_consignments_to_pickup
    active_manifest_lrs.where(purpose: ManifestLr::PURPOSE_FLAG_PICKUP).count
  end

  def description
    lane.try(:name)
  end

  def selectable_event_types
    if closed?
      EventMasterRecord.selectable_by_type('Manifest').select {|e| [Event::VEHICLE_LEFT, Event::GENERAL, Event::OPERATIONAL].include?(e.name) }
    else
      EventMasterRecord.selectable_by_type('Manifest').reject { |e| e.name == Event::SKIP_MANIFEST_STOP && (closed? || !skippable?) || (e.name == Event::VEHICLE_HALTED && !dispatched?)}
    end
  end

  def recompute_consignor_and_consignee_address
    Rails.logger.info("inside recompute_consignor_and_consignee_address")
    origin_id,destination_id = self.try(:determine_origin_and_destination)
    Rails.logger.info("recompute_consignor_and_consignee_address origin_id #{origin_id} destination_id #{destination_id}")
    if origin_id.present? && destination_id.present?
      challan.update_consignor_and_consignee_address(origin_id,destination_id) if challan.present?
      trip_order.update_consignor_and_consignee_address(origin_id,destination_id) if trip_order.present?
    end
  end

  def create_lastmile_transport_orders(event_attrs={})
    return unless outsourced_delivery? && secondary_service_provider.present?
    Manifest.transaction do
      #facility_id = event_attrs[:event_location_facility_id].presence || origin_facility_id
      user_id = event_attrs[:creator_id].presence || updater_id.presence || creator_id
      dispatch_time = event_attrs[:occurred_at].presence || Time.current
      lrs.each do |lr|
        facility_id = nil
        next if (lr.is_closed && !lr.delivered?) || lr.is_full_load? # We dont have capability to create a challan as lastmile. So skip for ftl
        lr.create_lastmile_transport_order!(user_id, facility_id, secondary_service_provider, dispatch_time)
      end
      challan.try(:mark_as_not_rated!)
      update_attributes!(billing_for: LR)
      # procurement_request.try(:destroy)
      xapian_mark_needs_index
    end
  end

  def change_billing(attrs)
    Manifest.shipx_transaction do
      change_billing!(attrs)
    end
  end

  def change_billing!(attrs)
  Manifest.transaction do
  raise ShipxException.new("charges already exists.", self) if force == false && challan.total_charge.to_f > 0.0
  raise ShipxException.new("Unable to change billing level.", self) unless can_switch_billing_level?
    if attrs[:billing_for] == CHALLAN
       lrs.map(&:secondary_transport_order).compact.select(&:automatic_charge_computation_required?).map(&:mark_as_not_rated!)
       challan.mark_as_rated
       self.update_attributes!(billing_for: CHALLAN)
      _description = "Billing changed to challan level"
    elsif attrs[:billing_for] == LR
       challan.mark_as_not_rated!
       lrs.map(&:secondary_transport_order).compact.reject(&:automatic_charge_computation_required?).map(&:mark_as_rated!)
       self.update_attributes!(billing_for: LR)
      _description = "Billing changed to Lr level"
    end
    create_general_event({description: _description, creator_id: updater_id })
   end
  end

  def can_switch_billing_level?
    outsourced_delivery? && lrs.map(&:secondary_transport_order).compact.present? &&
      challan.present? && challan.attached_vehicle_order_id.blank? &&
        challan.invoice.try(:editable?) && lrs.map(&:invoice).reject(&:editable?).blank?
  end

  def delivery_assigned?
    delivery_user_id.present?
  end

  def delivery_assign!(user_id)
    return false unless user_id.present?
    return delivery_user_id == user_id if delivery_user_id.present?
    Manifest.transaction do
      update_attributes!(delivery_user_id: user_id)
      true
    end
  end

  def can_be_delivered_by?(user_id)
    (delivery_user_id.blank? || delivery_user_id == user_id) ? true : false
  end

  def sub_manifest_number(lr)
    mlr = lr.manifest_lr_for(id) if lr.present?
    sm = sub_manifests.select { |_sm| _sm.id == mlr.sub_manifest_id }.first if mlr.present? && mlr.sub_manifest_id.present?
    sm.present? ? "#{number.to_s}-#{sm.number}" : ""
  end

  def entry_facility_id_for(lr_id)
    return unless lr_id.present?
    manifest_lrs.where(lr_id: lr_id).map { |mlr| mlr.sub_manifest.try(:entry_facility_id) }.first
  end

  def exit_facility_map
    return @exit_facility_map unless @exit_facility_map.nil?
    @exit_facility_map = {}
    manifest_lrs.preload(sub_manifest: :exit_facility).map {|mlr| @exit_facility_map[mlr.lr_id] = mlr.sub_manifest&.get_exit_facility }
    @exit_facility_map
  end

  def lr_exit_facility(lr_id)
    lr_id.presence && exit_facility_map[lr_id]
  end

  def invalid_lr_present?
    !first_step_vendor_charge_is_valid? || self.lrs.detect{|lr| lr.first_step_common_errors.present? }.present? || !is_vendor_contracts_exists_for_lr_services?
  end

  def draft_consignments_present?
    !lane.try(:operate_from_pickup_location) && self.lrs.select{|lr| lr.is_draft? }.present? && !lrs.reject(&:is_draft?).detect{|lr| lr.first_step_common_errors.present? }.present?
  end

  def vehicle_is_on_hold?
    return false unless challan.present?
    return false unless challan.vehicle.present?
    challan.vehicle.subscribed_vehicle_for(challan.try(:shipper)).try(:holds).present?
  end

  def gate_check_in_not_recorded?
    v = challan.try(:vehicle)
    va = v.try(:vehicle_availability)
    return false unless v.present?
    return true  unless va.present?

    curr_stop = visible_planned_stops.where("dispatch_pending = ? OR unload_pending = ?", true, true).sort_by(&:sequence).first
    (va.available_at_facility_id.try(:to_i) != curr_stop.try(:facility_id) && va.available_at_facility_id.try(:to_i) != curr_stop.try(:service_provider_facility_id)) ||
    ![VehicleAvailability::GATE_CHECK_IN_ALLOWED, VehicleAvailability::AVAILABLE, VehicleAvailability::BOOKED].include?(va.status)
  end

  def gate_check_in_required?(current_user)
    curr_stop = visible_planned_stops.where("dispatch_pending = ? OR unload_pending = ?", true, true).sort_by(&:sequence).first
    [curr_stop.try(:facility_id), curr_stop.try(:service_provider_facility_id)].include?(current_user.facility_id) && current_user.primary_facility.try(:manual_gate_check_in_mandatory?)
  end

  def first_step_trip_errors(user = nil)
    if !first_step_vendor_charge_is_valid?
       "Buy side Charge is Blank"
    elsif !is_vendor_contracts_exists_for_lr_services?
       "Vendor contracts does not exists for all lr services"
    elsif vehicle_is_on_hold?
        "Vehicle is on Hold."
    elsif user.present? && check_gate_check_out_is_pending(user.facility_id)
        "Gate Check Out pending in #{vehicle_available_at_facility_name}."
    elsif user.present? && gate_check_in_required?(user) && gate_check_in_not_recorded?
        "Gate Check In Not Recorded."
    elsif includes_expired_eway_bills?
      "Trip includes Expired EWay Bills"
    elsif holds.present?
      "Trip is on Hold."
    elsif challan&.holds.present?
      "Challan is on Hold."
    else
      lr_level_error = self.lrs.map{|lr| lr.first_step_common_errors }
      lr_level_error << ", "+ lr_level_error.join(",") if lr_level_error.present?
      lr_level_error
    end
  end

  def includes_expired_eway_bills?
    lrs.detect{|_lr| _lr.includes_expired_eway_bills? }.present?
  end

  def first_step_common_errors(lr)
    _errors = lr.first_step_common_errors
    _errors << 'Buy side Charge is Blank' unless first_step_vendor_charge_is_valid?(lr)
    _errors
  end

  def first_step_vendor_charge_is_valid?(lr=nil)
    return true if dispatched?
    return true if challan.present? && challan&.foc?
    return true unless first_step_vendor_rate_validation_require?
    if !is_full_load || requires_outsourced_delivery_lr?
      (lr.present? ? [lr] : lrs).detect{|lr| !first_step_vendor_charge_for_ptl_trip_lr_is_valid?(lr)}.blank? #|| validate_buy_side_rate
    else
      _challan = challan.is_a?(VehicleOrder) ? challan.secondary_transport_orders.last : challan
      _challan.try(:first_step_rated?) || _challan.try(:attached_vehicle_order_id).present?
    end
  end

  def validate_buy_side_rate(lr=nil)
    (lr.present? ? [lr] : lrs).map(&:secondary_transport_order).compact.select(&:automatic_charge_computation_required?).select{|sc| !sc.contract_id.present?}.blank?
  end

  def is_vendor_contracts_exists_for_lr_services?
    return true unless first_step_vendor_rate_validation_require?
    return true unless challan.present? && challan.service_provider.present? && requires_outsourced_delivery_lr?
      _lr_pso_ids = lrs.map(&:provided_service_option_id).uniq
      _lr_so_ids = ProvidedServiceOption.where(id: _lr_pso_ids).pluck(:service_option_id)
      _sp_psos = challan.service_provider.provided_service_options.where(service_option_id: _lr_so_ids).all
      _sp_contracts_by_pso = challan.service_provider.customer_contracts.where(customer_id: service_provider_id).where(status: "CREATED").where("start_date <= ? and end_date >= ?",Date.current,Date.current).group(:provided_service_option_id).count
      _sp_psos.size == _lr_pso_ids.size &&
          _sp_psos.detect { |_pso| _sp_contracts_by_pso[_pso.rateable_provided_service_option_id].blank? }.blank?
  end

  def first_step_vendor_rate_validation_require?
    return lane.shipper.try(:shipment_should_have_vendor_rate?) if lane&.shipper.present?
    return true if service_provider.shipment_should_have_vendor_rate?
    Shipper.where(id: shipper_ids, shipment_should_have_vendor_rate: true).present?
  end

  def pickup_expected_at
    @pickup_expected_at ||= origin_stop.try(:exp_departure_time).presence || dispatch_time
  end

  def eta_by_schedule
    @eta_by_schedule ||= destination_stop.try(:exp_arrival_time)
  end

  def original_eta
    return @original_eta if @original_eta.present?
    @original_eta = eta_by_schedule.present? ? eta_by_schedule : challan.try(:original_eta)
  end

  def current_eta
    return @current_eta if @current_eta.present?
    @current_eta ||= challan.try(:current_eta).presence || eta_by_schedule
  end

  def update_eta_for_active_lrs(attrs)
    Manifest.shipx_transaction do
      eta_modified_event_master_record_id = Lr.eta_modified_event_master_record_id
      f = Facility.find_by_id(attrs[:event_location_facility_id])
      eta_location = "#{f.try(:city)}, #{f.try(:state)}"
      delay = attrs[:delay_measure] == "Days" ? attrs[:eta_delay].to_i.days : attrs[:eta_delay].to_i.hours
      self.added_lrs.each do |lr|
        next if lr.current_eta.blank?
        old_eta = lr.current_eta
        new_eta = old_eta + delay
        lr.update_attributes!(current_eta: new_eta)

        notes = "[ETA modified from #{Request.formatted_date2(old_eta, true)} to #{Request.formatted_date2(new_eta, true)}] through Trip# #{self.number}"
        notes += " (#{attrs[:notes]})" if attrs[:notes].present?
        lr.events.create!(event_master_record_id: eta_modified_event_master_record_id,
                          location_type: 'city',
        description: notes,
        event_location_facility_id: attrs[:event_location_facility_id],
        event_location: eta_location)
      end
    end
  end

  def get_time_data_for(stop, type)
    stop.respond_to?(:"#{type}") && stop.try(:"#{type}") || nil
  end

  def fetch_arrival_delay_text(stop, planned_stop)
    stop.respond_to?(:arrival_delay_reason_text) ? stop.arrival_delay_reason_text : planned_stop.try(:arrival_delay_reason_text)
  end

  def fetch_dock_delay_text(stop, planned_stop)
    stop.respond_to?(:dock_delay_reason_text) ? stop.dock_delay_reason_text : planned_stop.try(:dock_delay_reason_text)
  end

  def fetch_departure_delay_text(stop, planned_stop)
    stop.respond_to?(:departure_delay_reason_text) ? stop.departure_delay_reason_text : planned_stop.try(:departure_delay_reason_text)
  end

  def fetch_ps_for_hash(stop, planned_stop)
    stop.is_a?(PlannedStop) ? stop : planned_stop
  end

  def tracking_stops(multi_location=false)
    Array.new.tap do |stops|
      prev_location, prev_eta = nil, nil
      tracking_pickup_coordinates(multi_location).each do |origin|
        origin_stop, origin_coordinate, origin_planned_stop = origin[:stop], origin[:coordinate], origin[:planned_stop]
        add_way_points(stops, prev_location, origin_coordinate, prev_eta)
        origin = tracking_data(origin_stop, origin_coordinate, nil, pickup_expected_at)
        stops.push(location_id: origin[:location_id], location_db_id: origin[:location_db_id], eta: origin[:departure_time],
                   planned_arrival_date: origin[:arrival_time], planned_departure_date: origin[:departure_time],
                   city: origin[:city], state: origin[:state], pin: origin[:pin],
                   stop_type: TransportOrder::ORIGIN_STOP, coordinate: origin[:coordinate], geo_fence_radius: origin[:geo_fence_radius],
                   exp_arrival_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "exp_arrival_time"),
                   curr_arrival_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "curr_arrival_time"), 
                   act_arrival_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "act_arrival_time"),
                   act_gate_in_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "act_gate_in_time"),
                   exp_dock_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "exp_dock_time"),
                   curr_dock_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "curr_dock_time"),
                   act_dock_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "act_dock_time"),
                   act_dock_out_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "act_dock_out_time"),
                   act_gate_out_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "act_gate_out_time"),
                   exp_departure_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "exp_departure_time"),
                   curr_departure_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "curr_departure_time"),
                   act_departure_time: get_time_data_for(fetch_ps_for_hash(origin_stop, origin_planned_stop), "act_departure_time"),
                   arr_delay_reason: fetch_arrival_delay_text(origin_stop, origin_planned_stop),
                   dock_delay_reason: fetch_dock_delay_text(origin_stop, origin_planned_stop),
                   dept_delay_reason: fetch_departure_delay_text(origin_stop, origin_planned_stop)
                  )
        prev_location, prev_eta = origin[:coordinate], origin[:departure_time]
      end

      intransit_stops.reject(&:is_skipped?).each do |intransit_stop|
        add_way_points(stops, prev_location, intransit_stop.facility, prev_eta)
        intransit = tracking_data(intransit_stop, nil, nil, nil)
        stops.push(location_id: intransit[:location_id], location_db_id: intransit[:location_db_id], eta: intransit[:arrival_time],
                   planned_arrival_date: intransit[:arrival_time], planned_departure_date: intransit[:departure_time],
                   city: intransit[:city], state: intransit[:state], pin: intransit[:pin],
                   stop_type: TransportOrder::INTRANSIT_STOP, coordinate: intransit[:coordinate], geo_fence_radius: intransit[:geo_fence_radius],
                   exp_arrival_time: get_time_data_for(intransit_stop, "exp_arrival_time"),
                   curr_arrival_time: get_time_data_for(intransit_stop, "curr_arrival_time"),
                   act_arrival_time: get_time_data_for(intransit_stop, "act_arrival_time"),
                   act_gate_in_time: get_time_data_for(intransit_stop, "act_gate_in_time"),
                   exp_dock_time: get_time_data_for(intransit_stop, "exp_dock_time"),
                   curr_dock_time: get_time_data_for(intransit_stop, "curr_dock_time"),
                   act_dock_time: get_time_data_for(intransit_stop, "act_dock_time"),
                   act_dock_out_time: get_time_data_for(intransit_stop, "act_dock_out_time"),
                   act_gate_out_time: get_time_data_for(intransit_stop, "act_gate_out_time"),
                   exp_departure_time: get_time_data_for(intransit_stop, "exp_departure_time"),
                   curr_departure_time: get_time_data_for(intransit_stop, "curr_departure_time"),
                   act_departure_time: get_time_data_for(intransit_stop, "act_departure_time"),
                   arr_delay_reason: fetch_arrival_delay_text(intransit_stop, nil),
                   dock_delay_reason: fetch_dock_delay_text(intransit_stop, nil),
                   dept_delay_reason: fetch_departure_delay_text(intransit_stop, nil)
                  )
        prev_location, prev_eta = intransit[:coordinate], intransit[:departure_time]
      end

      tracking_drop_coordinates(multi_location).each do |destination|
        destination_stop, destination_coordinate, destination_planned_stop = destination[:stop], destination[:coordinate], destination[:planned_stop]
        add_way_points(stops, prev_location, destination_coordinate, prev_eta)
        destination = tracking_data(destination_stop, destination_coordinate, original_eta, nil)
        stops.push(location_id: destination[:location_id], location_db_id: destination[:location_db_id], eta: destination[:arrival_time],
                   planned_arrival_date: destination[:arrival_time], planned_departure_date: destination[:departure_time],
                   city: destination[:city], state: destination[:state], pin: destination[:pin],
                   stop_type: TransportOrder::DESTINATION_STOP, coordinate: destination[:coordinate], 
                   geo_fence_radius: destination[:geo_fence_radius],
                   exp_arrival_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "exp_arrival_time"),
                   curr_arrival_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "curr_arrival_time"),
                   act_arrival_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "act_arrival_time"),
                   act_gate_in_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "act_gate_in_time"),
                   exp_dock_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "exp_dock_time"),
                   curr_dock_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "curr_dock_time"),
                   act_dock_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "act_dock_time"),
                   act_dock_out_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "act_dock_out_time"),
                   act_gate_out_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "act_gate_out_time"),
                   exp_departure_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "exp_departure_time"),
                   curr_departure_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "curr_departure_time"),
                   act_departure_time: get_time_data_for(fetch_ps_for_hash(destination_stop, destination_planned_stop), "act_departure_time"),
                   arr_delay_reason: fetch_arrival_delay_text(destination_stop, destination_planned_stop),
                   dock_delay_reason: fetch_dock_delay_text(destination_stop, destination_planned_stop),
                   dept_delay_reason: fetch_departure_delay_text(destination_stop, destination_planned_stop)
                  )
        prev_location, prev_eta = destination[:coordinate], destination[:departure_time]
      end
    end
  end

  def tracking_pickup_coordinates(multi_location=false)
    coordinates = origin = []
    if manifest_stops.blank? || line_haul?
      origin    = [{stop: origin_stop, coordinate: origin_coordinate}]
      return origin unless pickup? && added_lrs.present? && multi_location.present?
      coordinates = added_lrs_sorted_by_pickup.map(&:origin_coordinate)
      coordinates.delete(origin.first.try(:[], :coordinate))
      return (origin + coordinates.compact.uniq.map{|c| {stop: nil, coordinate: c}})
    else
      origin = [{stop: predefined_pick_stop, coordinate: predefined_pick_stop.try(:facility).try(:coordinate), 
                 planned_stop: origin_stop}]
      return origin unless !lane&.vehicle_request_only? && multi_location.present?

      coordinates = manifest_stops.sort_by(&:stop_sequence).select(&:pickup?).map{|ms| {stop: ms, coordinate: ms.try(:coordinate)} if ms.try(:coordinate).try(:latlng) != origin.first.try(:[], :coordinate).try(:latlng)}.compact
      return (origin + coordinates.compact.uniq)
    end    
  end

  def tracking_drop_coordinates(multi_location=false)
    coordinates = destination = []
    if manifest_stops.blank? || line_haul?
      destination    = [{stop: destination_stop, coordinate: destination_coordinate}]
      return destination unless delivery? && added_lrs.present? && multi_location.present?
      coordinates = added_lrs_sorted_by_drop.map(&:destination_coordinate).compact
      coordinates.delete(destination.first.try(:[], :coordinate)) if needs_unload_at_destination?
      coordinates = coordinates.compact.uniq.map{|c| {stop: nil, coordinate: c}}
      coordinates += destination if needs_unload_at_destination?
      return coordinates
    else
      destination = [{stop: predefined_drop_stop, coordinate: predefined_drop_stop.try(:facility).try(:coordinate),
                      planned_stop: destination_stop}]
      return destination unless !lane&.vehicle_request_only? && multi_location.present?
      if needs_unload_at_destination?
        coordinates = manifest_stops.sort_by(&:stop_sequence).select(&:drop?).map{|ms| {stop: ms, coordinate: ms.try(:coordinate)} if ms.try(:coordinate).try(:latlng) != destination.first.try(:[], :coordinate).try(:latlng)}.compact
        coordinates += destination
        return coordinates
      else
        coordinates = manifest_stops.sort_by(&:stop_sequence).select(&:drop?).map{|ms| {stop: ms, coordinate: ms.try(:coordinate)}}.compact
        return coordinates
      end
    end
  end

  def confirm_draft_request_creation(provided_service_option,truck_category_id,company)
    origin_input = "#{origin_facility.city}, #{origin_facility.state}"
    req = Quote.new(:service_option_id=> provided_service_option&.service_option_id,
                      :origin_input=> origin_input,
                      :truck_category_id => truck_category_id,
                      :number_of_trucks_required => 1,
                      :ready_for_pickup_at       => Time.now,
                      :requester_id=> company.id
                      )

  end

  def needs_unload_at_destination?
    return false unless lane
    line_haul? || (pickup? && !delivery?) || lane.single_drop? || lane.circular_route?
  end

  def confirm_before_dispatch(user=nil)
    Manifest.transaction do
      if lane.trip_level_billing?
        TripOrder.transfer_lrs_charges_to_trip_order!(self, Time.now, TransportOrder::CREATED)
      else
        @manifest.lrs.each do |lr|
          Rails.logger.info "[3.3.1] Processing LR #{lr.number} (id: #{lr.id})"
          if lr.contract_id.blank? && lr.automatic_charge_computation_required?
            lr.compute_rate_and_save
            Rails.logger.info "[3.3.1.1] LR #{lr.id} rate computed successfully in #{(Time.current - start_time).round(2)}s"
          end
        end
      end
      if can_record_google_api_distance? && SidekiqWorker.is_worker_active?(GoogleApiTripDistanceWorker)
        Rails.logger.info("Manifest---confirm_before_dispatch---GoogleApiTripDistanceWorker---")
        GoogleApiTripDistanceWorker.perform_in(20.seconds, self.id, true, true)
      elsif can_record_google_api_distance?
        Rails.logger.info("Manifest---confirm_before_dispatch---DelayedJob---")
        self.send_later(:google_api_trip_distance, true, true)
      end
      # event_attrs = {created_id: user.try(:id), occurred_at: Time.current}
      if outsourced_delivery? && secondary_service_provider.present?
        if SidekiqWorker.is_worker_active?(HandleOutsourcedDeliveryWorker)
          Rails.logger.info("Manifest---confirm_before_dispatch---HandleOutsourcedDeliveryWorker---")
          HandleOutsourcedDeliveryWorker.perform_async(self.id, self.class.name, { created_id: user.try(:id), occurred_at: Time.current })
        else
          Rails.logger.info("Manifest---confirm_before_dispatch---DelayedJob---")
          self.send_later(:handle_outsourced_delivery, {created_id: user.try(:id), occurred_at: Time.current})
        end

      end
      auto_generate_manifest_stops if auto_generate_manifest_stops?
      challan.try(:process_attached_vehicle) unless challan.try(:delivered?) || challan.is_a?(Lr)
      self.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::CONFIRMED).try(:id),
                          :event_location => user.try(:facility).try(:name),
                          :occurred_at => Time.current,
                          :description => "Confirmed the Trip to Dispatch"
                          )
      self.is_confirmed = true
      save!
    end
  end

  def un_confirm_before_dispatch(user=nil)
    raise ShipxException.new("Invoice is submitted for TripOrder, cannot Un-Confirm to Dispatch", self) if trip_order.try(:invoice).try(:uneditable?)
    Manifest.transaction do
      Rails.logger.info "Logger 1  => Challan unconfirm"
      if challan.try(:attached_vehicle_id).present?
        _lrs = challan.try(:parent_lrs).to_a.flatten.compact.uniq.select(&:attached_vehicle_id)
        _lrs.each do |lr| 
          lr.update_attributes(attached_vehicle_id: nil, attached_vehicle_order_id: nil)
          lr.automatic_charge_computation_required!
        end
      end
      Rails.logger.info "Logger 2  => Outsourced delivery unconfirm"
      if outsourced_delivery? && secondary_service_provider.present?
        self.lrs.each do |lr|
          lr.remove_last_mile_child_lr!
        end
      end
      Rails.logger.info "Logger 3  => Trip Order unconfirm #{self.inspect}"
      if trip_order.present?
        self.trip_order.destroy
        self.trip_order_id = nil
        lrs.reject(&:automatic_charge_computation_required?).each(&:automatic_charge_computation_required!)
      end
      self.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::UNCONFIRMED).try(:id),
                          :event_location => user.try(:facility).try(:name),
                          :occurred_at => Time.current,
                          :description => "Un-Confirmed the Trip before Dispatch"
                          )
      self.is_confirmed = false
      lrs.each(&:delete_and_recompute_charges) if lane&.company_group_id.present?
      save!
    end
  end

  def dispatch!(dispatch_attributes={})
    Manifest.transaction do
      _lrs = added_lrs.select { |lr| !lr.delivered? && !lr.canceled? && lr.confirmed? }
      if procurement_type != "Material Indent"
        _lrs.each do |lr|
          is_out_for_pickup? ? lr.record_out_for_pickup_event(dispatch_attributes) : 
                               lr.dispatch!(dispatch_attributes, create_event=true, manifest_id=self.id)
        end
      end
      TripOrder.transfer_lrs_charges_to_trip_order!(self, dispatch_attributes[:occurred_at]) if lane.trip_level_billing? && parent_trip_id.blank?
      self.trip_order.update_attributes(state: TransportOrder::DISPATCHED) if self.trip_order.present? && self.trip_order.state == TransportOrder::CREATED
      if can_record_google_api_distance?
        if SidekiqWorker.is_worker_active?(GoogleApiTripDistanceWorker)
          Rails.logger.info("Manifest---dispatch!---GoogleApiTripDistanceWorker---")
          GoogleApiTripDistanceWorker.perform_in(20.seconds, self.id)
        else
          Rails.logger.info("Manifest---dispatch!---DelayedJob---")
          self.send_later(:google_api_trip_distance)
        end        
      end
      auto_generate_manifest_stops if auto_generate_manifest_stops?
      challan.try(:dispatch!, dispatch_attributes, true)
      challan.try(:sync_lr_data) if challan.is_a?(Challan)
      update_manifest_lr_status(dispatch_attributes[:occurred_at]) if !is_out_for_pickup? && !get_extension_flag_for_lr_level_event #need to change to trip type kuber
      trigger_eway_part_b_process(dispatch_attributes[:event_location_facility_id], _lrs)
      compute_eta_for_linehaul_trip(dispatch_attributes)
      event = self.events.find_by(event_type: "DISPATCHED")
      WhatsappNotifier.new.generate_pdf_and_send_to_dealer_app(event) if can_generate_pdf_for_whatsapp && self.dispatched?
    end
  end

  def compute_eta_for_linehaul_trip(dispatch_attrs = {})
    event_location_facility_id = dispatch_attrs[:event_location_facility_id]
    origin_stop = planned_stops.sort_by(&:sequence).first
    dispatched_time = dispatch_attrs[:occurred_at]

    if [origin_stop&.facility_id, origin_stop&.service_provider_facility_id].include?(event_location_facility_id)
      current_coordinate = origin_stop&.facility&.coordinate
    else
      dispatched_loc = dispatch_attrs[:event_location]
      origin_loc     = get_origin_city_state
      current_coordinate = origin_coordinate if dispatched_loc == origin_loc && origin_stop&.dispatch_pending
    end
    dispatched_stop = planned_stops.order(:sequence).where("facility_id = ? OR service_provider_facility_id = ?",  dispatch_attrs[:event_location_facility_id],  dispatch_attrs[:event_location_facility_id]).first
    compute_eta_for_next_stop(dispatched_stop, dispatched_time) if requires_eta_recomputation_for_early_arrival?(dispatched_stop&.next_stop, dispatched_stop)
    compute_eta_for_unscheduled_trip(current_coordinate, dispatched_time) if requires_eta_computation_for_unscheduled_trip?
  end

  def requires_eta_recomputation_for_early_arrival?(next_stop, current_stop)
    return false unless next_stop.present? && next_stop.try(:exp_arrival_time).present? && auto_recompute_eta?
    current_stop.present? && current_stop.exp_departure_time.present? && current_stop.act_departure_time.present? && current_stop.exp_departure_time > current_stop.act_departure_time
  end

  def compute_eta_for_next_stop(dispatched_stop, current_time, current_coordinate = nil)
    avg_speed = service_provider.try(:average_kms_per_day, truck_category_id)
    return unless avg_speed.to_f > 0

    next_stop = dispatched_stop.next_stop
    return unless next_stop.present?

    current_time = current_time.in_time_zone if current_time.is_a?(DateTime) || current_time.is_a?(Time)

    current_coordinate = current_coordinate.presence || dispatched_stop&.facility&.coordinate

    compute_google_based_eta = service_provider.compute_google_based_eta?

    if compute_google_based_eta
      distance, trip_details  = service_provider.google_api_distance(current_coordinate.try(:latlng), next_stop.facility.latlng, [])
      delta = distance.to_f / avg_speed
    else
      curvature = service_provider.try(:curvature).to_f
      return unless curvature.to_f > 0
      destination = next_stop.facility.coordinate
      distance = current_coordinate.p2p_distance_to(destination)
      delta = distance.to_f * curvature / avg_speed
    end

    delta = distance.to_f * curvature / avg_speed
    new_eta = (delta.to_f > 0) ? current_time + delta.to_f.days : nil

    next_stop.update_curr_arrival_time(new_eta) if new_eta.present? && next_stop.require_curr_arrival_time_advance?(new_eta)
  end

  def trigger_eway_part_b_process(dispatch_location_facility_id, dispatched_lrs=[])
    trip_type = case
                  when pickup?               then "pickup"
                  when delivery?             then "delivery"
                  when feeder?               then "feeder"
                  when non_feeder_line_haul? then "linehaul"
                end
    if dispatch_location_facility_id.present? && service_provider.consolidate_eway_bill_for(trip_type)
      trigger_consolidated_eway_bill_part_b(dispatch_location_facility_id)
    else
      trigger_eway_part_b_for_lrs(dispatch_location_facility_id, dispatched_lrs)
    end
  end

  def trigger_consolidated_eway_bill_part_b(facility_id)
    eligible_sms = sub_manifests.select{|sm| sm.entry_facility_id == facility_id }
    eligible_sms.each do |sm|
      if sm.can_be_consolidated?
        sm.try(:trigger_consolidate_eway_process)
        sm.update_attributes(consolidated_eway_bill_status: EwayApi::CONSOLIDATION_PENDING)
      else
        sm.update_attributes(consolidated_eway_bill_status: EwayApi::CONSOLIDATION_NOT_REQ)
      end
    end
  end

  def trigger_eway_part_b_for_lrs(facility_id, dispatched_lrs=[])
    _lrs = manifest_lrs.select{|mlr| mlr.entry_facility_id == facility_id}.map(&:lr).compact if facility_id.present?
    _lrs = dispatched_lrs if _lrs.blank? && !is_out_for_pickup?
    _lrs.map { |lr| lr.master_lr.try(:trigger_eway_part_b_process) } if _lrs.present?
  end

  def update_market_vehicle_auths
    mva = self.challan.request.market_vehicle_auths.detect{|mva| mva.request_id == challan.request.id} 
    return unless mva.present?
    return if mva&.status != MarketVehicleAuth::APPROVED

    mva = MarketVehicleAuth.find_by_id(mva.id)
    mva.update_attributes(status: MarketVehicleAuth::CLOSED) 
  end

  def update_manifest_lr_status(dispatched_at=Time.current, lr_id=nil)
    Rails.logger.info "planner import >>>update_manifest_lr_status>>>> lr_id: #{lr_id} self: #{self.inspect} #{self.manifest_lrs.inspect}"
    return if lr_id.nil? && procurement_type == "Material Indent"

    mlrs = lr_id.nil? ? self.manifest_lrs : self.manifest_lrs.where(lr_id: lr_id)
    Rails.logger.info "planner import >>> update_manifest_lr_status >>> #{mlrs.inspect}"
    dispatched_at = Time.zone.parse(dispatched_at.to_s) unless dispatched_at.is_a?(Time)
    dispatched_at = Time.current if dispatched_at.blank?
    mlrs.each do |mlr|
      if ManifestLr::LOADED_STATUS_LIST.include?(mlr.status) && mlr&.lr&.confirmed?
        mlr.status = ManifestLr::STATUS_DISPATCHED
        mlr.dispatched_at = dispatched_at
        mlr.save!
        mlr.generate_otp if delivery?
      end
    end
  end

  def load_manifest_lr(dispatched_at=Time.current, lr_id=nil)
    mlrs = lr_id.nil? ? self.manifest_lrs : self.manifest_lrs.where(lr_id: lr_id)
    dispatched_at = Time.zone.parse(dispatched_at.to_s) unless dispatched_at.is_a?(Time)
    dispatched_at = Time.current if dispatched_at.blank?
    mlrs.each do |mlr|
      if ManifestLr::LOADED_STATUS_LIST.include?(mlr.status) && mlr.lr.confirmed?
        mlr.status = ManifestLr::STATUS_LOADED
        mlr.dispatched_at = dispatched_at
        mlr.save!
        mlr.generate_otp if delivery?
      end
    end
  end

  def can_record_google_api_distance?
    lane.try(:compute_trip_distance?) && (pickup? || delivery?) && lrs.present?
  end

  def can_track_manually?
    dispatched? && challan.present? && !challan.delivered? && challan.can_track_manually?
  end

  def auto_track_manually
    return false unless can_track_manually?
    if SidekiqWorker.is_worker_active?(ChallanAutoTrackManuallyWorker)
      Rails.logger.info("Manifest---auto_track_manually---ChallanAutoTrackManuallyWorker---")
      ChallanAutoTrackManuallyWorker.perform_async(challan.id)
    else
      Rails.logger.info("Manifest---auto_track_manually---DelayedJob---")
      challan.send_later(:auto_track_manually)
    end
  end

  def get_extension_flag_for_lr_level_event
    # here need to change, this static value of extension name to a dynamic type like "trip_type"
    ([shipper_id, service_provider_id] & Extension.where(extension_point: ["service_provider_consignment_vehicle_left", "shipper_consignment_vehicle_left"], class_name: "AutoDispatch").map(&:company_id)).any?
  end

  def can_record_geoarc_distance?
    manifest_stops.present? && !lane.try(:compute_trip_distance?)
  end

  def can_record_tracking_update?(event_time=Time.now, event_type=nil)
    challan.blank? || challan.can_record_tracking_update?(event_time, event_type)
  end

  def transfer_lrs_charges_to_trip_order!(dispatch_date=Time.current, state=TransportOrder::DISPATCHED)
    # raise ShipxException.new("Unable to create trip order", self) unless challan.present? && shipper_ids.size == 1
    if self.lane&.shipper_id.present?
      raise ShipxException.new("Unable to create trip order", self) unless challan.present? && shipper_ids.size == 1
    elsif self.lane&.company_group_id.present?
      raise ShipxException.new("Unable to create trip order", self) unless challan.present?
    end
    Manifest.transaction do
      if trip_order_id.blank?
        origin_city = challan.consignor_address.try(:city) || challan.consignor_city.presence || get_origin_city
        origin_state = challan.consignor_address.try(:state) || challan.consignor_state.presence || get_origin_state
        origin_pin = challan.consignor_address.try(:pin) || challan.consignor_pin.presence || get_origin_pin
        dest_city = challan.consignee_address.try(:city) || challan.consignee_city.presence || get_destination_city
        dest_state = challan.consignee_address.try(:state) || challan.consignee_state.presence || get_destination_state
        dest_pin = challan.consignee_address.try(:pin) || challan.consignee_pin.presence || get_destination_pin
        payment_mode = does_every_lr_have_the_same_payment_method? ? lrs.last.payment_mode : Request::TO_BILL
        trip_order = TripOrder.create!(service_provider_id: service_provider_id,
                          shipper_id: shipper_ids.first,
                          lane_id: lane_id,
                          serving_facility_at_origin_id: lane.origin_facility_id,
                          serving_facility_at_destination_id: lane.destination_facility_id,
                          weight: challan.weight,
                          weight_measure: challan.weight_measure,
                          volumetric_weight: challan.volumetric_weight,
                          distance: distance,
                          provided_service_option_id: provided_service_option.try(:id),
                          service_id: service_option.try(:service_id),
                          vehicle_id: challan.vehicle_id,
                          truck_category_id: truck_category_id.presence || challan.truck_category_id,
                          driver1_id: challan.driver1_id,
                          driver2_id: challan.driver2_id,
                          is_full_load: service_option.is_full_load_service?,
                          consignor_address_id: challan.consignor_address_id,
                          consignor_city: origin_city,
                          consignor_state: origin_state,
                          consignor_pin: origin_pin,
                          consignee_address_id: challan.consignee_address_id,
                          consignee_city: dest_city,
                          consignee_state: dest_state,
                          consignee_pin: dest_pin,
                          dispatch_date: dispatch_date.presence || Time.current,
                          state: state.presence || TransportOrder::DISPATCHED,
                          payment_mode: payment_mode)
        self.update_attributes!(trip_order_id: trip_order.id)
        #self.trip_order.mark_spot_vehicle_if_adhoc
      else
        #TODO: weight/vol correction for trip order in subsequent dispatch
      end
      #TODO: we should not update lrs that are not yet dispatched
      # lrs.select(&:automatic_charge_computation_required?).map(&:mark_as_not_rated!)
      if self.lane&.company_group_id.present?
        Rails.logger.info "----------bharteesahare-----lr.transport_order_extension.update_attributes-.#{lrs.inspect}"
        lrs.each do |lr|
          lr.transport_order_extension.update_attributes!(compute_charges: true)
          data = lr.compute_rate_offline
          lrs.select(&:automatic_charge_computation_required?).map(&:mark_as_rated!)
          Rails.logger.info "----------------bharteesahare---#{data.inspect}-----lr.transport_order_extension.update_attributes-------------#{lr.transport_order_extension.inspect}"
        end
      else
        Rails.logger.info "bharteesahare >>> transport_order_extension >> #{lrs.inspect}"
        lrs.select(&:automatic_charge_computation_required?).map(&:mark_as_not_rated!)
      end
    end
  end

  def does_every_lr_have_the_same_payment_method?
    return false unless lrs.present?
    lrs_payment_modes = lrs.map(&:payment_mode).reject(&:blank?)
    lrs_payment_modes.count == lrs.count && lrs_payment_modes.uniq.count == 1
  end

  def provided_service_option
    service_option.try(:provided_service_option_for,service_provider_id)
  end

  def shipper_ids
    return @shipper_ids unless @shipper_ids.nil?
    @shipper_ids = (shipper_id.presence && [shipper_id]) ||
                     (lrs.presence && lr_shipper_ids) ||
                     potential_shipper_ids_from_lane
  end

  def lr_shipper_ids
    @lr_shipper_ids ||= lrs.map(&:shipper_id).uniq
  end

  def potential_shipper_ids_from_lane
    return @shipper_ids unless @shipper_ids.nil?
    lane_facilities = lane.try(:unique_points, full_object = true)
    return [] unless lane_facilities.present?

    #_shipper_ids = service_provider.primary_customer_ids & lane_facilities.map(&:company_id).uniq
    _shipper_ids = service_provider.primary_customers.where(id: lane_facilities.map(&:company_id).uniq).pluck('companies.id')

    if _shipper_ids.blank?
      # _shipper_ids = service_provider.primary_customer_ids &
      #               Facility.where(inventory_facility_id: lane_facilities.map(&:id)).pluck(:company_id)
      _shipper_ids = service_provider.primary_customers.joins(:facilities).where("facilities.inventory_facility_id in (?)", lane_facilities.map(&:id)).pluck('companies.id')
    end

    @shipper_ids = _shipper_ids.presence || []
  end

  def draft_consignments_shipper_ids
    @draft_lr_shipper_ids ||= draft_consignments&.map(&:shipper_id).uniq if draft_consignments.present?
  end

  def all_events(user, event_count = nil)
    event = events.order(:occurred_at).select { |e| [Event::GENERAL, Event::OPERATIONAL].include?(e.event_type) || can_record_tracking_update?(e.occurred_at, e.event_type) }
    event = event.last(event_count) if event_count.present? && event.count >= event_count
    event
  end

  def weight_utilized
    sub_manifests.present? ? sub_manifests.map(&:weight_utilized).map(&:to_f).sum : added_lrs_total_weight_in_tonnes.to_f * 1.0
  end

  def chargable_weight_utilized
    sub_manifests.present? ? sub_manifests.map(&:chargable_weight_utilized).map(&:to_f).sum : added_lrs_total_chargable_weight_in_tonnes.to_f * 1.0
  end

  def volume_utilized
    sub_manifests.present? ? sub_manifests.map(&:volume_utilized).map(&:to_f).sum : added_lrs_total_volume_in_cft.to_f * 1.0
  end

  def weight_capacity
    max_weight_in_tonnes
  end

  def volume_capacity
    max_volume_in_cft
  end

  def utilization_lane_id
    lane_id
  end

  def product_category_ids
    return @product_category_ids if @product_category_ids
    @product_category_ids = Product.where(id: uniq_product_ids.compact).select(:product_category_id).map(&:product_category_id)
    @product_category_ids << nil if uniq_product_ids.include?(nil)
    @product_category_ids = @product_category_ids.uniq
  end

  def uniq_product_ids
    @uniq_product_ids ||= lrs.map(&:uniq_product_ids).flatten.uniq
  end

  def has_drop_at?(facility_id)
    facility_id.present? &&
      active_manifest_lrs.eager_load(:sub_manifest).where('sub_manifests.exit_facility_id = ?', facility_id).present?
  end

  def temperature_controlled?
    return @temperature_controlled unless @temperature_controlled.nil?
    @temperature_controlled = challan.try(:temperature_controlled?)
  end

  def provided_service_option_list(outsource=true, service_not_for= nil)
    return [] unless lane.present?
    pso_data = lane.lane_services.map(&:provided_service_option).compact.reject { |pso| pso.provided_service.service_provider_id != self.service_provider_id }
    pso_data = pso_data.reject{ |pso| pso.provided_service.outsourced?  } unless outsource
    pso_data = pso_data.reject(&:is_disabled)
    pso_data = pso_data.reject{ |pso| pso.provided_service.service_for == service_not_for} if service_not_for.present?
    pso_data.map{ |pso| [pso.name, pso.id, {"data-is_partial_load" => pso.service_option.service.is_partial_load}] }.compact.selectify("Service")
  end

  def can_dispatch_from_city?
    !dispatched? && origin_stop.blank?
  end

  def default_event_city(event_type)
    return nil unless event_type == Event::DISPATCHED && !dispatched?
    _obj = challan.try(:consignor_address).presence
    _obj = origin_coordinate if _obj.blank? && origin_coordinate.present?
    "#{_obj.city}, #{_obj.state}" if _obj.present?
  end

  def default_event_location(current_user=nil)
    event_location_facility_id = event_location_facility_list(current_user, Event::DISPATCHED).last.try(:second)
    location_type = 'event_facility'
    if event_location_facility_id.blank? && can_dispatch_from_city?
      event_location = default_event_city(Event::DISPATCHED).presence || current_user.try(:primary_facility).try(:city_name)
      location_type = 'city'
    end
    [event_location_facility_id, event_location, location_type]
  end

  def get_origin_city
    self.trip_origin_city.presence || self.try(:lane).try(:origin_coordinate).try(:city)
  end

  def get_destination_city
    self.trip_destination_city.presence || self.try(:lane).try(:destination_coordinate).try(:city)
  end

  def get_origin_state
    self.trip_origin_state.presence || self.try(:lane).try(:origin_coordinate).try(:state)
  end

  def get_destination_state
    self.trip_destination_state.presence || self.try(:lane).try(:destination_coordinate).try(:state)
  end

  def get_origin_pin
    self.try(:lane).try(:origin_coordinate).try(:pin)
  end

  def get_destination_pin
    self.try(:lane).try(:destination_coordinate).try(:pin)
  end

  def last_event
    self.try(:events).sort_by(&:occurred_at).try(:last)
  end

  def get_last_event_type
    self.try(:last_event_type)
  end

  def get_last_event_description
    get_last_event_type == Event::IN_TRANSIT && self.last_event.description.present? ? self.last_event.description.presence : self.try(:last_event_description)
  end

  def last_intransit_event
    self.try(:events).sort_by(&:occurred_at).try(:reverse).detect{|e| e.event_type == Event::IN_TRANSIT && e.lat.present? && e.lng.present?}
  end

  # def last_dispatch_event
  #   self.try(:events).sort_by(&:occurred_at).try(:reverse).detect{|e| e.event_type == Event::DISPATCHED }
  # end

  def last_tracked_event
    self.try(:events).sort_by(&:occurred_at).try(:reverse).detect{|e| (e.event_type == Event::DISPATCHED || e.event_type == Event::IN_TRANSIT) && (e.lat.present? || e.event_location_facility.present?)}
  end

  def last_tracked_latlng_location
    lat, lng, address, occurred_at =[nil, nil, nil, nil]
    if self.last_tracked_event.present?
      lat, lng, address, occurred_at = [self.last_tracked_event.try(:lat).presence || self.last_tracked_event.try(:event_location_facility).try(:lat), 
                                        self.last_tracked_event.try(:lng).presence || self.last_tracked_event.try(:event_location_facility).try(:lng), 
                                        self.last_tracked_event.try(:location), self.last_tracked_event.try(:occurred_at)]
    end
    [lat, lng, address, occurred_at]
  end

  def get_last_intransit_location(current_company)
    self.last_event.try(:location, current_company)
  end

  def get_last_intransit_date_time
    self.last_event.try(:occurred_at)
  end

  def set_last_event_details_if_required
    evnts = self.try(:events)
    time = events.sort_by(&:created_at).last.try(:created_at)
    if time.present? && (last_event_at.blank? || last_event_at < time)
      self.last_event_at = time
      self.last_event_type = last_event.try(:event_type)
      self.last_event_description = Event.tracking_event_description(last_event)
    end
  end

  def update_last_event_details!
    Manifest.transaction do
      set_last_event_details_if_required
      set_first_dispatch_date_if_required
      save! if changed.present?
    end
  end

  def set_first_dispatch_date_if_required
    time = first_dispatch_event.try(:occurred_at)
    if time.present? && (first_dispatch_date.blank? || first_dispatch_date < time)
      self.first_dispatch_date = first_dispatch_event.try(:occurred_at)
      self.trip_order.update_attributes(dispatch_date: self.first_dispatch_date, state: TransportOrder::DISPATCHED) if self.trip_order.present? && self.trip_order.dispatch_date != self.first_dispatch_date
    end
  end

  def next_planned_stop
    @next_planned_stop ||= visible_planned_stops.next
  end

  def revise_eta!(revised_eta, event_date, event_notes, user_id=nil)
    return if revised_eta.blank? || closed? || challan.blank? || 
                (current_eta.present? && current_eta == revised_eta)

    raise ShipxException.new(self, "ETA should be greater than dispatch time") if last_dispatch_time.present? && last_dispatch_time > revised_eta

    notes = event_notes.present? ? "#{event_notes} "  : ""
    notes += "[ETA modified from #{Request.formatted_date2(current_eta, true)} to #{Request.formatted_date2(revised_eta, true)}]"

    Manifest.transaction do
      self.events.create!(event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::ETA_MODIFIED).try(:id),
        occurred_at: event_date,
        description: notes,
        creator_id: user_id,
        updater_id: user_id)
      challan.update_attributes!(current_eta: revised_eta)
    end
  end

  def create_cost_revenue(obj=challan,challan_percentage=1)
    return unless obj.present?

    if pickup? || delivery?
      trip_chageable_weight_in_tonnes = lrs.map(&:chargable_weight_in_tonnes).compact.sum.to_f
      lrs.each do |lr|
        cost_percentage = lr.trip_ton_kilometer_for(trip_chageable_weight_in_tonnes) * challan_percentage
        obj.create_cost_revenue(lr, cost_percentage , pickup?, nil, delivery?)
      end
    elsif line_haul? && sub_manifests.present?
      trip_chageable_weight_in_tonnes = sub_manifests.map(&:ton_kilometer).compact.sum.to_f
      sub_manifests.each do |sm|
        sm.lrs.each do |lr|
          cost_percentage = lr.trip_ton_kilometer_for(trip_chageable_weight_in_tonnes, sm.distance) * challan_percentage
          obj.create_cost_revenue(lr, cost_percentage, nil, non_feeder_line_haul?, nil, feeder?)
        end
      end
    end
  end

  def shipper_id
    @shipper_id ||= read_attribute(:shipper_id).presence || lane.try(:shipper_id).presence || trip_order.try(:shipper_id)
  end

  def shipper
    @shipper ||= shipper_id.presence && Company.find_by_id(shipper_id)
  end

  def shipper_name
    shipper.try(:name)
  end

  def shipper_code
    shipper.try(:code)
  end

  def customer
    return nil if shipper_ids.size != 1
    @customer ||= Company.where(id: shipper_ids).first
  end

  def customers
    return [] if customer.blank?
    @customers ||= [customer]
  end

  def customer_facilities(event=nil)
    [customer_event_facilities(event), visible_planned_stops_customer_facilities,
     customers.map(&:primary_facility).compact.uniq, [event.try(:event_location_facility_for, customers.map(&:id))]]
  end

  def omit_service_provider_facilities(facilities=[])
    return [] if facilities.blank? || facilities.compact.blank?
    facilities.reject{|f| f.try(:company_id) == service_provider_id}.compact.uniq
  end

  def customer_event_facilities(event=nil)
    return [] if event.blank? || event.event_type.blank?
    case event.event_type
    when Event::CREATED
      return omit_service_provider_facilities([origin_stop.try(:facility)])
    when Event::VEHICLE_REACHED, Event::DISPATCHED
      return omit_service_provider_facilities([event.event_location_facility])
    else
      return []
    end
  end

  def visible_planned_stops_customer_facilities
    if @visible_planned_stops_facilities.nil?
      @visible_planned_stops_facilities = omit_service_provider_facilities(visible_planned_stops.compact.select(&:stop_required?).map(&:facility))
    end
    @visible_planned_stops_facilities
  end

  def service_provider_facilities(event=nil)
    [[origin_facility], [final_destination_facility], [service_provider.primary_facility],
     [event.try(:event_location_facility_for, [service_provider_id])]]
  end

  def sms_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('manifest-date', TranstechHelper.notify_date(rec.manifest_date))
      op[:builder].tag!('dispatch-date', TranstechHelper.notify_date(rec.dispatch_time))
      op[:builder].tag!('occcured-at', TranstechHelper.notify_date(event.try(:occurred_at)))
      op[:builder].tag!('event-description', event.try(:description))
      op[:builder].tag!('event-location', event.try(:event_location_facility).try(:full_name))
      op[:builder].tag!('reached-at', TranstechHelper.notify_date(event.try(:created_at)))
      op[:builder].tag!('dispatch-facility-name', last_dispatch_event.try(:event_location_facility).try(:full_name))
      op[:builder].tag!('user-name', event.reported_by.presence || event.creator.try(:name))
    end

    methods = [:number, :vehicle_number, :final_destination_facility_name, :origin_facility_name, :service_provider_name, :truck_category_name, :dispatch_from_last_facility_name, :current_dock_number]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_message_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('manifest-date', TranstechHelper.notify_date(rec.manifest_date))
      op[:builder].tag!('dispatch-date', TranstechHelper.notify_date(rec.dispatch_time))
      op[:builder].tag!('occcured-at', TranstechHelper.notify_date(event.try(:occurred_at)))
      op[:builder].tag!('event-description', event.try(:description))
      op[:builder].tag!('event-location', event.try(:event_location_facility).try(:full_name))
      op[:builder].tag!('reached-at', TranstechHelper.notify_date(event.try(:created_at)))
      op[:builder].tag!('dispatch-facility-name', last_dispatch_event.try(:event_location_facility).try(:full_name))
      op[:builder].tag!('user-name', event.reported_by.presence || event.creator.try(:name))
    end

    methods = [:number, :vehicle_number, :final_destination_facility_name, :origin_facility_name, :service_provider_name, :truck_category_name, :dispatch_from_last_facility_name, :current_dock_number]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def email_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('manifest-date', TranstechHelper.notify_date(rec.manifest_date))
      op[:builder].tag!('dispatch-date', TranstechHelper.notify_date(rec.dispatch_time))
      op[:builder].tag!('occcured-at', TranstechHelper.notify_date(event.try(:occurred_at)))
      op[:builder].tag!('event-description', event.try(:description))
      op[:builder].tag!('event-location', event.try(:event_location_facility).try(:full_name))
      op[:builder].tag!('reached-at', TranstechHelper.notify_date(event.try(:created_at)))
      op[:builder].tag!('dispatch-facility-name', last_dispatch_event.try(:event_location_facility).try(:full_name))
      op[:builder].tag!('lr-numbers', rec.lrs.map(&:number))
      op[:builder].tag!('user-name', event.reported_by.presence || event.creator.try(:name))
    end

    methods = [:number, :vehicle_number, :final_destination_facility_name, :origin_facility_name, :service_provider_name, :truck_category_name, :dispatch_from_last_facility_name, :current_dock_number]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def emailbody_xml(event=nil, attachment_uri=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('manifest-date', TranstechHelper.notify_date(rec.manifest_date))
      op[:builder].tag!('dispatch-date', TranstechHelper.notify_date(rec.dispatch_time))
      op[:builder].tag!('occcured-at', TranstechHelper.notify_date(event.try(:occurred_at)))
      op[:builder].tag!('event-description', event.try(:description))
      op[:builder].tag!('event-location', event.try(:event_location_facility).try(:full_name))
      op[:builder].tag!('reached-at', TranstechHelper.notify_date(event.try(:created_at)))
      op[:builder].tag!('dispatch-facility-name', last_dispatch_event.try(:event_location_facility).try(:full_name))
      op[:builder].tag!('attachment-uri', attachment_uri) if attachment_uri.present?
      op[:builder].tag!('lr-numbers', rec.lrs.map(&:number).join(','))
    end

    methods = [:number, :vehicle_number, :final_destination_facility_name, :origin_facility_name, :service_provider_name, :truck_category_name, :dispatch_from_last_facility_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def current_dock_number
    dock_records.where(status: DockRecord::DOCK_IN).last&.dock_number
  end

  def origin_facility_name
    origin_facility.try(:name)
  end

  def final_destination_facility_name
    final_destination_facility.try(:name)
  end

  def service_provider_name
    service_provider.try(:name)
  end

  def truck_category_name
    truck_category.try(:name)
  end

  def lrs_label_xml(current_user=nil, print_type=:dispatch)
    _lr_proc = Proc.new do |op, rec|
      rec.package_labels_with_barcode.each do |number, barcode, reference_number|
        label = op[:builder].tag!('label') do |label|
          label.tag!("number", number)
          label.tag!("barcode", barcode)
          label.tag!("reference", reference_number)
          label.tag!("lr-date", TranstechHelper.notify_date_without_time(rec.lr_date))
          label.tag!("unit-type", rec.display_package_items.detect{|pi| pi.label == number}&.lr_content&.unit_type)
        end
      end
    end
    lr_methods = [:number, :invoice_number, :ref1, :ref2, :consignor_address_code, :consignor_company_name, :consignor_address_name, :consignee_company_name, :serving_facility_code, 
                  :serving_facility_name, :consignee_city, :consignee_state, :consignee_address_line1, :consignee_address_line2, :consignee_address_line3, :consignee_pin, :pickup_branch_facility_name, :pickup_branch_code]

    _sm_proc = Proc.new do |op, rec|
      rec.added_lrs.each do |lr|
        lr.generate_barcode_for_labels
        lr.increment_package_print_count!
        lr.to_xml(only: {}, methods: lr_methods, builder: op[:builder], skip_instruct: true, procs:[_lr_proc])
      end
    end

    sub_manifest_methods = [:display_number, :origin, :origin_code, :destination, :destination_code]
    sub_manifest_type = print_type == :unload ? :exit : :entry

    _proc = Proc.new do |op, rec|
      op[:builder].tag!('manifest-date',TranstechHelper.notify_date_without_time(manifest_date))
      sub_manifests_for_user(current_user, sub_manifest_type).to_xml(builder: op[:builder], skip_instruct: true, only:{}, methods: sub_manifest_methods, procs:[_sm_proc])
    end

    methods = [:number, :origin_facility_name, :final_destination_facility_name, :vehicle_number, :lane_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, root: 'manifest', procs: [_proc])
  end

  def recompute_eta_from_intransit(current_coordinate, current_time)
    return unless recompute_eta_from_intransit?
    Manifest.transaction do
      new_eta = nil
      if delivery? || pickup?
        if dispatched?
          recompute_eta_after_dispatch(current_coordinate, current_time, new_eta)
          # else
          # if !(events.where(event_type: Event::VEHICLE_REACHED).present?)
            # lrs.each do |lr|
            #   destination = lr.origin_coordinate
            #   new_eta = service_provider.eta_from_intransit(current_coordinate, current_time, destination, truck_category_id)
            #   lr.update_eta_from_intransit(new_eta, current_time, 0, false, 0, true)
            # end
          # end
        end
      else
        challan.recompute_eta_from_intransit(current_coordinate, current_time, nil, visible_planned_stops) if challan.present?
      end
    end
  end

  def recompute_eta_after_dispatch(current_coordinate, current_time, new_eta)
    plus_one_flag = false
    sorted_hash = sorted_added_lrs_by_drop_hash(current_coordinate)
    avg_speed = service_provider.try(:average_kms_per_day, truck_category_id )
    return unless avg_speed.to_f > 0
    _current_time = current_time
    compute_google_based_eta = service_provider.compute_google_based_eta?
    if compute_google_based_eta
      _destination = final_destination_facility.try(:coordinate)
      destination = [_destination.try(:lat).try(:to_f), _destination.try(:lng).try(:to_f)]
      stop_points = sorted_hash.map{ |h| h[:latlng]} - [destination]
      _distance, trip_details = service_provider.google_api_distance(current_coordinate.try(:latlng), destination, stop_points)
      curvature = 1
    else
      curvature = service_provider.try(:curvature).try(:to_f)
      return unless curvature.to_f > 0
    end

    sorted_hash.each_with_index do |_hash, index|
      if compute_google_based_eta
        distance = trip_details.try(:[], :trip_details).try(:[], index).try(:[], :distance).present? ? trip_details[:trip_details][index][:distance] / 1000 : 0
      else
        destination = _hash[:coordinate]
        distance = current_coordinate.p2p_distance_to(destination)
        current_coordinate = destination
      end
      delta = distance.to_f * curvature / avg_speed
      delta = delta.ceil()
      new_eta = (delta.to_f > 0) ? _current_time + delta.to_f.days : nil
      plus_one_flag = true if Extension.where(class_name: "EtaExtension", company_id: [self.shipper_id, self.service_provider_id]).present?

      _hash[:lrs].each do |lr|
        next if lr.manifests.size > 1
        new_eta = new_eta + index.day if plus_one_flag && new_eta.present?
        lr.update_eta_from_intransit(new_eta, current_time, 0, plus_one_flag, index)
      end

      _current_time = (new_eta.presence || _current_time) + _hash[:unloading_hours].to_f.hours
    end
    challan.update_eta_from_intransit(new_eta, current_time)
  end

  def sorted_added_lrs_by_drop_hash(last_stop_coordinate)
    Array.new.tap do |stops|
      sorted_added_lrs_by_drop_from(last_stop_coordinate).group_by(&:destination_coordinate).each do |dest, lrs|
        stops.push(coordinate: dest, 
          lrs: lrs, 
          latlng: dest.try(:latlng),
          unloading_hours: ( (lrs.last.consignee_address.respond_to?(:unloading_hours) && lrs.last.consignee_address.unloading_hours).presence || (shipper.present? && shipper.unloading_hours).presence || shipx_customer.unloading_hours.presence || 0)
        )
      end
    end
  end

  def get_first_pickup_lrs
    auto_generate_manifest_stops unless manifest_stops.present?
    first_m_stop = manifest_stops.where(stop_type: "pickup", stop_sequence: 1).first
    return unless first_m_stop.present?
    return [first_m_stop.transport_order] if first_m_stop.number_of_consignments == 1
    if first_m_stop&.number_of_consignments == 0
      first_pickup_stop = manifest_stops.where(stop_sequence: first_m_stop.stop_sequence+1).first
      manifest_stops.where(facility_id: first_pickup_stop&.facility_id, stop_type: "pickup").map(&:transport_order) || []
    else
      fc_id = first_m_stop.facility_id
      manifest_stops.where(stop_type: "drop", number_of_consignments: 1).includes(:transport_order).where(transport_orders: { consignor_address_id: fc_id }).map(&:transport_order).compact
    end
  end

  def get_next_lrs_based_on_vehicle_event(fc_id)
    new_sequence_hash = get_new_manifest_stop_sequence_by_facility
    left_stop_seq = new_sequence_hash.select { |_, (facility, _)| facility == fc_id }.keys.first

    return [] unless left_stop_seq

    next_stop_seq = left_stop_seq + 1
    next_facility_id = new_sequence_hash[next_stop_seq]&.first
    transport_order_ids = new_sequence_hash[next_stop_seq]&.second
    
    return [] unless next_facility_id
    next_lrs = manifest_stops.where(facility_id: next_facility_id, transport_order_id: transport_order_ids).map(&:transport_order).compact
    next_lrs = manifest_lrs.where(status: ManifestLr::LOADED_STATUS_LIST).map(&:lr) unless next_lrs
    next_lrs
  end

  def get_new_manifest_stop_sequence_by_facility
    auto_generate_manifest_stops unless manifest_stops.present?
    new_sequence_hash = {}
    stop_seq = 1
    stops = manifest_stops.where.not(number_of_consignments: 0).order(:stop_sequence)
    facility_seen = {}
    stops.each do |stop|
      facility_id = stop.facility_id
      if facility_seen[facility_id]
        seq = facility_seen[facility_id]
        new_sequence_hash[seq][1] << stop.transport_order_id unless stop.transport_order_id.nil?
      else
        new_sequence_hash[stop_seq] = [facility_id, []]
        new_sequence_hash[stop_seq][1] << stop.transport_order_id unless stop.transport_order_id.nil?
        facility_seen[facility_id] = stop_seq
        stop_seq += 1
      end
    end
    new_sequence_hash
  end

  def blank_out_lrs_expected_pickup_eta
    # This will not work because in call back we are setting this column again from ready_for_pickup_at.
    # we can't remove/set pickup_expected_at to nil because there are dependencies of this column at many places
    lrs.each do |_lr|
      _lr.pickup_expected_at = nil
      _lr.save!
    end
  end

  def is_full_load?
    is_full_load.present?
  end

  def auto_recompute_eta?
    provided_service_option.try(:provided_service).try(:auto_recompute_eta?)
  end

  def check_user_access(a, mlr, acn)
    if acn == 'load_trailer_by_package_scan'
      a.present? && a.include?(mlr.sub_manifest.entry_facility_id)
    elsif acn == 'unload_trailer_by_package_scan'
      _status_array    = [ManifestLr::STATUS_DISPATCHED, ManifestLr::STATUS_BEING_UNLOADED, ManifestLr::STATUS_UNLOADED, ManifestLr::STATUS_UNLOADED_WITH_ERROR]
      _status_array = _status_array + [ManifestLr::STATUS_ADDED, ManifestLr::STATUS_LOADED, ManifestLr::STATUS_BEING_LOADED] if is_out_for_pickup?
      _exit_facility_id = mlr.unloaded? && mlr.unloaded_at_facility_id || mlr.sub_manifest&.exit_facility_id
      a.present? && 
        ((a.include?(_exit_facility_id) && _status_array.include?(mlr.status)) ||
        ((a.include?(mlr.loaded_at_facility_id) || a.include?(mlr.manifest_packages.map(&:loading_facility_id).uniq.first)) && [ManifestLr::STATUS_LOADED, ManifestLr::STATUS_BEING_LOADED].include?(mlr.status)))
    end
  end

  def get_appropriate_service_provider_facility(u)
    self.visible_planned_stops.where('service_provider_facility_id IN (?)', u.facilities.map(&:id)).map(&:facility_id).try(:uniq)
  end

  def update_vehicle_utilization_for(planned_stop)
    return unless planned_stop.present?
    entry_sm_for_ps = sub_manifests.where(entry_facility_id: planned_stop.facility_id, weight_utilized: nil)
    if entry_sm_for_ps.present?
      total_distance = line_haul? ? challan.try(:distance_with_planned_stops).to_f : 0
      entry_sm_for_ps.map{|sm| sm.update_vehicle_utilization!(total_distance) }
      planned_stop.update_attributes!(weight_utilized: entry_sm_for_ps.map(&:weight_utilized).sum,
                                      volume_utilized: entry_sm_for_ps.map(&:volume_utilized).sum,
                                      chargable_weight_utilized: entry_sm_for_ps.map(&:chargable_weight_utilized).sum)
    end
  end

  def consignment_value
    lrs.map(&:consignment_value).map(&:to_f).sum
  end

  def get_origin_city_state
    "#{self.get_origin_city}" + ", " + "#{self.get_origin_state}"
  end

  def get_destination_city_state
    "#{self.get_destination_city}" + ", " + "#{self.get_destination_state}"
  end

  def origin_state
    origin_facility.try(:state).presence || origin_coordinate.try(:state)
  end

  def allow_direct_pickup_from_customer?
    self.direct_pickup_from_customer
  end

  def can_edit_direct_pickup_flag?
    !allow_direct_pickup_from_customer? || cached_sub_manifests.detect(&:is_direct_pickup?).blank?
  end

  def find_force_eligible_lr(lr_number, user)
    return false if lr_number.blank?
    visible_stops = visible_planned_stops.sort_by(&:sequence)
    q = Lr.where(number: lr_number)
    if q.present?
      raise ShipxException.new("LR already added to trip", self) if manifest_lrs.where(lr_id: q.first.id).present?  
    end
    return false if !lane.is_round_trip? && visible_stops.drop(1).map(&:facility_id).include?(user.facility_id)
    query = q.where(service_provider_id: service_provider_id,
                    provided_service_option_id: lane.provided_service_option_ids,
                    state: [TransportOrder::CREATED, TransportOrder::PICKUP_RECORDED, TransportOrder::DISPATCHED])
    
    case lane.consider_permit_hold
    when "Y"
      query = query.where('exists (select 1 from consignment_holds where lr_id = transport_orders.id and hold_type = ?) OR exists (select 1 from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id and hold_type = ?)', ConsignmentHold::HOLD_ON_PERMITS, ConsignmentHold::HOLD_ON_PERMITS)
    when "N"
      query = query.where('not exists (select 1 from consignment_holds where lr_id = transport_orders.id and hold_type = ?) AND not exists (select 1 from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id and hold_type = ?)', ConsignmentHold::HOLD_ON_PERMITS, ConsignmentHold::HOLD_ON_PERMITS)
    end

    if lane.is_operation_lane? && shipper_id.present?
      query = query.where(shipper_id: shipper_id)
    end

    query = query.where('not exists (select 1 from manifest_lrs where lr_id = transport_orders.id and status not in (?))', ManifestLr::UNLOADED_STATUS_LIST)
    lr = query.where("current_location_facility_id is not null").last

    raise ShipxException.new("LR already unloaded from the Trip", self) if manifest_lrs.where(lr_id: lr.try(:id), status: ManifestLr::UNLOADED_STATUS_LIST).present?

    return nil if lr.blank? 

    lr = lr.present? && lane.can_lr_be_selected?(lr) ? lr : nil

    return if self.pickup? && lr.pickup_complete? && ManifestLr.in_another_manifest?(lr.id, self.id)

    visible_facilities = visible_planned_stops.select(&:manually_added_stop?).map(&:facility_id)
    current_stop_facility_id = visible_planned_stops.order(:sequence).first.try(:facility_id)
    origin_id = lane.match_origin(lr, visible_facilities, current_stop_facility_id, allow_direct_pickup_from_customer?)
    return nil unless origin_id.present?

    if !pickup?
      lr if user.try(:has_access_to_facility?, origin_id)
    else
      pickup_branch = Facility.find_by_id(origin_id)
      if [service_provider_id, service_provider.primary_customer_ids].flatten.compact.include?(pickup_branch.try(:company_id))
        lr if user.try(:has_access_to_facility?, origin_id)
      elsif pickup_branch.present?
        lr
      else 
        nil
      end
    end
  end

  def find_force_eligible_lr_with_error_handling(lr_number, user)
    begin
       find_force_eligible_lr(lr_number, user)
    rescue => e
       errors.add(:base, e.message)
       false
     end
  end

  def dispatch_details_required?(lr)
    return false unless self.line_haul?
    current_loc_id = lr.try(:current_location_facility_id)
    return false unless current_loc_id.present?
    self.planned_stops.where(visible: false, facility_id: current_loc_id).exists?
  end

 def force_add_lr_unload_facility(lr = nil)
    return nil if !line_haul?
     visible_facilities = visible_planned_stops.select(&:manually_added_stop?).map(&:facility_id)
     orig_point = lane.match_origin(lr, visible_facilities, nil, allow_direct_pickup_from_customer?)

    _drop_points = lane.drop_points_ahead_of_orig(orig_point)
    _facilities = Facility.where(id: (visible_planned_stops.map(&:facility_id) & _drop_points))
     manually_added_facilities = visible_planned_stops.select(&:manually_added_stop?).map(&:facility)
    _facilities + manually_added_facilities
  end

  def unload_manifest_lr_on_rto(lr, unloaded_at_facility, time, user)
    mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == lr.id }
    return unless mlr.present?
    status = ManifestLr::STATUS_UNLOADED_DELIVERY_ATTEMPTED
    mlr.update_attributes!({:unloaded_at_facility_id => unloaded_at_facility.try(:id),
                            :unloaded_at_location    => unloaded_at_facility.try(:city_name),
                            :status                  => status,
                            :unloaded_at             => time,
                            :updater_id              => user.try(:id) || self.class.try(:stamper_class).try(:stamper) || updater_id})
    close!(Time.now, false, unloaded_at_facility.try(:id), false,false,false) if manifest_lrs.map(&:reload).all?(&:unloaded?) && auto_close_on_unload?(unloaded_at_facility.try(:id),true, false)
  end

  def unload_manifest_lr_on_split(lr, unloaded_at_facility, time, user)
    time = time.presence || Time.current
    user = user.presence || updater
    unloaded_at_facility = lr.parent_lr.present? && (lr.parent_lr.request_rto? || lr.parent_lr.rto?) ? (lane.try(:destination_facility).presence || lr.consignor_address) : unloaded_at_facility
    package_count = unload_packages_count(lr, nil)
    unload_manifest_lr(lr, package_count, unloaded_at_facility, time, user,false, nil)
    lr.master_lr.refresh_ewb_ownership_if_required
    lr.update_attributes!(current_location_facility_id: nil)
    lr.disassociate_last_mile_child_lr if lr.try(:last_mile_child_lr).present?
    lr.create_update_location_eway_api(unloaded_at_facility.try(:state))
    remove_attempted_lrs if is_out_for_pickup?
    planned_stop = visible_planned_stops.detect{|ps| ps.unload_pending == true && ps.facility_id == unloaded_at_facility.try(:id)}
    self.reload #If we don't do this deleted manifest_lrs might be still be available. :|
    close!(time, false, unloaded_at_facility.try(:id), false,false,false) if manifest_lrs.map(&:reload).all?(&:unloaded?) && auto_close_on_unload?(unloaded_at_facility.try(:id),true, false)
    update_attributes!(is_scan_complete: true) if self&.deps_incidents.present? && manifest_lrs.map(&:reload).all?(&:unloaded?)
    if SidekiqWorker.is_worker_active?(RecordPlannedStopArrivalAttributesWorker)
      Rails.logger.info("Manifest---unload_manifest_lr_on_split---RecordPlannedStopArrivalAttributesWorker---")
      RecordPlannedStopArrivalAttributesWorker.perform_async(
        self.id,
        unloaded_at_facility.id,
        unloaded_at_facility.class.name,
        time,
        nil,
        nil
      )
    else
      Rails.logger.info("Manifest---unload_manifest_lr_on_split---DelayedJob---")
      self.send_later(:record_planned_stop_arrival_attributes, unloaded_at_facility, time, nil)
    end
    
    if SidekiqWorker.is_worker_active?(UpdateSubManifestWeightAndVolumeWorker)
      Rails.logger.info("Manifest---unload_manifest_lr_on_split---UpdateSubManifestWeightAndVolumeWorker---")
      UpdateSubManifestWeightAndVolumeWorker.perform_in(25.seconds, self&.id, planned_stop&.id)
    else
      Rails.logger.info("Manifest---unload_manifest_lr_on_split---DelayedJob---")
      self.send_later(:update_sub_manifest_weight_and_volume, planned_stop)
    end
  end
  
  def force_add_lr_unload_facility_list(lr = nil)
    unloading_facilities = force_add_lr_unload_facility(lr)
    unloading_facilities.map{|f| [f.name, f.id]}.selectify
  end

  def can_add_lrs?(user, acn="load")
    return false if lane&.vehicle_request_only?
    return false if is_confirmed? && first_dispatch_date.blank?
    if acn == "unload"
      flag = (pickup? || line_haul?) && dispatched? && remaining_drop_facilities.present? &&
              (remaining_drop_facilities & user.all_my_subscribed_facility_ids).present?
    else
      return true unless dispatched?
      flag = remaining_pickup_facilities.present? && 
              (remaining_pickup_facilities & user.all_my_subscribed_facility_ids).present?
    end
    flag
  end

  def force_add_lr(lr, current_user, exit_facility_id=nil, dispatch_date=nil, is_direct_pickup_lr = false)
    Manifest.transaction do

      add_lrs_with_exception([lr.id], lr.current_location_facility_id, exit_facility_id, nil, is_direct_pickup_lr)
      lr.force_add_event(current_user,self, exit_facility_id)
      _stops = planned_stops.select{|ps| ps.facility_id == lr.current_location_facility_id}
      _planned_stop = _stops.sort_by(&:sequence).reverse!
                        .select{|ps| ps.previous_stop(self.id).present? ? (ps.previous_stop(self.id).dispatch_pending? ? nil : ps) 
                                                                        : ps }.compact.last

      if _planned_stop.present?
        if SidekiqWorker.is_worker_active?(RecomputeWeightAndVolumeWorker)
          Rails.logger.info("Manifest---force_add_lr---RecomputeWeightAndVolumeWorker---")
          RecomputeWeightAndVolumeWorker.perform_async(self.id, _planned_stop.id)
        else
          Rails.logger.info("Manifest---force_add_lr---DelayedJob---")
          self.send_later(:recompute_weight_and_volume_for_stop, _planned_stop)
        end        
        if SidekiqWorker.is_worker_active?(UpdateVehicleUtilizationWorker)
          Rails.logger.info("Manifest---force_add_lr---UpdateVehicleUtilizationWorker---")
          UpdateVehicleUtilizationWorker.perform_async(self.id, _planned_stop.id)
        else
          Rails.logger.info("Manifest---force_add_lr---DelayedJob---")
          self.send_later(:update_vehicle_utilization_for, _planned_stop)
        end
      end

      if is_direct_pickup_lr && direct_pickup_from_customer? && line_haul?
       create_general_event({description: "Lr #{lr&.number} is direct picked from customer location.", creator_id: current_user&.id})
       lr.create_general_event({description: "Marked as direct picked lr in trip# #{self.number}", creator_id: current_user&.id})
      end

      if is_out_for_pickup?
        attrs = {creator_id: current_user.try(:id), event_location_facility_id: dispatch_event.try(:event_location_facility_id),
                 reported_by: current_user.try(:name), event_location: dispatch_event.try(:event_location), description: "Out For Pickup"}
        lr.record_out_for_pickup_event(attrs)
      else
        if dispatch_date.present?
          raise ShipxException.new(first_step_common_errors(lr).join(', '), self) if first_step_common_errors(lr).present?
          dispatch_attributes = lr.send(:get_dispatch_attributes, Time.zone.parse(dispatch_date))
          dispatch_attributes[:event_location_facility_id] = lr.current_location_facility_id
          dispatch_attributes[:description] = "Force Added and dispatched (#{self.number})"
          lr.dispatch!(dispatch_attributes, create_event=true, manifest_id=self.id, force_dispatch=true)
          if can_record_google_api_distance?
            if SidekiqWorker.is_worker_active?(GoogleApiTripDistanceWorker)
              Rails.logger.info("Manifest---dispatch!---GoogleApiTripDistanceWorker---")
              GoogleApiTripDistanceWorker.perform_in(20.seconds, self.id)
            else
              Rails.logger.info("Manifest---dispatch!---DelayedJob---")
              self.send_later(:google_api_trip_distance)
            end 
          end
          lr.mark_as_not_rated! if trip_order_id.present? && lr.automatic_charge_computation_required?
          update_manifest_lr_status(dispatch_attributes[:occurred_at], lr.id)
          lr.trigger_eway_part_b_process
        end
        true
      end
    end
  end

  def manual_closure_required?
    lane.try(:trip_settlement_required?)
  end

  def close_trip_manual(challan_attrs, closure_data=nil)
    raise ShipxException.new("Gate Check Out pending in #{vehicle_available_at_facility_name}", self) if self.check_gate_check_out_is_pending(updater.primary_facility.id)
    raise ShipxException.new("Delay reason should be selected", self) if closure_data.present? && closure_data[:close_delay_reason_id].blank? && closure_data[:closure_time].present? &&
                                                                         is_closure_delayed?(closure_data)
    return false unless can_be_close_trip?
    flag = true
    close_notes = closure_data.present? ? closure_data[:close_notes] : nil
    Manifest.transaction do
      close!(nil, true, nil, false, false, false, close_notes)
      challan_attrs[:transport_order_extension_attributes][:id] = challan&.transport_order_extension&.id if challan_attrs.present? && challan_attrs[:transport_order_extension_attributes].present? && challan_attrs[:transport_order_extension_attributes][:id].blank?
      flag = (challan.update_attributes!(challan_attrs) && flag) if challan.present?
      if closure_data.present?
        if SidekiqWorker.is_worker_active?(RecordClosureDataOnStopWorker)
          Rails.logger.info("Manifest---close_trip_manual---RecordClosureDataOnStopWorker---")
          RecordClosureDataOnStopWorker.perform_async(
            self.id,
            self.class.name,
            planned_stops.last.id,
            closure_data[:closure_time],
            closure_data[:close_delay_reason_id]
          )
        else
          Rails.logger.info("Manifest---close_trip_manual---DelayedJob---")
          self.send_later(
            :record_closure_data_on_stop,
            planned_stops.last,
            closure_data[:closure_time],
            closure_data[:close_delay_reason_id]
          )
        end        
      end
    end
    flag
  end

  # def manifest_packages
  #   @manifest_packages ||= manifest_lrs.map(&:manifest_packages).flatten.compact
  # end

  def lr_packages_count
    @lr_packages_count ||= manifest_lrs.map(&:lr).compact.map(&:number_of_package_labels).map(&:to_i).sum
  end

  def loaded_packages_count
    manifest_packages.where("manifest_packages.loaded_at is not null AND manifest_packages.loading_facility_id is not null").count
  end

  def unloaded_packages_count
    manifest_packages.where("manifest_packages.unloaded_at is not null AND manifest_packages.unloading_facility_id is not null").count
  end

  def loaded_packages_for(mlr)
    manifest_packages.select { |mp| mp.manifest_lr_id == mlr.id && mp.loaded? }
  end

  def unloaded_packages_for(mlr)
    manifest_packages.select { |mp| mp.manifest_lr_id == mlr.id && mp.unloaded? }
  end

  def vehicle_loaded_lrs_count
    manifest_lrs.select { |mlr| mlr.lr.number_of_pieces.to_i == loaded_packages_for(mlr).size }.size
  end

  def vehicle_unloaded_lrs_count
    manifest_lrs.select { |mlr| mlr.lr.number_of_pieces.to_i == unloaded_packages_for(mlr).size }.size
  end

  def driver_name
    self.try(:challan).try(:driver1_name) if challan.is_a?(Challan)
  end

  def driver_mobile_number
    self.try(:challan).try(:driver1_mobile_number) if challan.is_a?(Challan)
  end

  def fetch_waypoints_lrs
    waypoints     = []
    waypoints_lrs_hash = {}
    lrs.each{|lr|
      if lr.destination_coordinate.latlng.present?
        dest_latlng = lr.destination_coordinate.latlng.join(",")
        waypoints.push(dest_latlng)
        waypoints_lrs_hash[dest_latlng] = [] unless waypoints_lrs_hash.key?(dest_latlng)
        waypoints_lrs_hash[dest_latlng].push(lr)
      end
    }
    return waypoints.compact.uniq,waypoints_lrs_hash
  end

  def create_pickup_manifest_stops!
    lrs.group_by { |lr| lr.group_by_column(:consignor) }.to_a.map do |element_array|
      lr = element_array.last.first
      lr_ids = element_array.last.map { |lr| lr.id }
      manifest_stops.create!(:stop_area => lr.area_and_city(:consignor),
                            :stop_company => lr.consignor_company_name,
                            :number_of_consignments => element_array.last.size,
                            :stop_type => ManifestStop::PICKUP,
                            :facility_id => lr.consignor_address_id)
    end
  end

  def google_api_trip_distance_old(_update=true)
    _waypoints, _waypoints_lrs = fetch_waypoints_lrs
    _origin                    = origin_coordinate.try(:latlng).try(:join, ",")
    _destination               = get_destination_coordinates

    if _waypoints.present? && _origin.present? && _destination.present? && _waypoints.length <= 21
      trip_details = MultiDirectionCoder.directions(_origin,_destination,_waypoints,service_provider.try(:id))
      return trip_details unless _update
      if trip_details[:waypoint_order].present?
        manifest_stops.map(&:destroy)
        create_pickup_manifest_stops!
        trip_details[:waypoint_order].each_with_index{ |value,ind|
          latlng = _waypoints[value]
          lrs_details = _waypoints_lrs[latlng]
          _distance, _duration = trip_details[:trip_details][value].values_at(:distance, :duration)
          if lrs_details.present?
            lrs_details.each {|lr|
              manifest_stops.create!(:stop_area => lr.area_and_city(:consignee),
                                  :stop_company => lr.consignee_company_name,
                                  :number_of_consignments => 1,
                                  :stop_type => ManifestStop::DROP,
                                  :transport_order_id => lr.id,
                                  :distance => _distance,
                                  :duration => _duration,
                                  :facility_id => lr.consignee_address_id)
            }
          end
        }
        update_trip_distance(trip_details)
      else
        send_trip_distance_failed_message(_origin,_destination,_waypoints,trip_details[:error_message])
      end
    else
      send_trip_distance_failed_message(_origin,_destination,_waypoints,(_waypoints.length > 21 ? "Up to 21 waypoints allowed in each request" : nil))
    end
    if challan.is_a?(Challan) && challan.try(:gps_device).present? && dispatch_event.present?
      if SidekiqWorker.is_worker_active?(TriggerGpsDispatchEventWorker)
        Rails.logger.info("Manifest---google_api_trip_distance_old---TriggerGpsDispatchEventWorker---")
        TriggerGpsDispatchEventWorker.perform_in(
          20.seconds,
          challan&.id,
          dispatch_event&.id,
          challan&.class&.name
        )
      else
        Rails.logger.info("Manifest---google_api_trip_distance_old---DelayedJob---")
        challan.send_later(:trigger_gps_dispatch_event, dispatch_event)
      end
    end
    challan.compute_rate_offline if challan.present?
    trip_order.compute_rate_offline if trip_order.present?
  end

  def google_api_trip_distance(_update=true, _retry=false)
    total_google_distance = 0
    _origin, _destination = trip_origin_destination_for_routing
    
    lr_origins_map, lr_destinations_map = lrs_grouped_by_origin_and_destination_coordinates
    _waypoints = waypoints_for_routing(_origin, _destination, lr_origins_map, lr_destinations_map)

    Manifest.transaction do
      if _origin.present? && _destination.present? && _waypoints.size <= 21
        trip_details = MultiDirectionCoder.directions(_origin, _destination, _waypoints, service_provider_id)

        return trip_details unless _update

        if trip_details[:error_message].blank? && (_waypoints.blank? || trip_details[:waypoint_order].present?)
          total_google_distance = trip_details[:total_trip_distances]
          # manifest_stops.map(&:destroy)
          ManifestStop.skip_callback(:destroy, :before, :decrement_positions_on_lower_items)
          manifest_stops.map(&:destroy)
          ManifestStop.set_callback(:destroy, :before, :decrement_positions_on_lower_items)
          create_manifest_stops_for_routing!(_origin, _destination, _waypoints, lr_origins_map, lr_destinations_map, trip_details, calculate_distance=true, true)
          update_attributes!(trip_distance: total_google_distance)
        else
          send_trip_distance_failed_message(_origin, _destination, _waypoints, trip_details[:error_message])
        end
      else
        send_trip_distance_failed_message(_origin, _destination, _waypoints, (_waypoints.length > 21 ? "Up to 21 waypoints allowed in each request" : nil))
      end
      unless events.where(event_type: [Event::IN_TRANSIT, Event::VEHICLE_REACHED]).present?
        if challan.is_a?(Challan) && challan.try(:gps_device).present? && !_retry && dispatch_event.present?
          if SidekiqWorker.is_worker_active?(TriggerGpsDispatchEventWorker)
            Rails.logger.info("Manifest---google_api_trip_distance---TriggerGpsDispatchEventWorker---")
            TriggerGpsDispatchEventWorker.perform_in(
              20.seconds,
              challan&.id,
              dispatch_event&.id,
              challan&.class&.name
            )
          else
            Rails.logger.info("Manifest---google_api_trip_distance---DelayedJob---")
            challan.send_later(:trigger_gps_dispatch_event, dispatch_event)
          end
        end
      end
      challan.try(:compute_rate_offline)
      challan.try(:recompute_distance!) if challan.try(:attached_vehicle_order_id).present?
      trip_order.try(:compute_rate_offline)
      trip_order.lrs.each { |lr| lr.try(:compute_rate_offline) }
      total_google_distance # return total distance from googlw
    end
  end

  def send_trip_distance_failed_message(origin,destination,waypoints,google_error=nil)
    current_user = User.find_by_id(User.stamper.presence || self.updater_id)
    recipients = [current_user.try(:facility).try(:id).presence || origin_facility.try(:id).presence || service_provider.try(:primary_facility_id)]
    return unless recipients.compact.uniq.present?

    message_subject = "Trip Distance Calculation for Manifest#: #{number}"

    message_body = ""
    message_body << "Manifest#: #{number}\n"
    message_body << "Origin latlng is not defined\n" if origin.blank?
    message_body << "Destination latlng is not defined\n" if destination.blank?
    message_body << "waypoints latlng is not defined\n" if waypoints.blank?
    message_body << "Google Error : #{google_error}\n" if google_error.present?

    message_detail = message_details.build(
      :message_type => MessageDetail::GENERAL,
      :subject   => message_subject,
      :body      => message_body,
      :sender    => User.shipx_admin)

    message_detail.recipients = recipients
    message_detail.save!
  end

  def lr_count
    lrs.size
  end

  def lr_count_except_direct_delivery_lr
    lrs.reject(&:is_in_direct_delivery_sub_manifest).count
  end

  def additional_stops
    line_haul? ? line_haul_additional_stops : non_line_haul_additional_stops
  end

  def line_haul_additional_stops
    drop_points = lane.try(:drop_points)
    skipped_stops = planned_stops.select(&:is_skipped?).map(&:facility_id)
    drop_points_count = drop_points.size > 1 ? drop_points.size - 1 : 0
    skipped_stops_count = planned_stops.select(&:is_skipped?).map(&:facility_id).size
    drop_points_count >= 1 ? drop_points_count - skipped_stops_count : drop_points_count
  end

  def non_line_haul_additional_stops
    if manifest_stops.present?
      _stops = manifest_stops.clone.to_a
      _stops.shift if _stops.first.try(:is_predefined_stop?)
      _stops.pop if _stops.last.try(:is_predefined_stop?)
      additional_stops = _stops.reject(&:facility_id).size + _stops.select(&:facility_id).group_by(&:facility_id).size
    else
      additional_stops = 0
      additional_stops += pickup_additional_stops if pickup?
      additional_stops += delivery_additional_stops if delivery?
    end
    additional_stops
  end

  def pickup_additional_stops
    pickup_count = lrs.reject(&:consignor_address_id).size + lrs.select(&:consignor_address_id).group_by(&:consignor_address_id).keys.size
    pickup_count > 1 ? pickup_count - 1 : 0
  end

  def delivery_additional_stops
    delivery_count = lrs.reject(&:consignee_address_id).size + lrs.select(&:consignee_address_id).group_by(&:consignee_address_id).keys.size
    delivery_count > 1 ? delivery_count - 1 : 0
  end

  def invoice_trigger_state
    return @invoice_trigger_state unless @invoice_trigger_state.nil?

    if (active? || completed?) && dispatched?
      @invoice_trigger_state = Contract::WHEN_TO_INVOICE_OPTION_DISPATCHED
    elsif (active? || completed?)
      @invoice_trigger_state = Contract::WHEN_TO_INVOICE_OPTION_CREATED
    elsif closed?
      @invoice_trigger_state = delivery? ? delivery_invoice_trigger_state : non_delivery_invoice_trigger_state
    end

    @invoice_trigger_state
  end

  def delivery_invoice_trigger_state
    case 
    when pod_for_invoicing_received? then Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD_COMMERCIAL
    when pod_received? then Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_POD
    when epod_received? then Contract::WHEN_TO_INVOICE_OPTION_DELIVERED_WITH_EPOD
    else Contract::WHEN_TO_INVOICE_OPTION_DELIVERED
    end
  end

  def pod_for_invoicing_received?
    lrs.present? ? lrs.detect { |lr| !lr.pod_for_invoicing_received? }.blank? : closed?
  end

  def pod_received?
    lrs.present? ? lrs.detect { |lr| !lr.pod_received? }.blank? : closed?
  end

  def epod_received?
    lrs.present? ? lrs.detect { |lr| !lr.epod_received? }.blank? : closed?
  end

  def epod_verified?
    lrs.present? ? lrs.detect { |lr| !lr.epod_verified? }.blank? : closed?
  end

  def pod_applicable?
    delivery?
  end

  def pod_attachments
    attachments.where(document_type: [Attachment::POD_DOCUMENT_TYPE, Attachment::EPOD_DOCUMENT_TYPE])
  end

  def pod_attachment
    pod_attachments.last
  end

  def non_delivery_invoice_trigger_state
    Contract::WHEN_TO_INVOICE_OPTIONS.last if closed?
  end

  def generate_invoices_offline
    trip_order.try(:generate_invoice_offline)
    challan.try(:generate_invoice_offline)
  end

  def get_destination_coordinates
    _destination = nil
    if lane.destination_facility_id.blank? && challan.try(:consignee_address).try(:coordinate).try(:latlng).present?
      _destination = challan.consignee_address.coordinate.latlng.join(",")
    elsif destination_coordinate.try(:latlng).present?
      _destination = destination_coordinate.latlng.join(",")
    end
    return _destination
  end

  def can_show_delivery_appointment?
    shipper = Shipper.find_by_id(shipper_id)
    return false if shipper.blank?
    return false if shipper.try(:appointment_lead_days).to_i < 1
    true
  end

  def add_lrs_and_procure_from_planner(user, lr_ids=[], challan_attrs={})
    Manifest.transaction do
      add_lrs(lr_ids.split(" ").map(&:to_i), user.facility_id) if lr_ids.present?
      create_challan_from_planner(user, challan_attrs) if challan_attrs.present?
      true
    end
  end

  def handle_outsourced_delivery(event_attrs={})
    return unless challan.present? && secondary_service_provider.present?

    Manifest.transaction do
      if requires_outsourced_delivery_lr?
        create_lastmile_transport_orders(event_attrs)
      elsif delivery?
        lrs.map(&:secondary_transport_order).compact.select(&:automatic_charge_computation_required?).map(&:mark_as_not_rated!)
        unless challan.attached_vehicle_order_id.present?
          challan.mark_as_rated!
          update_attributes!(billing_for: CHALLAN)
        end
      end
    end
  end

  def create_challan_from_planner(user, challan_attrs)
    TransportOrder.transaction do
      p_request = procurement_request.presence || build_new_procurement_request
      p_request.update_attributes({can_request_create_responses: false, current_user: user})
      response = p_request.book_response_now(ServiceProvider.find_by_id(challan_attrs[:service_provider_id]))
      if response.present?
        challan = user.company.build_document_from_procurement_response(response)
        challan_attrs = challan_attrs.merge({request_id: response.try(:request_id), due_date: Time.current})
        challan.assign_attributes(challan_attrs)
        challan.create_and_propagate!
      end
    end
  end

  def lane_consider_draft_lr?
    ['Included', 'All'].include?(lane.try(:consider_draft_lr_readable))
  end

  def can_move_to_trip_level_bill?
    lane.trip_level_billing? && self.dispatched? && !trip_order.present? && challan.present? && challan.delivered? && shipper_ids.size == 1
  end

  def destination_facility_category_ids
    lrs.map(&:destination_facility_category_id).uniq
  end

  def origin_facility_category_ids
    lrs.map(&:origin_facility_category_id).uniq
  end

  def manual_move_to_trip_level_billing
    return "Cannot move to Trip Level Billing" unless can_move_to_trip_level_bill?

    Manifest.transaction do
      transfer_lrs_charges_to_trip_order!(self.dispatch_time)
      del_date = challan.delivered_at
      trip_order.update_attributes!(state: TransportOrder::DELIVERED, delivered_at: del_date)

      challan.revenue_contributers.map(&:destroy)
      challan.create_cost_revenue_for_requestable
    end
  end

  def can_move_to_non_trip_level_bill?
    !lane.trip_level_billing? && trip_order.present? && (trip_order.invoice.blank? || trip_order.invoice.editable?)
  end

  def manual_move_to_non_trip_level_billing
    return "Cannot move from Trip Level Billing" unless can_move_to_non_trip_level_bill?

    Manifest.transaction do
      [trip_order.cost_contributers + [trip_order]].flatten.compact.map(&:destroy)
      self.update_attributes(trip_order_id: nil)
      lrs.compact.each do |lr|
        lr.transport_order_extension.update_attributes!(compute_charges: true)
        lr.delete_and_recompute_charges
      end
      challan.create_cost_revenue_for_requestable
    end
  end

  def draft_consignments?
    lrs.detect(&:unconfirmed?).present?
  end

  def draft_consignments
    lrs.select(&:unconfirmed?)
  end

  def cod_amount
    return 0.0 unless delivery?
    @cod_amount ||= lrs.sum{|lr| lr.cod_amount.to_f}.to_f
  end

  def balance_to_pay_amount
    return 0.0 unless delivery?
    @balance_to_pay_amount ||= lrs.sum{|lr| lr.balance_to_pay_amount.to_f}
  end

  def can_force_add_lr?
    return false if lane&.vehicle_request_only?
    return false if is_confirmed? && first_dispatch_date.blank?
    !requires_outsourced_delivery_lr? || !dispatched?
  end

  def is_dock_date_valid?(dock_attrs)
    curr_stop = visible_planned_stops.where(facility_id: dock_attrs[:facility_id]).order(:sequence).first
    return true if curr_stop.blank? || dock_attrs[:act_dock_time].blank?

    prev_stop = curr_stop.previous_stop(dock_attrs[:id])
    entered_dock_time = Time.parse(dock_attrs[:act_dock_time])
    _flag = true

    if curr_stop.act_arrival_time.present?
      _flag = entered_dock_time > curr_stop.act_arrival_time
    elsif prev_stop&.act_departure_time.present?
      _flag = entered_dock_time > prev_stop.act_departure_time
    end

    _flag = _flag && entered_dock_time < curr_stop.act_departure_time if curr_stop.act_departure_time.present?
    _flag
  end

  def record_dock_in(dock_attrs, current_user=nil)
    Manifest.transaction do
      vehicle =  challan.try(:vehicle)
      @dock   = Location.where(facility_id: dock_attrs["facility_id"], name: dock_attrs["dock_number"]).last
      raise ShipxException.new("Dock cannot be blank", self) if @dock .blank?
      dock_attrs = dock_attrs.merge(vehicle_id: vehicle.try(:id), location_id: @dock.try(:id), trip_id: self.id, status: DockRecord::DOCK_IN)
      @dock.record_dock!(dock_attrs, self, current_user)
    end
  end

  def record_docked_event(dock_attrs, current_user=nil)
    Manifest.transaction do 
      raise ShipxException.new("Docked Location cannot be blank", self) if dock_attrs[:facility_id].blank?
      raise ShipxException.new("Date cannot be in Future", self) if Time.parse(dock_attrs[:act_dock_time]) > Time.now
      if is_trip_scheduled?
        raise ShipxException.new("Date should be earlier than current stop's Departure and later than current stop's arrival or previous stop's departure", self) unless is_dock_date_valid?(dock_attrs)
      end
      raise ShipxException.new("Hamali Vendor cannot be blank", self) if self.hamali_service.present? && dock_attrs[:hamali_vendor_id].blank?
      record_docked_event!(dock_attrs, current_user)
    end
  end

  def record_docked_event!(dock_attrs, current_user)
    Manifest.shipx_transaction do 
      self.update_dock_time_on_stop(dock_attrs[:facility_id], dock_attrs[:act_dock_time], dock_attrs[:dock_number], dock_attrs[:hamali_vendor_id])
      self.events.create!(:creator_id => current_user.try(:id),
                          :event_type => Event::DOCKED,
                          :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::DOCKED).try(:id),
                          :occurred_at => dock_attrs[:act_dock_time],
                          :reported_by => current_user.try(:name),
                          :event_location_facility_id => dock_attrs[:facility_id],
                          :description => dock_attrs[:dock_number].present? ? "Docked at #{dock_attrs[:dock_number]}(#{dock_attrs[:description]})" 
                                                                            : dock_attrs[:description]
                         )
    end
  end

  def get_planned_stop_by_facility_id(f_id)
    planned_stops.find_by_facility_id(f_id)
  end

  def update_dock_time_on_stop(f_id, time, dock_number=nil, hamali_vendor_id=nil)
    curr_dock_in_stop = visible_planned_stops.where('(dispatch_pending = ? OR unload_pending = ?) AND service_provider_facility_id = ?', true, true, f_id).sort_by(&:sequence).first
    curr_dock_in_stop.update_attributes!(act_dock_time: time, dock_number: dock_number, hamali_vendor_id: hamali_vendor_id) if curr_dock_in_stop.present?
  end

  def update_dock_out_time_on_stop(planned_stop,f_id, time)
     _time = time.presence || Time.current
     curr_dock_out_stop = planned_stop.blank? ? planned_stops.where('(dispatch_pending = ? OR unload_pending = ?) AND service_provider_facility_id = ? AND visible = ?', false, false, f_id, false).sort_by(&:sequence).last : planned_stop
     curr_dock_out_stop.update_attributes!(act_dock_out_time: _time) if curr_dock_out_stop.present?
  end

  def get_dock_locations(user)
    # dockable_stops = []
    # docked_location_ids = events.where(event_type: Event::DOCKED).map(&:event_location_facility_id).compact
    # docked_cancelled_location_ids = events.where(event_type: Event::DOCK_ASSIGNMENT_CANCELED).map(&:event_location_facility_id).compact
    return [] unless events.where(event_type: Event::DOCKED).where(event_location_facility_id: user.facility_id ).count <= events.where(event_type: Event::DOCK_ASSIGNMENT_CANCELED).where(event_location_facility_id: user.facility_id).count ||
    events.where(event_type: Event::DOCK_OUT).where(event_location_facility_id: user.facility_id ).present?
    #dockable_stops = planned_stops.where(visible: false).to_a
    #dockable_stops << planned_stops.sort_by(&:sequence).detect(&:visible)
    #dockable_stops = dockable_stops.compact.reject{|ps| docked_location_ids.include?(ps.facility_id)}
    #return [] if docked_location_ids.uniq.include?(user.facility_id)
    #dockable_stops.select{|s| user.facility_ids.include?(s.facility_id)}.compact.uniq.map(&:facility).map{|f| [f.name, f.id]}
    [user.facility].compact.uniq.map{|f| [f.name, f.id]}
  end

  def hamali_service
      return @hamali_service if @hamali_service.present?
      hamali_service_name = TranstechHelper.operational_parameter_for(self.service_provider&.id, :hamali_service)
      return nil unless hamali_service_name.present?
      @hamali_service = self.service_provider.all_provided_service_options.select{ |ps| ps.name == hamali_service_name }.first
      @hamali_service
  end

  def get_hamali_vendors(user)
    return [] unless self.hamali_service.present?
    hamali_service_option = self.hamali_service&.service_option
    self.service_provider.vendors_for_service(hamali_service_option, user).map { |v| [v.name, v.id] }
  end

  def fetch_valid_planned_stop(location)
    stops      = planned_stops.select{|ps| [ps.facility_id, ps.service_provider_facility_id].include?(location.try(&:id))}
    valid_stop = [next_planned_stop.try(&:facility_id), next_planned_stop&.service_provider_facility_id].include?(location.try(&:id)) ? next_planned_stop :
                                                                       stops.sort_by(&:sequence).reject(&:visible).select{|ps| [ps.facility_id, ps.service_provider_facility_id].include?(location.try(&:id))}.last
    return valid_stop
  end

  def record_closure_data_on_stop(dest_stop, time, delay_reason_id)
    dest_stop.update_attributes(act_departure_time: time, departure_delay_reason_id: delay_reason_id)
  end

  def is_delay_reason_required?(attrs)
    _stop = fetch_valid_planned_stop(Facility.find_by_id(attrs[:event_location_facility_id]))
    if is_trip_scheduled? && _stop.present?

      is_dept_delay = _stop.curr_departure_time.present? && (Time.parse(attrs[:occurred_at].to_s) > _stop.curr_departure_time + _stop.try(:tolerance_time, schedule_code).to_i.minutes)

      is_arr_delay  = (_stop.curr_arrival_time.present? && _stop.act_arrival_time.present?) ? 
                                  _stop.act_arrival_time > _stop.curr_arrival_time + _stop.try(:tolerance_time, schedule_code).to_i.minutes : false

      return true if is_dept_delay || (is_arr_delay && _stop.try(:arrival_delay_reason_id).blank?)
    end
    false
  end

  def is_closure_delayed?(data)
    return false unless is_trip_scheduled?
    dest_stop = self.planned_stops.last
    return false unless dest_stop.try(&:curr_departure_time).present?
    curr_dept_time = dest_stop.curr_departure_time + dest_stop.try(:tolerance_time, schedule_code).to_i.minutes
    Time.parse(data[:closure_time].to_s) > curr_dept_time
  end

  def delayed?
    return false unless line_haul? || feeder? # for now we will only consider linhaul/feeder will support delayed
    next_stop = next_planned_stop
    return false unless next_stop.present?

    exp = next_stop.exp_arrival_time
    curr = next_stop.act_arrival_time.presence || next_stop.curr_arrival_time
    return false unless exp.present? && curr.present?

    curr > exp + next_stop.tolerance_time(schedule_code).to_i.minutes
  end

  def is_trip_scheduled?
    self.schedule_code.present?
  end

  def is_unload_delay_reason_required?(facility, unload_time, delay_reason_id)
    return false unless is_trip_scheduled?
    _stop = fetch_valid_planned_stop(facility)
    _stop.try(:curr_arrival_time).present? && (_stop.curr_arrival_time+_stop.try(:tolerance_time, schedule_code).to_i.minutes < unload_time) && delay_reason_id.blank?
  end

  def document_types(current_company_id, ignore_status_check=false)
    trip_document_types = Attachment.document_types_for('Trip', current_company_id)
    unless ignore_status_check
      trip_document_types = trip_document_types.reject {|dt| [Attachment::POD_DOCUMENT_TYPE, Attachment::EPOD_DOCUMENT_TYPE].include?(dt) } if pod_attachment.present?
    end
    trip_document_types
  end

  def create_changed_event
    _desc = []
    _desc << "Truck Category changed from #{TruckCategory.find_by_id(truck_category_id_was).try(:name).presence || 'NULL'} to #{TruckCategory.find_by_id(truck_category_id).try(:name).presence || 'NULL'}" if truck_category_id_changed? && !can_change_service
    _desc << "Manifest Type updated #{procurement_type_change[0]} to #{procurement_type_change[1]}" if procurement_type_changed?
    _desc << "Manifest Date updated #{manifest_date_change[0].try(:to_date)} to #{manifest_date_change[1].try(:to_date)}" if manifest_date_changed?
    _desc << "Direct pickup from customer enabled" if direct_pickup_from_customer_changed? && direct_pickup_from_customer
    _desc << "Direct pickup from customer disabled" if direct_pickup_from_customer_changed? && !direct_pickup_from_customer
    create_general_event({description: _desc.join(' ')}, Event::GENERAL) if _desc.present?
  end

  def create_general_event(attrs, event_type=Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => attrs[:creator_id],
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :reported_by => attrs[:reported_by],
                        :description => attrs[:description])
  end

  def is_all_lrs_received_by_consignee?
    lrs.detect{|lr| !lr.received_by_consignee?}.nil?
  end

  def requires_outsourced_delivery_lr?
    outsourced_delivery? &&
       challan.present? && challan.attached_vehicle_order_id.blank? &&
       !challan.market_vehicle? && !challan.trip_level_billing_for_outsourced_delivery?
  end

  def can_enter_lr_number_manualy?
    _service_provider = challan.service_provider if challan.present?

    _provided_service = _service_provider.provided_services.detect { |ps| ps.service_id == lrs.first.try(:service_id) } if _service_provider.present?
    _facilities = [origin_facility, challan.try(:serving_facility_at_origin)].compact

    requires_outsourced_delivery_lr? && lrs.present? && _service_provider.present? &&
    _service_provider.lr_ranges_for(:generation, _facilities, _provided_service.try(:id), [service_provider]).blank? &&
    _service_provider.lr_ranges_for(:validation, _facilities, _provided_service.try(:id), [service_provider]).present?
  end

  def challan_service_provider
    challan.try(:service_provider)
  end

  def challan_service_provider_id
    challan.try(:service_provider).try(:id)
  end

  def challan_service_provider_code
    challan.try(:service_provider).try(:code)
  end

  def challan_service_provider_name
    challan.try(:service_provider).try(:name)
  end

  def received_by_consignee?
    delivery? ? is_all_lrs_received_by_consignee? : closed?
  end

  def generate_pdf_and_send_email(email_ids, current_company, current_user, file_type="ZIP", attachment_as_link=false)
    if file_type == "ZIP"
      generate_pdf_as_zip_and_send_email(email_ids, current_company, current_user, attachment_as_link)
    else
      generate_pdf_no_zip_and_send_email(email_ids, current_company, current_user, attachment_as_link)
    end
  end

  def generate_pdf_as_zip_and_send_email(email_ids, current_company, current_user, attachment_as_link=false)
    attachments = Hash.new

    stringio = Zip::OutputStream.write_buffer do |zio|
      Naturally.sort_by(self.lrs, :number).each do |lr|
        next if lr.unconfirmed? || lr.canceled? || !lr.can_print_lr? || lr.first_step_common_errors(true).present?
        lr.generate_barcode
        print_template_name = lr.print_template(current_company)
        companies = [lr.original_shipper_id, lr.shipper_id, lr.service_provider_id].compact
        file_name ="#{lr.number}.pdf"

        attachments[file_name] = PdfHelper.generate_pdf(print_template_name, lr.print_xml, companies, lr.provided_service_name)

        zio.put_next_entry(file_name)
        zio << attachments[file_name]
      end
    end

    stringio.rewind
    binary_data = stringio.sysread
    zip_name = "TRIP " + self.number + " LR Prints.zip"
    if attachment_as_link
      generate_or_update_lrs_attachment_and_send_email(zip_name, binary_data, email_ids, current_user)
    else
      email_subject = "Trip Number #{self.number} LR Prints"
      content = email_content("email_trip_lrs", self)
      NotificationMailer.mail_with_attachments(self,email_ids, email_subject, content, {zip_name => binary_data}).deliver!
      create_general_event({description: "LR's Prints emailed to: #{email_ids.join(', ')}", reported_by: current_user.name, creator_id: current_user.id })
    end
  end

  def generate_pdf_no_zip_and_send_email(email_ids, current_company, current_user, attachment_as_link=false)
    attachments = Hash.new
    content = ''
    combiner = CombinePDF.new
    Naturally.sort_by(self.lrs, :number).each do |lr|
      next if lr.unconfirmed? || lr.canceled? || !lr.can_print_lr? || lr.first_step_common_errors(true).present?
      lr.generate_barcode
      print_template_name = lr.print_template(current_company)
      companies = [lr.original_shipper_id, lr.shipper_id, lr.service_provider_id].compact
      combiner << CombinePDF.parse(PdfHelper.generate_pdf(print_template_name, lr.print_xml, companies, lr.provided_service_name))
    end
    stringio = Zip::OutputStream.write_buffer do |zio|
      file_name = "TRIP " + self.number + " LR Prints.pdf"
      zio.put_next_entry(file_name)
      zio << combiner.to_pdf
    end
    stringio.rewind
    binary_data = stringio.sysread
    zip_name = "TRIP " + self.number + " LR Prints Consolidated PDF.zip"
    if attachment_as_link
      generate_or_update_lrs_attachment_and_send_email(zip_name, binary_data, email_ids, current_user)
    else
      email_subject = "Trip Number #{self.number} Consolidated LR Prints"
      content = email_content("email_trip_lrs", self)
      NotificationMailer.mail_with_attachments(self,email_ids, email_subject, content, {zip_name => binary_data}).deliver!
      create_general_event({description: "Consolidated LR's PDF emailed to: #{email_ids.join(', ')}", reported_by: current_user.name, creator_id: current_user.id })
    end
  end

  def generate_or_update_lrs_attachment_and_send_email(zip_name, binary_data, email_ids, current_user)
      zip_file = File.open('/tmp/' + zip_name, "wb")
      zip_file.write binary_data
      attachment = add_or_update_bulk_lrs_zip_attachement(zip_file)
      File.delete(zip_file)
      email_subject = "Trip Number #{self.number} LR Prints"
      _trip_lrs_attachment_url = trip_lrs_attachment_url(attachment&.document_url)
      email_content = email_content("email_trip_lrs", self, _trip_lrs_attachment_url) 
      NotificationMailer.mail_with_link_in_body(self, email_ids, email_subject, email_content, _trip_lrs_attachment_url).deliver
      create_general_event({description: "LR's ZIP Attachment generated/updated & emailed to: #{email_ids.join(', ')}", reported_by: current_user.name, creator_id: current_user.id })
  end

  def add_or_update_bulk_lrs_zip_attachement(file)
    Manifest.transaction do
      self.lock!
      attachment = self.attachments.find_or_create_by(document_type: Attachment::LRS_ZIP)
      attachment.document = file
      attachment.save!
      attachment
    end
  end

  def trip_lrs_attachment_url(attachment_uri)
    URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, attachment_uri).to_s  if attachment_uri.present? &&  ShipxConfig::CURRENT_HOST_NAME_HTTPS.present?
  end

  def user_can_email_trip_lrs(user)
    lrs.present? && shipper_ids.size == 1
  end

  def is_pickup_stop_blank?
    manifest_stops.select{|ms| ms.stop_type == ManifestStop::PICKUP}.blank?
  end

  def is_drop_stop_blank? 
    manifest_stops.select{|ms| ms.stop_type == ManifestStop::DROP}.blank?
  end

  def generate_origin_manifest_stop
    _orig_facility = lane.origin_facility if lane.single_pick?
    create_manifest_stop_with_facility_id(_orig_facility, ManifestStop::PICKUP, true) if _orig_facility.present? && is_pickup_stop_blank?
  end

  def generate_destination_manfiest_stop
    _dest_facility = destination_stop&.facility if destination_stop&.manually_added_stop?    
    _dest_facility = lane.destination_facility if _dest_facility.blank? && lane.single_drop?
    create_manifest_stop_with_facility_id(_dest_facility, ManifestStop::DROP, true) if _dest_facility.present? && is_drop_stop_blank?
  end

  def auto_generate_manifest_stops?
    lane.consider_aggregate_stop_distance? && !lane&.vehicle_request_only? && !can_record_google_api_distance?
  end

  def auto_generate_manifest_stops
    generate_all_appropriate_stops(!manually_resequenced?)
    recheck_stop_distance if manifest_stops.present? && !can_record_google_api_distance?
  end

  def recheck_stop_distance(update_rest=false)
    _origin, _destination = trip_origin_destination_for_routing
    last_latlng = _origin
    distance = 0
    manifest_stops.reject(&:is_skipped?).sort_by(&:stop_sequence).each do |ms|
      ms_lat = ms.lat.presence || ms.facility.try(:lat)
      ms_lng = ms.lng.presence || ms.facility.try(:lng)
      if update_rest || ms.distance.to_i == 0
        update_rest = true
        geo_vector_1 = ShipX::GeoVector.new({:lat => last_latlng.first.to_f, :lng => last_latlng.last.to_f})
        geo_vector_2 = ShipX::GeoVector.new({:lat => ms_lat.to_f, :lng => ms_lng.to_f})
        geoarc_distance = ShipX::GeoArc.new(geo_vector_1, geo_vector_2).length.to_f.round(4) * 1000
        distance += (geoarc_distance.presence || 0)
        ms.update_attributes(distance: distance)
      end
      distance = ms.distance
      last_latlng = [ms_lat, ms_lng]
    end 
    true
  end

  def generate_all_appropriate_stops(regenerate_stops=false)
    Manifest.transaction do
      return if can_record_google_api_distance?
      unless lane&.vehicle_request_only?
        if regenerate_stops
          # manifest_stops.destroy_all
          ManifestStop.skip_callback(:destroy, :before, :decrement_positions_on_lower_items)
          manifest_stops.destroy_all
          ManifestStop.set_callback(:destroy, :before, :decrement_positions_on_lower_items)
          self.update_attributes!(manually_resequenced: false)
        end
        return if manifest_stops.present?
        if lane.is_delivery_lane?
          generate_manifest_stops
        elsif lane.is_line_haul_lane?
          generate_origin_manifest_stop
          generate_manifest_stops_from_lane_stops
          generate_destination_manfiest_stop
        elsif lane.is_pickup_lane?
          generate_manifest_stops
        end
      else
        return if manifest_stops.present?
        generate_origin_manifest_stop
        generate_destination_manfiest_stop
      end
    end
  end

  def generate_manifest_stops_from_lane_stops
    stops = intransit_stops.detect(&:manually_added_stop?).present? ? intransit_stops.sort_by(&:sequence) : lane.stop_sequences
    stops.each do |_stop|
      ps = planned_stops.where(facility_id: _stop.facility_id)
      skipped_ps = ps.select(&:is_skipped?)
      is_skipped = lane.circular_route? && ps.count > 1 && skipped_ps.count == 1 && manifest_stops.where(facility_id: _stop.facility_id).present? ? false : ps.first&.is_skipped?
      create_manifest_stop_with_facility_id(_stop.facility_id, nil, nil, nil, is_skipped)
    end
  end

   def add_new_stops_to_manifest_stops(new_facility, before_stop_facility_id, is_destination_stop = false )
     before_manifest_stop = manifest_stops.detect { |ps| ps.facility_id == before_stop_facility_id }
     new_sequence = before_manifest_stop.try(:stop_sequence).to_i + 1

     type = is_destination_stop ? ManifestStop::DROP : nil
    create_manifest_stop_with_facility_id(new_facility.try(:id), type, false, new_sequence)
  end

  def transit_manifest_stops
    manifest_stops.reject{|ms| ms.is_predefined_stop}
  end

  def generate_manifest_stops
    _origin, _destination = trip_origin_destination_for_routing
    lr_origins_map, lr_destinations_map = lrs_grouped_by_origin_and_destination_coordinates
    _waypoints = waypoints_for_routing(_origin, _destination, lr_origins_map, lr_destinations_map)
    _waypoints = sort_waypoints(_origin, _waypoints)

    trip_details = Hash.new
    trip_details[:waypoint_order] = (0.._waypoints.count-1).to_a
    create_manifest_stops_for_routing!(_origin, _destination, _waypoints, lr_origins_map, lr_destinations_map, trip_details, calculate_distance=false)
    trigger_rating_for_manifest
  end

  def sort_waypoints(_origin, _waypoints)
    sorted_waypoints = []
    rest = _waypoints
    reference = _origin
    while(rest.size > 0)
      next_waypoint = rest.size == 1 ? rest.first : find_nearest_waypoint_for(reference, rest)
      sorted_waypoints << next_waypoint
      reference = next_waypoint
      rest = rest - [next_waypoint]
    end
    sorted_waypoints
  end

  def find_nearest_waypoint_for(start_latlng, waypoints_lalng)
    return unless waypoints_lalng.present?
    waypoints_hash = {}
    geo_vector_1  = ShipX::GeoVector.new({:lat => start_latlng.first, :lng => start_latlng.last})
    waypoints_lalng.each do |wp|
      geo_vector_2 = ShipX::GeoVector.new({:lat => wp.first, :lng => wp.last})
      waypoints_hash[ShipX::GeoArc.new(geo_vector_1, geo_vector_2).length] = wp
    end
    waypoints_hash.sort_by{|k,v| k.to_f}.to_h.values.first
  end

  def trigger_rating_for_manifest
    challan.compute_rate_offline if challan.present?
    challan.try(:recompute_distance!) if challan.try(:attached_vehicle_order_id).present?
    trip_order.compute_rate_offline if trip_order.present?
  end

  def can_create_trip_stop?
    lane&.vehicle_request_only? && lane.stop_sequences.present?
  end

  def available_manifest_stop_list
    _list       = [].selectify
    _facilities = []
    _facilities << lane.stop_sequences.map{|ss| ss.facility}
    _facilities.flatten.compact.map{|f| _list << ["#{f.company.name}: #{f.name}", f.id]}
    _list.compact.uniq
  end

  def stop_type_list
    list = [ManifestStop::PICKUP, ManifestStop::DROP]
    list.map{|k| [k.capitalize, k]}
  end

  def create_manifest_stops_with_attrs(attrs)
    Manifest.transaction do
      attrs.to_h.with_indifferent_access.each do |k,v|
        next unless v[:facility_id].present?
        create_manifest_stop_with_facility_id(v[:facility_id], v[:stop_type], v[:is_predefined])
      end
      predefined_drop_stop.try(:move_to_bottom)
      true
    end
  end

  def predefined_pick_stop
    manifest_stops.where(stop_type: ManifestStop::PICKUP, is_predefined_stop: true).first
  end

  def predefined_drop_stop
    manifest_stops.where(stop_type: ManifestStop::DROP, is_predefined_stop: true).last
  end

  def create_manifest_stop_with_facility_id(facility_id, _type=nil, is_predefined=false, sequence = nil, is_skipped = false)
    f=Facility.find_by_id(facility_id)
    ms = manifest_stops.create!(facility_id:    f.id,
                           stop_type:           _type,
                           stop_company:        f.company.name,
                           stop_area:           f.area_and_city,
                           lat:                 f.lat.to_f,
                           lng:                 f.lng.to_f,
                           is_predefined_stop:  is_predefined,
                           is_skipped: is_skipped )
    ms.insert_at(sequence) if sequence.present?
  end


   def create_stops_for_trip(attrs, user=nil)
    return false unless attrs[:new_stop_facility_id].present? && attrs[:subseqeuent_to_stop_id].present?

    stops = planned_stops

    before_stop = stops.detect { |ps| ps.facility_id == attrs[:subseqeuent_to_stop_id].to_i }
    new_facility = Facility.find_by_id(attrs[:new_stop_facility_id])

    subseqeuent_to_facility_id = before_stop.try(:facility_id)

    return false unless before_stop.present? && new_facility.present?

    Manifest.transaction do
      create_intermediate_planned_stops_for_trip(new_facility, before_stop) if !before_stop&.destination?
      create_destination_planned_stops_for_trip(new_facility, before_stop) if before_stop&.destination?
      add_new_stops_to_manifest_stops(new_facility, subseqeuent_to_facility_id, before_stop&.destination?) if manifest_stops.present?
      _description = "New stop added- (#{new_facility.full_name}"+" (#{new_facility.code}))"
      _event_location_facility_id = user.try(:primary_facility).try(:id)
      generate_manifest_event({description: _description, event_location_facility_id: _event_location_facility_id})
    end
  end

  def create_intermediate_planned_stops_for_trip(new_facility, before_stop)
    return unless new_facility.present? && before_stop.present?
    Manifest.transaction do
      new_sequence = before_stop.sequence + 1

      all_stops = planned_stops.sort_by(&:sequence)

      future_stops = all_stops.select { |ps| ps.sequence >= new_sequence }
      if future_stops.first.try(:sequence) == new_sequence
        future_stops.reject(&:destination?).each { |ps| ps.update_attributes!(sequence: ps.sequence + 1) }
      end

      new_stop = planned_stops.create!(sequence: new_sequence,
                            facility_id: new_facility.id,
                            service_provider_facility_id: new_facility.id,
                            visible: true,
                            stop_sequence_id: nil,
                            dispatch_pending: false,
                            unload_pending: false,
                            manually_added_stop: true
                           )

      unless before_stop.visible?
        future_stops.select { |ps| ps.unload_pending? || ps.dispatch_pending? }.map(&:mark_not_available)
        new_stop.mark_available
      end
    end
  end

  def create_destination_planned_stops_for_trip(new_facility, before_stop)
    return unless new_facility.present? && before_stop.present?
    Manifest.transaction do
      new_sequence = PlannedStop::DESTINATION_STOP_SEQUENCE

      all_stops = planned_stops.sort_by(&:sequence)

      other_stops = all_stops.reject(&:destination?)

      current_destination_stop = before_stop
      current_destination_stop_sequence = other_stops&.last&.sequence + 1

      current_destination_stop.update_attributes!(manually_added_stop: true, sequence: current_destination_stop_sequence, dispatch_pending: current_destination_stop.unload_pending?)

      new_stop = planned_stops.create!(sequence: new_sequence,
                            facility_id: new_facility.id,
                            service_provider_facility_id: new_facility.id,
                            visible: true,
                            stop_sequence_id: nil,
                            dispatch_pending: false,
                            unload_pending: false,
                            manually_added_stop: true
                           )

      unless current_destination_stop.visible?
        new_stop.mark_available
      end
      self.update_attributes!(final_destination_facility_id: new_facility.id)
      origin_id = nil
      destination_id = self.try(:final_destination_facility_id)
      if destination_id.present?
        challan.update_consignor_and_consignee_address(origin_id,destination_id) if challan.present?
        trip_order.update_consignor_and_consignee_address(origin_id,destination_id) if trip_order.present?
      end
    end
  end

  def facilities_for_new_stops
     _facilities = service_provider.facilities - planned_stops.map(&:facility)
     _facilities.map { |f| [f.print_name, f.id] }
  end

  def subsequent_to_facilities
    stops = []
    all_stops = planned_stops.sequential
    last_crossed_stop = all_stops.reject(&:visible?).last
    visible_stops = all_stops.select(&:visible?)
    stops += [last_crossed_stop] unless vehicle_reached_at?(visible_stops.first)
    stops += lane.is_round_trip? || !self.challan.present? ? visible_stops.reject(&:destination?) : visible_stops
    stops.compact.select(&:facility).map { |ps| [ps.facility.print_name, ps.facility_id] }
  end

  def vehicle_reached_at?(planned_stop)
    facility_id = planned_stop.try(:facility_id)
    return false unless facility_id.present?
    events.where(event_type: Event::VEHICLE_REACHED, event_location_facility_id: facility_id).exists? ||
      manifest_lrs.detect{ |mlr| ManifestLr::UNLOADED_STATUS_LIST.include?(mlr.status) && mlr.unloaded_at_facility_id == facility_id }.present?
  end

  def delete_manifest_stop(stop_id)
    manifest_stops.find(stop_id).destroy
  end

  def load_packages_by_scan(res, user)
    t0 = Time.now
    attrs = res.map{|_rec| HashWithIndifferentAccess[*_rec.map(&:values).try(:flatten).to_a]}.select{|_rec| _rec[:lr_id].present? && _rec[:package_label].present? }.uniq{|_rec| _rec[:package_label]}
    return if attrs.blank?
    Manifest.transaction do
      lr_pkgs, m_lrs, m_pkgs = {}, manifest_lrs, manifest_lrs.map(&:manifest_packages).flatten.compact
      lrs.map{|lr| lr_pkgs[lr.id] = lr.package_labels.map(&:first)}
      loading_facility = m_lrs.detect{|mlr| mlr.lr_id == attrs.first[:lr_id].to_i}.try(:sub_manifest).try(:entry_facility)
      Rails.logger.info("########## HHT: load_packages_by_scan before updates #{Time.now - t0} #{Time.now}")
      self.lock!
      attrs.each do |_h|
        manifest_lr = m_lrs.detect{|mlr| mlr.lr_id == _h[:lr_id].to_i}
        manifest_lr.load_packages_by_scan(_h[:package_label].to_s.strip, lr_pkgs[_h[:lr_id].to_i], loading_facility, user, m_pkgs) if manifest_lr.present?
      end
      Rails.logger.info("########## HHT: load_packages_by_scan after package updates #{Time.now - t0} #{Time.now}")
      ManifestLr.where(id: m_lrs).select{ |mlr| !mlr.loaded? }.each do |mlr|
        mlr.update_loading_status_by_packages!(loading_facility, user, true)
      end
      Rails.logger.info("########## HHT: load_packages_by_scan after mlr updates #{Time.now - t0} #{Time.now}")
    end
  end

  def unload_packages_by_scan(res, user)
    t0 = Time.now
    attrs = res.map{|_rec| HashWithIndifferentAccess[*_rec.map(&:values).try(:flatten).to_a]}.select{|_rec| _rec[:lr_id].present? && _rec[:package_label].present? }.uniq{|_rec| _rec[:package_label]}
    return if attrs.blank?
    Manifest.transaction do
      lr_pkgs, m_lrs, m_pkgs = {}, manifest_lrs, manifest_lrs.map(&:manifest_packages).flatten.compact
      lrs.map{|lr| lr_pkgs[lr.id] = lr.package_labels.map(&:first)}
      sp_facility_id = get_appropriate_service_provider_facility(user).first

      Rails.logger.info("########## HHT: unload_packages_by_scan before updates #{Time.now - t0} #{Time.now}")
      self.lock!
      attrs.each do |_h|
        manifest_lr = m_lrs.detect{|mlr| mlr.lr_id == _h[:lr_id].to_i}
        manifest_lr.unload_packages_by_scan(_h[:package_label].to_s.strip, lr_pkgs[_h[:lr_id].to_i], sp_facility_id, user, m_pkgs) if manifest_lr.present?
      end
      Rails.logger.info("########## HHT: unload_packages_by_scan after package updates #{Time.now - t0} #{Time.now}")
      ManifestLr.where(id: m_lrs).select{ |mlr| !mlr.unloaded? }.each do |mlr|
          mlr.update_unloading_status_by_package!(mlr.get_unload_facility_for(sp_facility_id), user, true)
        end
      Rails.logger.info("########## HHT: unload_packages_by_scan after mlr updates #{Time.now - t0} #{Time.now}")
      unload_location_id = m_lrs.first.try(:get_unload_facility_for, sp_facility_id).try(:id)
      close!(Time.current,nil,unload_location_id) if self.manifest_lrs.map(&:reload).all?(&:unloaded?) && auto_close_on_unload?(unload_location_id) && !user.facility.can_record_deps_incidents
      Rails.logger.info("########## HHT: unload_packages_by_scan after close #{Time.now - t0} #{Time.now}")
    end
  end

  def change_mlr_exit_facility(lr_ids, exit_facility)
    mlrs_grouped_by_sm = active_manifest_lrs.where(lr_id: lr_ids).group_by(&:sub_manifest)
    return unless mlrs_grouped_by_sm.present? || exit_facility.present?
    Manifest.transaction do
      mlrs_grouped_by_sm.each do |sm, mlrs|
        raise ShipxException.new("Entry facility and Exit facility should not be same.", self) if sm.try(:entry_facility_id) == exit_facility.to_i && !can_entry_exit_facility_be_same?
        sub_manifest = cached_sub_manifests.detect{|l| l.entry_facility_id == sm.entry_facility_id && l.exit_facility_id == exit_facility.to_i }
        if sub_manifest.blank?
          sub_manifest = sub_manifests.create!(number: cached_sub_manifests.last.try(:number).to_i + 1,
                                               entry_facility_id: sm.entry_facility_id,
                                               exit_facility_id: exit_facility,
                                               entry_planned_stop_id: sm.entry_planned_stop_id,
                                               exit_planned_stop_id: sm.exit_planned_stop_id
                                              )
               @cached_sub_manifests = (@cached_sub_manifests.to_a << sub_manifest)
        end
        mlrs.each { |ml| ml.update_attributes!(sub_manifest_id: sub_manifest.id) }
        sm.destroy if sm.manifest_lrs.count == 0
        [ sub_manifest.entry_planned_stop,
          sub_manifest.exit_planned_stop,
          sm.exit_planned_stop ].each do |planned_stop|

          if SidekiqWorker.is_worker_active?(UpdateSubManifestWeightAndVolumeWorker)
            Rails.logger.info("Manifest---change_mlr_exit_facility---UpdateSubManifestWeightAndVolumeWorker---")
            UpdateSubManifestWeightAndVolumeWorker.perform_in(25.seconds, self&.id, planned_stop&.id)
          else
            Rails.logger.info("Manifest---change_mlr_exit_facility---DelayedJob---")
            self.send_later(:update_sub_manifest_weight_and_volume, planned_stop)
          end
        end
      end   
    end
  end

  def delivery_by_package_scan?
    delivery? && lane.delivery_by_package_scan?
  end

  def is_generic_trip?
    return false unless self.procurement_type.present?
    cc = CategoryCode.find_by_name_and_company_id(self.procurement_type, self.service_provider_id)
    cc.present? && cc.is_generic_type?
  end
 
  def is_trip_city_state_valid?
    return true if self.consignor_location_desc.blank? && trip_origin_city.blank? && trip_origin_state.blank?
    return true if self.consignee_location_desc.blank? && trip_destination_city.blank? && trip_destination_state.blank?
    return false if self.consignor_location_desc.present? && (trip_origin_city.blank? || trip_origin_state.blank?)
    return false if self.consignee_location_desc.present? && (trip_destination_city.blank? || trip_destination_state.blank?)
    return false if self.consignor_location_desc != "#{trip_origin_city}, #{trip_origin_state}" ||
                      self.consignee_location_desc != "#{trip_destination_city}, #{trip_destination_state}"
    true
  end

  def manage_by_facility_id
    return lane.origin_facility.check_for_associated_company(service_provider) if lane.try(:origin_facility_id).present? && (lane.single_pick? || lane.circular_route?) && lane.origin_facility.check_for_associated_company(service_provider).present?
    return lane.destination_facility.check_for_associated_company(service_provider) if lane.try(:destination_facility_id).present? && lane.destination_facility.check_for_associated_company(service_provider).present?
    origin_facility_id.presence || final_destination_facility_id.presence || service_provider.try(:primary_facility_id)
  end

  def add_lr_and_procure_from_planner_and_save(current_user, lr_ids, challan)
    Manifest.transaction do
      self.save!
      add_lrs_and_procure_from_planner(current_user, lr_ids, challan)
    end
  end

  def heaviest_load
    return @heaviest_load if @heaviest_load.present?
    @heaviest_load = lrs.sort_by { |lr| lr.chargable_weight_in_kgs.to_f }.last
  end

   def can_be_trailer_unloaded?(user_facility_ids)
     visible_planned_stops.where('(dispatch_pending = ? OR unload_pending = ?) AND service_provider_facility_id IN (?)', true, true, user_facility_ids).present?
   end

   def is_first_mile_or_last_mile_trip?
     (pickup? && !lane.try(:operate_from_pickup_location)) || (delivery? && lane.try(:is_outsourced_delivery_lane))
   end

  def closed_event
    self.events.where(event_type: Event::CLOSED).last
  end

  def event_seal_num
    seal_num = "Seal# #{self.seal_number}"
    seal_num += ", Seal2# #{self.seal_number2}" if  seal_number_count > 1
    seal_num
  end

  def create_transloading_manifest(attrs, user)
    raise ShipxException.new("Please Enter Transloading Location", self) unless attrs[:transloading_location].present?
    transloading_location_city  = attrs[:transloading_location].split(",").first
    transloading_location_state = attrs[:transloading_location].split(",").last.strip

    raise ShipxException.new("Invalid Transloading Location", self) if  City.where(name: transloading_location_city, state: transloading_location_state).blank?

     Manifest.transaction do
       new_trip = Manifest.new(self.attributes.except("id","number","vehicle_number","origin_facility_id","status","trip_origin_city","trip_origin_state","manifest_date","trip_order_id","from_challan_id"))

       new_trip.origin_facility_id = self.origin_facility_id
       new_trip.manifest_date      = Date.current
       new_trip.trip_origin_city  = transloading_location_city
       new_trip.trip_origin_state = transloading_location_state
       new_trip.parent_trip_id = self.id
       new_trip.save!

       _description = "Transloading Trip #{new_trip.number} is created."
      self.create_general_event({description: _description, creator_id: user.try(:id) }, Event::TRANSLOADED)

      new_trip = child_trip
      lr_ids   = added_lrs.map(&:id)

      move_planned_stops(new_trip)
      challan.update_attributes(consignee_address_id: nil, consignee_city: transloading_location_city, consignee_state: transloading_location_state)
      challan.compute_rate_offline

      unload_lrs_for_transloading(added_lrs, user, attrs[:transloading_location])
      new_trip.add_lrs_with_exception(lr_ids, user.facility_id)

      _description = "Transloading Trip created from trip #{number}."
      new_trip.create_general_event({description: _description, creator_id: user.try(:id) })
    end
  end

  def move_planned_stops(new_trip)
    Manifest.transaction do
      planned_stop_ids = self.planned_stops.sort_by(&:sequence).map(&:id)
      planned_stop_ids.each do |pid|
        planned_stop = self.planned_stops.where(id: pid).try(:first)
        new_trip.planned_stops.new(planned_stop.attributes.except('id','manifest_id'))
      end
      new_trip.save!
    end
  end

  def can_lr_be_reloaded?(lr=nil, current_user_facilities=nil)
    return false if !active? || lr.blank? || current_user_facilities.blank?
    return false if lr.current_location_facility_id.blank? || lr.closed? ||
                     !current_user_facilities.include?(lr.current_location_facility)

    unloaded_mlr = manifest_lrs.select { |mlr| mlr.lr_id == lr.id && mlr.unloaded_at_facility_id == lr.current_location_facility_id }.first

    unloaded_mlr.present? && 
      unloaded_mlr.status == ManifestLr::STATUS_UNLOADED && 
      unloaded_mlr.unloaded_at_facility_id != lr.serving_facility_at_destination_id && 
      planned_stops.detect { |ps| ps.visible? && ps.facility_id == unloaded_mlr.unloaded_at_facility_id }.present? &&
      !ManifestLr.in_another_manifest?(lr.id, self.id)
  end

  def reload_lr(lr_id, event_notes, future_unload_facility_id, current_user_facilities=nil)
    return if lr_id.blank? || future_unload_facility_id.blank?
    unloaded_lr = lrs.where(id: lr_id.to_i).first
    return unless can_lr_be_reloaded?(unloaded_lr, current_user_facilities)
    unloaded_mlr = manifest_lrs.select { |mlr| mlr.lr_id == unloaded_lr.id && mlr.unloaded_at_facility_id == unloaded_lr.current_location_facility_id }.first
    return unless unloaded_mlr.present?

    current_location = unloaded_lr.current_location_facility
    Manifest.transaction do
        event_hash = {  description: "Reload LR #{unloaded_lr.number}: " + event_notes.to_s,
                        event_type: Event::GENERAL,
                        event_location: current_location.try(:name),
                        event_location_facility_id: current_location.try(:id)
                     }
        if unloaded_mlr.unloaded_at_facility_id == current_location.try(:id)
          unloaded_lr.update_attributes(current_location_facility_id: nil)

          lr_event_hash = event_hash.merge({ description: "Reloaded to #{self.number}: " + event_notes.to_s,
                                             event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(unloaded_lr.class.name, Event::GENERAL).try(:id)
                                            })
          unloaded_lr.events.create!(lr_event_hash)
          create_general_event(event_hash.merge({eventable_id: self.id}))

          unloaded_mlr.update_attributes!({ unloaded_at_facility_id: nil,
                                            unloaded_at_location: nil,
                                            unloaded_at: nil,
                                            units_unloaded: 0,
                                            units_damaged: 0,
                                            units_short: 0,
                                            unloaded_by_mobile: nil,
                                            status: ManifestLr::STATUS_DISPATCHED
                                          })
          unloaded_mlr.manifest_packages.update_all(unloaded_at: nil, unloader_id: nil, unloading_facility_id: nil, updated_at: Time.current)
          change_mlr_exit_facility([unloaded_lr], future_unload_facility_id)
        end
    end
  end
    
  def can_trasloading_trip_dispacted_from_city(user = nil)
    _facility_ids = user.try(:facility_ids)
    !dispatched? && _facility_ids.present? && user.has_privilege?(:can_create_transloading_trip) && parent_trip.present? && dispatch_pending_facilities(_facility_ids).blank?
  end

  def from_indent?
    challan.present? && challan.requestable.is_a?(Request)
  end

  def find_requestable_of_transloading
    return self if parent_trip.blank?
    _requestable =  parent_trip.challan.try(:requestable)
    _requestable.is_a?(Quote) ? _requestable : self
  end

  def can_eta_be_auto_recomputed?
    ( delivery? || automatic_pickup_eta_computation_required ) && added_lrs.detect{|lr| !lr.can_eta_be_auto_recomputed? }.blank?
  end

  def can_create_outsourced_lr_with_secondary?
    return false unless lane.present?
    shipper_ids.detect { |s_id| !ShipxCustomer.shipx_customer?(s_id) }.blank? || lane.shipper_or_group_at_secondary_level?
  end

  def get_primary_service_provider_for_outsourced_lr_creation
    return (shipper.shipx_customer? ? shipper : service_provider) if service_provider.primary_customers.include?(shipper)
    if shipper.present?
      Company.where(id: shipper.vendor_ids & service_provider.customer_ids).detect(&:shipx_customer?)
    elsif shipper.blank? && potential_shipper_ids_from_lane.present?
      Company.where(id: potential_shipper_ids_from_lane).detect(&:shipx_customer?)
    end
  end

  def shipper_list_for_outsourced_lr_creation(cg_id=nil)
    if cg_id.present?
      c_list = CompanyGroup.find_by_id(cg_id).companies
    elsif shipper.present?
      c_list = shipper.shipx_customer? ? shipper.primary_customers : [shipper]
    end
      c_list.map{|c| ["#{c.name}(#{c.code})", c.id, {"data-eway_req" => c.eway_process_required?}] }.unshift ['Select ', nil, {"data-eway_req" => false}]
  end

  def contract
    trip_order.try(:contract)
  end

  def service_provider_products
    service_provider&.products
  end

  def display_to_ref_or_number
    "#{number}(#{self.class.name})"
  end

  def can_entry_exit_facility_be_same?
    return true unless line_haul?
  end

  def extended_validation_on_create
    ExtensionManager.call_extension(:validate_manifest_on_create, participants, manifest: self, user: get_current_user)
  end

  def extended_validation_on_update
    ExtensionManager.call_extension(:validate_manifest_on_update, participants, manifest: self, user: get_current_user)
  end

  def get_current_user
    return unless Manifest.respond_to?(:stamper_class) && Manifest.stamper_class.respond_to?(:stamper)
    User.find_by_id(Manifest.stamper_class.stamper) if Manifest.stamper_class.stamper.present?
  end

  def self.create_trips_from_trip_planning_integration!(lane, trips_data, facility, manifest_date=Date.today, jobid=nil)
    #---- Sample response input from trip planning adapter
    #trips_data = [{lrs: [{id: 5414, distance: 312807, duration: 21647}, {id: 5410, distance: 404587, duration: 29113} ], vehicle_type: '9 TON Closed', vehicle_number: 'KA01AB1111', distance: 3362955, reference: nil}, 
    #       {lrs: [{id: 5408, distance: 539517, duration: 29682}], vehicle_type: '16 TON Open',  vehicle_number: nil, trip_distance: 3362955, reference: 'TripRef'}
    #  ]
    
    return unless lane.present? && trips_data.present? && facility.present?
    trip_numbers = []
    Manifest.transaction do
      trips_data.each do |trip_data|
        lr_ids = trip_data[:lrs].map{|lr| lr[:id]}
        next unless lr_ids.present?
        manifest = self.create_manifest!(lane, manifest_date, trip_data[:vehicle_type], trip_data[:distance], trip_data[:reference], trip_data[:vehicle_number])
        attrs = {reported_by: lane.service_provider.route_planning_api_integration_class.upcase, description: "LR Added through Route Planning to Trip#: #{manifest.number}"}
        manifest.add_lrs_with_exception(lr_ids, facility.id, nil, attrs)
        manifest.create_manifest_stops_with_sequence(trip_data[:lrs])
        trip_numbers << manifest.number
        manifest
      end
    end
    unassigned_hash = trips_data.try(:first).try(:[], :unassigned_hash)
    unassigned_count = unassigned_hash.try(:count)
    lane.update_attributes!(:route_planning_status => Lane::STATUS_COMPLETED)
    lane.create_general_event({description: "Route Planning Completed (Job id: #{jobid}) and Trips Created - #{trips_data.size} : #{trip_numbers.join(",")} - Unassigned LR's Count: #{unassigned_count}",reported_by: lane.service_provider.route_planning_api_integration_class.upcase})
    if unassigned_hash.present?
      if SidekiqWorker.is_worker_active?(AddLrsRouteFailureEventWorker)
        Rails.logger.info("Manifest---create_trips_from_trip_planning_integration!---AddLrsRouteFailureEventWorker---")
        AddLrsRouteFailureEventWorker.perform_async(lane.id, lane.class.name, unassigned_hash)
      else
        Rails.logger.info("Manifest---create_trips_from_trip_planning_integration!---DelayedJob---")
        Manifest.send_later(:add_lrs_route_failure_event, lane, unassigned_hash)
      end
    end
  end

  def self.add_lrs_route_failure_event(lane, unassigned_hash)
    return unless unassigned_hash.present?
    unassigned_hash.each do |h|
      lr = Lr.find_by_id(h["id"])
      next unless lr.present?
      lr.create_general_event({description: "Route Planning Failed for lane: #{lane.name} - Reason: #{h["reason"]}",reported_by: lane.service_provider.route_planning_api_integration_class.upcase})
    end
  end

  def create_manifest_stops_with_sequence(lrs_details)
    manifest_stops.create!(stop_area:  lane.origin_facility.area_and_city,
                             stop_company: lane.origin_facility.company_name,
                             number_of_consignments: lrs_details.size,
                             stop_type: ManifestStop::PICKUP,
                             facility_id: lane.origin_facility_id,
                             )
    trip_current_eta = nil
    lrs_details.each {|c|
    
      lr = Lr.find_by_id(c[:id])
      _distance, _duration = c[:distance], c[:duration]
      lat, lng = lr.consignee_address.present? ? lr.consignee_address.try(:latlng) : lr.destination_coordinate.try(:latlng)
      manifest_stops.create!(:stop_area => lr.area_and_city(:consignee),
                                    :stop_company => lr.consignee_company_name,
                                    :number_of_consignments => 1,
                                    :stop_type => ManifestStop::DROP,
                                    :transport_order_id => lr.id,
                                    :distance => _distance,
                                    :duration => _duration,
                                    :facility_id => lr.consignee_address_id,
                                    :lat => lat,
                                    :lng => lng)
      if c[:current_eta].present?
        lr.update_attributes(current_eta: c[:current_eta].to_datetime)
        trip_current_eta = [trip_current_eta, c[:current_eta].to_datetime].compact.max
      end
      }
      challan.update_attributes(current_eta: trip_current_eta) if challan.present? && trip_current_eta.present?
  end

  def self.create_manifest!(lane, manifest_date, vehicle_type, distance, reference=nil, vehicle_number=nil)
    return unless lane.present? && manifest_date.present? && vehicle_type.present?

    sp = lane.service_provider
    return unless sp.present?

    stcs = sp.serviced_truck_categories_by_name(vehicle_type)
    stcs = stcs.select { |stc| stc.name.to_s.downcase == vehicle_type.downcase }.presence || stcs if stcs.size > 1 
    truck_category_id = stcs.first&.truck_category_id
    raise ShipxException.new("Invalid truck type: lane #{lane.name} vehicle type #{vehicle_type}", self) unless truck_category_id.present?

    pso_id = lane.default_manifest_service_option_id
    raise ShipxException.new("Unable to determine trip service for lane #{lane.name}", self) unless pso_id.present?
    
    reference_number = reference.present? ? reference : "RoutePlanTrip: " + rand(999999).to_s + Time.current.to_i.to_s 
    sp.manifests.create!(lane_id: lane.id, manifest_date: manifest_date, truck_category_id: truck_category_id, provided_service_option_id: pso_id, reference_number: reference_number, trip_distance: distance.presence || nil, vehicle_number: vehicle_number)
  end

  def is_scan_complete?
    is_scan_complete == true
  end

  def unload_deps_packages_and_remove_deps(labels, lr_id, current_user, deps_type)
   Manifest.transaction do
     if lr_id.present?
      m_lr = manifest_lrs.detect{|mlr| mlr.lr_id == lr_id}
      m_pkgs = manifest_packages.flatten.compact

      sp_facility_id = get_appropriate_service_provider_facility(current_user).first
      labels.map{|l| m_lr.unload_packages_by_scan(l.to_s.strip, m_lr.lr.display_package_items.map(&:label), sp_facility_id, current_user, m_pkgs)} if m_lr.present?
     end

      manifest_deps_packages.where(manifest_id: self.id, lr_id: lr_id, package_label: [labels], deps_type: deps_type).destroy_all if manifest_deps_packages.present?
      mdp = manifest_deps_packages.where(manifest_id: self.id, lr_id: lr_id, deps_type: deps_type)
     
     if deps_type == "Shortage" 
      m_lr.update_unloading_status_by_package!(m_lr.get_unload_facility_for(current_user.facility_id), current_user, true, true, true ) if lr_id.present? && m_lr.present? && !mdp.present? && !m_lr.unloaded?
     end

      manifest_lr_deps_images.where(manifest_id: self.id, lr_id: lr_id, deps_type: deps_type).destroy_all if !mdp.present? && manifest_lr_deps_images.present?
    end
  end

def check_temp_deps(pkg, inc_type, is_manifest_package, lr_id=nil)
  return unless self.manifest_deps_packages.present?
  self.manifest_deps_packages.detect{|di| di.package_label == pkg && di.deps_type == inc_type && di.is_manifest_package == is_manifest_package && di.lr_id == lr_id}
end

def build_manifest_deps_packages_from_unload_manifest(un_known_package_labels=nil, package_labels=nil, damaged_package_labels=nil, deps_images = {}, current_user, trip_scan_complete)
  Manifest.transaction do
    manifest_lrs.map{|mlr| mlr.lr.generate_package_items}  
    if !package_labels.present? && !un_known_package_labels.present? && !damaged_package_labels.present? 
      unloading_facility_id =  visible_planned_stops.first.facility.presence || final_destination_facility_id.presence || current_user.facility_id
      self.close!(Time.current,nil,current_user.facility_id) if trip_scan_complete == "true" && manifest_lrs.map(&:reload).all?(&:unloaded?) && auto_close_on_unload?(unloading_facility_id)
    end
   
    if un_known_package_labels.present?
      un_known_package_labels.each{|pac| self.manifest_deps_packages.create!(package_label: pac, deps_type: DepsIncident::TYPE_EXCESS, is_manifest_package: false) unless self.check_temp_deps(pac, DepsIncident::TYPE_EXCESS, false).present?} 
     
      deps_unidentified_images = deps_images.select { |key, value| key.start_with? "unidentified" } if deps_images.present?
      build_temp_deps_images(deps_unidentified_images, nil, DepsIncident::TYPE_EXCESS)
    end

    if damaged_package_labels.present? 
       _known_packages = self.fetch_active_lrs_for_package_labels(damaged_package_labels, current_user)
       _known_packages.map do |k,v|        
         lr_number = Lr.find_by_id(k.id).try(:number)
         v.each{|pac| self.manifest_deps_packages.create!(lr_id: k.id, package_label: pac, deps_type: DepsIncident::TYPE_DAMAGED, is_manifest_package: true ) unless self.check_temp_deps(pac, DepsIncident::TYPE_DAMAGED, true, k.id).present?}
         
         deps_damaged_images = deps_images.select { |key, value| key.start_with? lr_number } if deps_images.present?
         build_temp_deps_images(deps_damaged_images, k.id, DepsIncident::TYPE_DAMAGED)
       end 
    end  
 
    if package_labels.present?
       _known_packages = self.fetch_active_lrs_for_package_labels(package_labels, current_user)

       _known_packages.map do |k,v|
         a = self.get_appropriate_service_provider_facility(current_user)
         manifest_lr = manifest_lrs.detect{|mlr| mlr.lr_id == k.id} 
         check_user = self.check_user_access(a, manifest_lr, 'unload_trailer_by_package_scan') if manifest_lr.present?
         
         deps_type = (manifest_lr.present? && check_user) ?  "Shortage" : "Excess" 
         lr_number = Lr.find_by_id(k.id).try(:number)
         is_manifest_package = deps_type=="Shortage" ? true : false 

         v.each{|pac| self.manifest_deps_packages.create!(lr_id: k.id, package_label: pac, deps_type: deps_type, is_manifest_package: is_manifest_package ) unless self.check_temp_deps(pac, deps_type, is_manifest_package, k.id).present?}
         deps_known_excess_images = deps_images.select { |key, value| key.start_with? lr_number } if deps_images.present?
         build_temp_deps_images(deps_known_excess_images, k.id, deps_type)
       end 
    end
    self.update_attributes!(is_scan_complete: true) if trip_scan_complete == "true"
  end
end

  def build_temp_deps_images(deps_images, lr_id, deps_type)
    return unless deps_images.present?
    
    temp_deps = manifest_lr_deps_images.detect{|di| di.lr_id == lr_id && di.deps_type == deps_type}
    temp_deps = manifest_lr_deps_images.create!(lr_id: lr_id, deps_type: deps_type) unless temp_deps.present?
    
    deps_images.each{|k,v| temp_deps.attachments.build(:document => self.parse_image_data(v), :document_type => Attachment::DEPS_DOCUMENT_TYPE).save!}
  end

  def clear_manifest_temp_deps_pacakges
    return unless manifest_deps_packages.present?
    manifest_deps_packages.destroy_all

    return unless manifest_lr_deps_images.present?
    manifest_lr_deps_images.destroy_all
  end

  def parse_image_data(base64_image)
    base64_image = base64_image.split(",")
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


  def fetch_active_lrs_for_package_labels(package_labels, current_user)
    _known_packages = {}
      package_labels.each do |pkg|
        lr = Lr.fetch_by_package_label(pkg, current_user.company_id, false )
          if _known_packages.has_key?(lr)
               _known_packages[lr] << pkg 
          else
               _known_packages[lr] = [pkg]
          end 
      end
    return _known_packages.delete_if { |k, v| k.nil? }
  end

  def can_select_trip_for_dock_in?(user)
    curr_stop = visible_planned_stops.sort_by(&:sequence).select{ |stop| stop.dispatch_pending || stop.unload_pending }.first
    c_facility_id    = curr_stop.try(:facility_id)
    c_sp_facility_id = curr_stop.try(:service_provider_facility_id)

    [curr_stop.try(:facility_id), curr_stop.try(:service_provider_facility_id)].include?(user.facility_id) &&
    events.where(event_type: Event::DOCKED).where(event_location_facility_id: [c_facility_id, c_sp_facility_id]).count <=  events.where(event_type: Event::DOCK_ASSIGNMENT_CANCELED).where(event_location_facility_id: [c_facility_id, c_sp_facility_id]).count
  end

  def can_show_dock_out_checklist?(user)
    dock_records.where(facility_id: user.try(:facility_id), status: DockRecord::DOCK_IN).present?
  end

  def send_later_analytics_jobs_for_related_models
    if SidekiqWorker.is_worker_active?(TriggerAnalyticsJobsWorker)
      Rails.logger.info("Manifest---send_later_analytics_jobs_for_related_models---TriggerAnalyticsJobsWorker---")
      TriggerAnalyticsJobsWorker.perform_in(20.seconds, self.id)
    else
      Rails.logger.info("Manifest---send_later_analytics_jobs_for_related_models---DelayedJob---")
      self.send_later(:trigger_analytics_jobs_for_related_models)
    end    
  end

  def trigger_analytics_jobs_for_related_models
    deps_incidents.map(&:trigger_analytics_job)
  end

  def service_order_display_string
    "Manifest: #{number}"
  end

  def freight_charge
    @freight_charge ||= trip_order.present? ? trip_order.freight_charge.to_f : lrs.map(&:freight_charge).map(&:to_f).sum
  end
  
  def total_charge_minus_tax
    @total_charge_minus_tax ||= trip_order.present? ? trip_order.total_charge_minus_tax.to_f : lrs.map(&:total_charge_minus_tax).map(&:to_f).sum
  end

  def revised_route
    stops = manifest_stops.reject(&:is_skipped?).sort_by(&:stop_sequence)
    facilities = stops.map(&:facility)
    route = facilities.map(&:city)
    route.to_sentence
  end

  def skip_selected_stops(attrs, user)
    Manifest.transaction do
     to_be_skipped_manifest_stops = skippable_manifest_stops.where(id: attrs["to_be_skipped_stops"])
     raise ShipxException.new("Please select stops to skip.", self) unless to_be_skipped_manifest_stops.present?
     to_be_skipped_planned_stops  = skippable_stops.select { |stop| to_be_skipped_manifest_stops.map(&:facility_id).include?(stop&.facility_id) }
     to_be_skipped_ms = skippable_manifest_stops.where(facility_id: to_be_skipped_manifest_stops.map(&:facility_id)).all.group_by(&:facility_id)
     unskippable_ps = []
     if lane.circular_route?
      to_be_skipped_ms.each do |facility_id, ms|
        if ms.count > 1 && ([ms.map(&:id) & attrs["to_be_skipped_stops"].map(&:to_i)].flatten.present?)
          ms = ms.sort_by(&:stop_sequence)
          act_to_be_skipped_ms = ms.select { |stop| attrs["to_be_skipped_stops"].map(&:to_i).include?(stop.id) }
          next if act_to_be_skipped_ms.count > 1
          skippable_ps = skippable_stops.select { |stop| stop&.facility_id == facility_id }
          act_to_be_skipped_ms.count == 1 && act_to_be_skipped_ms&.first&.stop_sequence == ms&.first&.stop_sequence ? unskippable_ps << skippable_ps.last : unskippable_ps << skippable_ps.first
        end
      end
    end
     if to_be_skipped_manifest_stops.present? && to_be_skipped_planned_stops.present?
      to_be_skipped_manifest_stops.update_all(is_skipped: true)
      to_be_skipped_planned_stops = to_be_skipped_planned_stops - unskippable_ps
      create_stop_skip_event(to_be_skipped_planned_stops, user)
      to_be_skipped_planned_stops.each { |stop| stop.skip }
     end
    end
  end

  def can_show_skip_stop_check_box?(manifest_stop)
    !manifest_stop&.is_skipped? && unloadable_manifest_lrs_count_at([manifest_stop&.facility_id]).zero? &&
    origin_stop&.facility_id != manifest_stop&.facility_id && destination_stop&.facility_id != manifest_stop&.facility_id
  end

  def can_create_or_add_lr_on_trip(current_user)
    current_user&.facility_ids.include?(visible_planned_stops.sort_by(&:sequence).first.try(:facility_id))
  end

  memoize :pickup_vehicle_number

  def mark_lr_as_direct_delivery(attrs, user)
    Manifest.transaction do
       mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == attrs["lr_id"].to_i }
       return unless mlr.present?
       raise ShipxException.new("Unable to Mark as Direct Delivery", self) unless mlr.present? && ManifestLr::ACTIVE_STATUS_LIST.include?(mlr.status) && can_mark_lr_as_direct_delivery?(mlr&.lr_id)
       line_haul_sub_manifest = mlr.sub_manifest
       lr           = mlr.lr

       delivery_sub_manifest                           = get_sub_manifest(lr, lr&.delivery_branch_facility_id, true, attrs[:manifest][:is_direct_pickup_lr])
       delivery_sub_manifest.original_exit_facility_id = line_haul_sub_manifest.exit_facility_id
       delivery_sub_manifest.save!
       mlr.update_attributes!(sub_manifest_id: delivery_sub_manifest.id) if delivery_sub_manifest.present?

       _description = attrs[:manifest][:notes].present? ? "Lr #{lr&.number} marked as direct delivery - (#{attrs[:manifest][:notes]})" : "Lr #{lr&.number} marked as direct delivery"
       create_general_event({description: _description, creator_id: delivery_sub_manifest.updater_id })
       create_event_for_direct_delivery(lr, user, attrs)
    end
  end

  def create_event_for_direct_delivery(lr, user, attrs)
    lr.events.create!(creator_id: user.try(:id),
                      event_type: Event::DIRECT_DELIVERY,
                      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::DIRECT_DELIVERY).try(:id),
                      occurred_at: Time.current,
                      event_location: user.facility.try(:full_name),
                      description: attrs[:manifest][:notes].present? ? "Marked as direct delivery in trip# #{self.number} - (#{attrs[:manifest][:notes]})" : "Marked as direct delivery in trip# #{self.number}",
                      event_location_facility_id: user.facility_id)
  end

  def cancel_lr_direct_delivery(attrs)
     Manifest.transaction do
       mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == attrs["lr_id"].to_i }
       raise ShipxException.new("Unable to Cancel Direct Delivery", self) unless mlr.present? && can_cancel_direct_delivery_for(mlr.lr) && ManifestLr::ACTIVE_STATUS_LIST.include?(mlr.status)
       delivery_sub_manifest = mlr.sub_manifest
       lr           = mlr.lr

       line_haul_sub_manifest   = get_sub_manifest(lr, delivery_sub_manifest&.original_exit_facility_id)
       mlr.update_attributes!(sub_manifest_id: line_haul_sub_manifest.id) if line_haul_sub_manifest.present?
       _mlr = active_manifest_lrs.detect { |mlr| mlr.sub_manifest_id == delivery_sub_manifest&.id }
       delivery_sub_manifest.destroy unless _mlr.present?

       lr.create_general_event({description: "Direct Delivery Canceled in trip# #{self.number} ", creator_id: mlr&.updater_id })
       create_general_event({description: "Direct Delivery Canceled For Lr #{lr&.number}", creator_id: mlr&.updater_id })
    end
  end

  def can_mark_lr_as_direct_delivery?(lr_id)
    return false unless line_haul_or_feeder? && lr_id.present?
    mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == lr_id }
    return false unless mlr.present?
    sub_manifest = mlr&.sub_manifest
    lr           = mlr&.lr
    !lr&.unloaded?(self.id) && !sub_manifest&.marked_as_direct_delvery? && lr&.outsourced_from_lr.blank? && lr.is_drop_to_door?
  end

  def marked_lr_as_direct_delivery?(lr_id)
    return false unless line_haul_or_feeder?
    mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == lr_id }
    mlr&.sub_manifest&.marked_as_direct_delvery?
  end

  def is_direct_pickup_lr?(lr_id)
    return false unless line_haul_or_feeder?
    mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == lr_id }
    mlr&.sub_manifest&.is_direct_pickup?
  end

  def can_record_direct_delivery_for(lr)
    return false unless line_haul_or_feeder?
    mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == lr&.id }
    return false unless mlr&.sub_manifest&.marked_as_direct_delvery?

    actual_stop = planned_stops.sort_by(&:sequence).detect { |sp| sp.facility_id == mlr&.sub_manifest&.original_exit_facility_id }
    prev_stop   = actual_stop&.previous_stop(self.id)
    actual_stop&.origin? ? !actual_stop&.visible? : !prev_stop&.visible?
  end

  def can_cancel_direct_delivery_for(lr)
    return false unless line_haul_or_feeder? && lr.present?
    mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == lr&.id }
    return false unless mlr&.sub_manifest&.marked_as_direct_delvery?

    actul_stop = planned_stops.sort_by(&:sequence).detect { |sp| sp.facility_id == mlr&.sub_manifest&.original_exit_facility_id }
    actul_stop&.visible?
  end

  def can_do_direct_delivery?(lr_id, facility_ids)
    _mlrs = not_attempted_active_manifest_lrs.eager_load([:sub_manifest, :lr])
    _mlrs = _mlrs.where(lr_id: lr_id).where(sub_manifests: { exit_facility_id: facility_ids, marked_as_direct_delvery: true })
    _mlrs.present?
  end

  def operation_type
    operation_type = case
                  when pickup?               then "pickup"
                  when delivery?             then "delivery"
                  when feeder?               then "feeder"
                  when non_feeder_line_haul? then "linehaul"
                end
  end

  def can_add_lrs_after_dispatch?
    dispatched? && active? && !is_generic_trip? && is_out_for_pickup?
  end

  def approval_and_execution_tasks
    return [] unless ct_tasks.present?
    ct_tasks.select{ |t| t.task_type&.category_code&.name != "Tracking" }
  end

  def save_device_token!(device_token = nil)
    return unless device_token.present?
    return if device_tokens.include?(device_token)
    self.device_tokens << device_token
    save!
  end

  def delete_device_token!(device_token = nil)
    return unless device_token.present? && device_tokens.include?(device_token)
    self.device_tokens.delete(device_token)
    save!
  end

  def send_push_notification_to_android_app(msg, priority= 'high', app_name= "delivery_partner_app", title ='Shipx Notification')
    return unless device_tokens.present?
    return unless msg.present? 
    app_info = Rails.application.config.app_info.send(app_name)
    fcm_server_key = app_info[:fcm_server_key]
    raise ShipxException.new("Cannot send push notification, FCM server key not found", self) unless fcm_server_key.present?
    fcm_client = FCM.new(fcm_server_key) # set your FCM_SERVER_KEY
    options = {
                priority: priority,
                data:
                {
                  message: msg
                },
                notification:
                {
                  title: title,
                  body: msg,
                  sound: "default"
                }
              }
    # device_tokens is an [Array of registration ids up to 1000]
    responses = []

    # A registration ID looks something like: “dAlDYuaPXes:APA91bFEipxfcckxglzRo8N1SmQHqC6g8SWFATWBN9orkwgvTM57kmlFOUYZAmZKb4XGGOOL9wqeYsZHvG7GEgAopVfVupk_gQ2X5Q4Dmf0Cn77nAT6AEJ5jiAQJgJ_LTpC1s64wYBvC”
    device_tokens.each do |registration_id|
     response = fcm_client.send(registration_id, options)
     responses << response
    end

    responses
  end

  def last_vehicle_inspection_response
    subscribed_vehicle = challan&.vehicle&.subscribed_vehicle_for(service_provider_id)
    return nil unless subscribed_vehicle.present?
    CheckListResponseHeader.last_checklist_response_for("Vehicle Onboarding", subscribed_vehicle)
  end

  def record_complete_scan_for_manifest_stop(attrs, current_user=nil)
    Manifest.transaction do
      planned_stop = planned_stops.detect { | ps| ps.facility_id == attrs[:unloaded_at_facility_id].to_i }
      
      return unless planned_stop.present?
      planned_stop.update_attributes!(is_scan_complete: true)
    
      @sm_lrs = sub_manifests_for_user(current_user, :exit).where(exit_facility_id: planned_stop&.facility&.id).map(&:lrs).flatten 
      @scanned_lrs = consignment_scanning_audits.where(scanned_at_facility: planned_stop&.facility&.id).map(&:lr).flatten
      @pending_lrs = @sm_lrs - @scanned_lrs

      total_lrs_count =  @sm_lrs.flatten.count 
      pending_lrs_count = @pending_lrs.count
      scanned_lrs_count = @scanned_lrs.count

      if @pending_lrs.present?
        @pending_lrs.map(&:id).each do |plr|
          consignment_scanning_audits.create!(user_id: current_user.id, lr_id: plr, manifest_stop_id: planned_stop.id, status: ConsignmentScanningAudit::STATUS_MISSED_SCAN, scanned_at_facility: nil, scanned_time: nil) 
        end 
      end

      event_attrs= {}
      event_attrs[:description] = "LRs Scanning is completed for #{planned_stop.facility.name}"+ " Pending Lrs: #{pending_lrs_count}, Scanned Lrs: #{scanned_lrs_count}" 
      event_attrs[:creator_id] = current_user

      create_general_event(event_attrs)
    end
  end

  def is_valid_for_lr_sort?(current_user)
    next_planned_stop = visible_planned_stops.sort_by(&:sequence).detect{|ps| ps.unload_pending == true}
    
    (line_haul?) && sub_manifests_for_user(current_user, :exit).present? && current_user.facilities.include?(next_planned_stop&.facility) && next_planned_stop.present? && !next_planned_stop&.is_scan_complete?
  end

  def vendor_name
    challan = self.challan
    challan.contract.try(:vendor_name)
  end

  def vendor_code
    challan = self.challan
    challan.contract.try(:vendor_code)
  end

  def trip_details2_xml(manifest)
    Rails.logger.info("KUBER manifest in kuber_details2_xml method:  #{manifest.inspect}")
  
    manifest_methods = [:id, :number, :manifest_date, :lane_id, :lane_name, :vehicle_number, :origin_facility_id, :service_provider_id, :service_provider_name, :status, :creator_id, :is_delivery_to_customer, :truck_category_id, :truck_category_name, :is_confirmed, :shipper_id, :shipper_name, :trip_origin_city, :trip_destination_city]
  
    lr_methods = [:id, :number, :readable_status, :request_id, :provided_service_name, :service_provider_id, :ref1, :ref2, :service_code, :delivery_vehicle_number, :tracking_hash, :original_shipper_name, :original_shipper_code, :shipper_name, :shipper_code, :consignor_company_id, :consignor_company_name, :consignor_address_id, :consignor_facility_name, :consignor_facility_code, :consignor_address_line1, :consignor_address_line2, :consignor_city, :consignor_state, :consignor_pin, :consignor_phone, :serving_facility_at_origin_id, :consignee_company_id, :consignee_company_name, :consignee_name, :consignee_address_id, :consignee_facility_name, :consignee_facility_code, :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state, :consignee_pin, :consignee_phone, :serving_facility_at_destination_id, :total_charge_in_float, :weight, :weight_measure, :volume, :volume_measure, :chargable_weight, :number_of_items, :delivered_at, :delivered_at_location, :delivered_to_contact_name, :last_event_at, :ready_for_pickup_at, :created_at, :dispatch_date, :dispatch_hold_status, :dispatch_hold_release_date, :original_eta, :current_eta, :pickup_branch_code, :delivery_branch_code, :pickup_branch_facility_name, :delivery_branch_facility_name, :notes, :pickup_notes, :delivery_notes, :reason_for_delay_text, :number_of_items_short, :number_of_items_damaged, :number_of_items_delivered, :tracking_status, :invoice_number, :tracking_hash_url, :delivery_ref1, :delivery_ref2, :delivery_ref1_type, :delivery_ref2_type, :delivery_verification_code, :number_of_packages, :consignee_lat, :consignee_lng]

  challan_methods = [:id, :number, :service_provider_id, :service_provider_name, :service_provider_code, :vehicle_number, :readable_state, :request_id, :shipper_code, :shipper_name, :driver1_name, :driver1_mobile_number, :driver2_name, :driver2_mobile_number, :weight, :weight_measure, :truck_category_id,:truck_category_name, :created_at, :requestable_number, :number_of_pieces, :lr_contents_count, :is_closed, :tracking_hash_url, :chargable_weight, :volume_measure, :volume]
  
    consignment_invoice_methods = [:id, :invoice_number, :delivery_order_number, :invoice_date, :weight, :weight_measure, :eway_bill_number, :consolidate_eway_bill_number, :eway_bill_expiry_date, :eway_bill_status, :exempt_eway_bill_process]

    _challan_proc = Proc.new do |op, rec|
      op[:builder].tag!(:vehicle_type, rec.truck_category.try(:id))
    end

    lr_contents_methods = [:id, :lr_id, :product_name, :units, :uom, :length, :width, :height, :created_at, :unit_type, :is_delivered, :request_id, :product_id, :inventory_reference, :weight_input, :weight_measure, :volumetric_weight_input, :volumetric_weight_input_measure]

    products_methods = [:id, :shipper_id, :name, :uom, :length, :width, :height, :unit_type, :unit_weight, :unit_weight_measure, :notes, :product_category_id, :display_name, :active, :uom_can_be_overridden]

    Rails.logger.info("KUBER show manifest values  #{manifest.inspect}")
    Rails.logger.info("KUBER check condition: #{manifest.is_a?(Lr)}") 

    manifest.to_xml(
      only: [],
      methods: manifest_methods,
      root: :trip,
      include: {
        challan: {
          only: [],
          methods: challan_methods,
          procs: _challan_proc
        },
        lrs: {
          only: [],
          methods: lr_methods,
          include: {
            consignment_invoice: {
              only: [],
              methods: consignment_invoice_methods
            },
            lr_contents: {
              only: [],
              methods: lr_contents_methods,
              include: {
                product: {
                  only: [],
                  methods: products_methods
                }
              }
            }
          }
        }
      }
    )
  end

  def ils_details2_xml(manifest)
    Rails.logger.info("ILS manifest in ils_details2_xml method:  #{manifest.inspect}")
    manifest_methods = [:id, :number, :manifest_date, :lane_id, :lane_name, :total_chargable_weight_in_kgs, :status, :dispatch_time, :vehicle_number, :origin_facility_id, :service_provider_id, :status, :creator_id, :is_delivery_to_customer, :truck_category_id, :trip_order_id, :last_event_type, :is_confirmed, :shipper_id, :trip_origin_city, :trip_destination_city, :billing_for, :parent_trip_id, :direct_pickup_from_customer]
    lr_methods = [:id, :number, :readable_status, :is_full_load, :request_id, :provided_service_name, :service_provider_id, :ref1, :ref2, :service_code, :delivery_vehicle_number, :tracking_hash, :original_shipper_name, :original_shipper_code, :shipper_name, :shipper_code,
      :consignor_company_id, :consignor_company_name, :consignor_address_id, :consignor_facility_name, :consignor_facility_code, :consignor_address_line1, :consignor_address_line2, :consignor_city, :consignor_state, :consignor_pin, :consignor_phone, :serving_facility_at_origin_id,
      :consignee_company_id, :consignee_company_name, :consignee_name, :consignee_address_id, :consignee_facility_name, :consignee_facility_code, :consignee_address_line1, :consignee_address_line2, :consignee_city, :consignee_state, :consignee_pin, :consignee_phone, :serving_facility_at_destination_id, :consignment_value_in_float, :total_charge_in_float,  :weight, :weight_measure, :volume, :volume_measure, :chargable_weight, :number_of_items, :delivered_at, :delivered_at_location, :delivered_to_contact_name, :last_event_at, :ready_for_pickup_at, :created_at, :ils_lr_create_date, :low_date, :high_date,
      :dispatch_date, :dispatch_hold_status, :dispatch_hold_release_date, :original_eta, :current_eta, :pickup_branch_code, :delivery_branch_code, :pickup_branch_facility_name, 
      :delivery_branch_facility_name, :notes, :pickup_notes, :delivery_notes, :reason_for_delay_text, :number_of_items_short, :number_of_items_damaged, :number_of_items_delivered, :tracking_status, 
      :invoice_number, :tracking_hash_url, :balance_to_pay_amount, :cod_amount, :cod_payment_details, :delivery_ref1, :delivery_ref2, :delivery_ref1_type, :delivery_ref2_type, :delivery_verification_code, :risk_at, 
                  :number_of_packages, :consignee_lat, :consignee_lng, :temperature_required]
    challan_methods = [:id, :number, :service_provider_id, :service_provider_name, :service_provider_code, :vehicle_number, :readable_state, :request_id, :ils_provided_service_name, :shipper_code, :shipper_name,
                       :driver1_name, :driver1_mobile_number, :driver2_name, :driver2_mobile_number, 
                       :odometer_start, :odometer_end, :total_charge, :total_advance_paid, :is_full_load, :vehicle_arrived_at, :delivered_at_location, :truck_category_id, :service_provider_id, :distance, :consignor_company_name, :consignor_city, :consignor_state, :consignor_pin, :consignor_phone, :consignee_company_name, :consignee_city, :consignee_state, :consignee_pin, :consignee_phone, :payment_mode, :weight, :weight_measure, :delivered_at, :last_event_at, :shipper_id, :invoice_number, :fleet_owner, :dispatch_date, :original_eta, :requestable_pickup_at, :current_eta, :created_at, :requestable_number,  :number_of_pieces, :lr_contents_count, :is_secondary, :parent_lr_id, :from_challan_id, :service_lane_id, :attached_vehicle_id, :is_closed, :creator_id, :state, :attr_vehicle_number, :distance_ran, :is_creation_form, :tracking_hash_url, :truck_category_name, :ready_for_pickup_at, :chargable_weight, :volume_measure, :volume,  ]
    consignment_invoice_methods = [:id, :invoice_number, :delivery_order_number, :invoice_date, :weight, :weight_measure, :eway_bill_number, :consolidate_eway_bill_number, :eway_bill_expiry_date, :eway_bill_status, :exempt_eway_bill_process]
    _challan_proc = Proc.new do |op, rec|
                      op[:builder].tag!(:vehicle_type, rec.truck_category.try(:id))
                      charges = rec.charge_line_items.where('total_charge <> 0')
                      charges.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: [:description, :total_charge, :is_tax_line], root: :charges)
                    end
    lr_contents_methods = [:id, :lr_id, :product_name, :units, :uom, :length, :width, :height, :created_at, :unit_type, :is_delivered, :request_id, :product_id, :inventory_reference, :weight_input, :weight_measure, :volumetric_weight_input, :volumetric_weight_input_measure ]  
    products_methods = [:id, :shipper_id, :name, :uom, :length, :width, :height, :unit_type, :unit_weight, :unit_weight_measure, :notes, :product_category_id, :display_name , :active, :uom_can_be_overridden ]
    Rails.logger.info("ILS show manifest values  #{manifest.inspect}")
    Rails.logger.info("ILS check condition: #{manifest.is_a?(Lr)}") 
    unless manifest.is_a?(Lr)
      manifest.to_xml(
        only: [],
        methods: manifest_methods,
        root: :trip,
        include: {
          challan: {
            only: [],
            methods: challan_methods,
            procs: _challan_proc
          },
          lrs: {
            only: [],
            methods: lr_methods,
            include: {
              consignment_invoice: {
                only: [],
                methods: consignment_invoice_methods
              },
              lr_contents: {
                only: [],
                methods: lr_contents_methods,
                include: {
                  product: {
                    only: [],
                    methods: products_methods
                  }
                }
              }
            }
          }
        }
      )
    else
      manifest.to_xml(
        only: [],
        methods: lr_methods,
        root: :lr,
        include: {
          challan: {
            only: [],
            methods: challan_methods,
            procs: _challan_proc
          },
          consignment_invoice: {
            only: [],
            methods: consignment_invoice_methods
          },
          lr_contents: {
            only: [],
            methods: lr_contents_methods,
              include: {
                product: {
                  only: [],
                  methods: products_methods,
                }
              }
          }
      }
    )
    end
  end

  def aysnc_confirm_draft_lrs(lr_ids, params)
    success_list = []
    error_list = []

    lr_ids.each do |lr_id|
      begin
        lr = Lr.lock.find_by_id(lr_id)

        unless lr
          Rails.logger.warn("LR not found for id: #{lr_id}")
          error_list << "LR not found for ID #{lr_id}"
          next
        end

        # Prevent duplicate LR number generation
        if  lr&.number.present? && lr.number != "draft" && lr.number.match?(/\d/)
          Rails.logger.warn("Duplicate LR number creation detected: #{number} (LR ID: #{lr_id})")
          error_list << "Duplicate LR creation number: #{number} for LR ID #{lr_id}"
          next
        end

        # # Skip if LR already confirmed (based on events)
        # if lr&.events&.exists?(event_type: "CONFIRMED")
        #   Rails.logger.info("Skipping LR #{lr.id} — already confirmed (event_type: CONFIRMED), number: #{lr.number}")
        #   next
        # end

        number = params["#{lr_id}_number".to_sym]
        weight = params["#{lr_id}_weight".to_sym]
        units = params["#{lr_id}_units".to_sym]
        eway_bill_number = params["#{lr_id}_eway_bill_number".to_sym]
        consolidate_eway_bill_number = params["#{lr_id}_consolidate_eway_bill_number".to_sym]
        eway_expiry_date = params["#{lr_id}_eway_expiry_date".to_sym]

        attrs_hash = {
          number: number,
          weight: weight,
          provided_service_option_id: params[:provided_service_option_id],
          should_generate_lr_number: params[:should_generate_lr_number],
          truck_category_id: params[:truck_category_id],
          secondary_service_provider_id: params[:secondary_service_provider_id]
        }

        attrs_hash[:weight_updated_manually] = true if lr.weight != weight

        Lr.transaction do
          Rails.logger.info("Inside this method aysnc_confirm_draft_lrs: #{lr&.inspect}")
          lr.lr_contents&.first&.update_attributes(units: units) if lr&.consignment_invoice&.present? && units.present?
          if lr.consignment_invoice.present?
            lr.consignment_invoice&.first&.update_attributes(eway_bill_number: eway_bill_number) if eway_bill_number.present?
            lr.consignment_invoice&.first&.update_attributes(consolidate_eway_bill_number: consolidate_eway_bill_number) if consolidate_eway_bill_number.present?
            lr.consignment_invoice&.first&.update_attributes(eway_bill_expiry_date: eway_expiry_date) if eway_expiry_date.present?
          else
            Rails.logger.warn("Consignment invoice not found for LR ID #{lr_id}")
          end

          lr.update_volume
          lr.confirm_lr_new_transaction(attrs_hash.with_indifferent_access)

          success_list << lr.reload.try(:number)
          Rails.logger.info("LR confirmed successfully: #{lr.number}")
        end

      rescue => e
        Rails.logger.error("Error confirming LR #{lr_id}: #{e.message}")
        Rails.logger.error(e.backtrace.join("\n"))
        error_list << "Error confirming LR #{lr_id}: #{e.message}"
      end
    end

    Rails.logger.info("Async confirm draft LRs completed. Success: #{success_list.join(', ')}") unless success_list.empty?
    Rails.logger.warn("Async confirm draft LRs encountered errors: #{error_list.join(', ')}") unless error_list.empty?
    # 🚨 Raise exception if any errors occurred
    raise StandardError, "Errors occurred during LR confirmation: #{error_list.join('; ')}" unless error_list.empty?
  end

  def send_success_webhook
    DealerportalWebhookIntegration.send_success(self)
  end

  private
  def validate_for_generic_data
    return unless lane.present?
    errors.add(:base, "INVALID DATA : #{self.is_generic_trip? ? 'Trip Type' : 'Lane'} is generic but #{self.is_generic_trip? ? "Lane" : "Trip Type"} is not generic") if self.is_generic_trip? ^ lane.is_generic_lane?
  end

  def first_step_vendor_charge_for_ptl_trip_lr_is_valid?(lr)
    sec_lr = lr.secondary_transport_order
    return true if sec_lr.blank?
    sec_lr.try(:first_step_rated?) || sec_lr.try(:attached_vehicle_order_id).present?
  end

  def set_estimated_and_current_time_from_manifest_date
    if SidekiqWorker.is_worker_active?(RecomputeEstimatedAndCurrentTimeWorker)
      Rails.logger.info("Manifest---set_estimated_and_current_time_from_manifest_date---RecomputeEstimatedAndCurrentTimeWorker---")
      RecomputeEstimatedAndCurrentTimeWorker.perform_async(self.id, self.class.name)
    else
      Rails.logger.info("Manifest---set_estimated_and_current_time_from_manifest_date---DelayedJob---")
      self.send_later(:recompute_estimated_and_current_time_from_manifest_date)
    end
  end

  def recompute_estimated_and_current_time_from_manifest_date
    _origin_stop = planned_stops.where(sequence: PlannedStop::ORIGIN_STOP_SEQUENCE).first
    _dest_stop   = planned_stops.where(sequence: PlannedStop::DESTINATION_STOP_SEQUENCE).first
    _intermediate_stops = planned_stops.where('sequence not in (?)',[PlannedStop::ORIGIN_STOP_SEQUENCE, PlannedStop::DESTINATION_STOP_SEQUENCE]).all

    if _origin_stop.present?
      _origin_stop.update_attributes(exp_arrival_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                                     exp_departure_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                                     exp_dock_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_docking_time, manifest_date),
                                     curr_arrival_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                                     curr_departure_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                                     curr_dock_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_docking_time, manifest_date))
    end
    if _dest_stop.present?
      _dest_stop.update_attributes(exp_arrival_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                                   exp_departure_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                                   exp_dock_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_docking_time, manifest_date),
                                   curr_arrival_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                                   curr_departure_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                                   curr_dock_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_docking_time, manifest_date))
    end
    _lane_stops = lane_stop_sequences
    _intermediate_stops.sort_by { |s| s.sequence.to_i }.each do |_stop|
      stop_seq = _lane_stops.detect {|ss| ss.facility_id == _stop.facility_id}
      _lane_stops = _lane_stops - [stop_seq] if stop_seq.present?
      _stop.update_attributes(exp_arrival_time: stop_seq.try(:stop_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                              exp_departure_time: stop_seq.try(:stop_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                              exp_dock_time: stop_seq.try(:stop_schedule, schedule_code).try(:scheduled_docking_time, manifest_date),
                              curr_arrival_time: stop_seq.try(:stop_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                              curr_departure_time: stop_seq.try(:stop_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                              curr_dock_time: stop_seq.try(:stop_schedule, schedule_code).try(:scheduled_docking_time, manifest_date))
    end

  end

  def update_trip_distance(trip_details)
    if lane.origin_facility_id.present? && lane.destination_facility_id.present?
      update_attributes!(trip_distance: trip_details[:total_trip_distances])
    else
      update_attributes!(trip_distance: trip_details[:total_trip_distances].to_i - trip_details[:total_waypoint_distance].to_i)
    end
  end

  def trip_origin_destination_for_routing

    _origin, _destination = trip_origin_destination_facility_or_coordinate

    _origin = challan.try(:transport_order_extension).try(:consignor_lat_lng).presence || _origin.try(:latlng)
    farthes_lat_lng = challan.farthest_destination_lat_lng.presence  if challan.respond_to?(:farthest_destination_lat_lng)
    _destination = farthes_lat_lng || challan.try(:transport_order_extension).try(:consignee_lat_lng).presence|| _destination.try(:latlng)

    [_origin.presence, _destination.presence]
  end

  def trip_origin_destination_facility_or_coordinate
    [origin_facility, final_destination_facility] if lane.blank?

    _origin = _destination = nil

    if lane.single_pick? || lane.circular_route?
      _origin = lane.origin_facility.presence || origin_facility.presence
    end

    if lane.single_drop? || lane.circular_route?
      _destination = lane.destination_facility.presence || final_destination_facility.presence
    end

    if _origin.blank? # multi pick single/multi drop
      _origin = challan.try(:consignor_address).presence || origin_facility.presence || lane.origin_coordinate.presence
    end

    if _destination.blank? # single/multi pick multi drop
      _destination = challan.try(:consignee_address).presence || final_destination_facility.presence || lane.destination_coordinate.presence
    end

    [_origin, _destination]
  end

  def lrs_grouped_by_origin_and_destination_coordinates
    lr_origins_map = {}
    lr_destinations_map = {}
    lrs.each do |lr|
      origin = lr.origin_coordinate.try(:latlng).presence
      destination = lr.try(&:transport_order_extension).try(&:consignee_lat_lng).presence || lr.destination_coordinate.try(:latlng).presence
      if origin.present?
        lr_origins_map[origin] ||= []
        lr_origins_map[origin] << lr
      end
      if destination.present?
        lr_destinations_map[destination] ||= []
        lr_destinations_map[destination] << lr
      end
    end
    [lr_origins_map, lr_destinations_map]
  end

  def waypoints_for_routing(_origin, _destination, lr_origins_map, lr_destinations_map)
    waypoints = []
    waypoints += lr_origins_map.keys - [_origin] unless lane.single_pick? && lane.non_origin_pickup_points.blank?
    waypoints += lr_destinations_map.keys - [_destination] unless lane.single_drop? && lane.non_destination_drop_points.blank?
    waypoints.uniq
  end

  def create_origin_manifest_stop_for_routing!(_origin, lr_origins_map, pre_define_stop=true)
    orig_lrs = lr_origins_map[_origin].presence || []
    if lane.try(:single_pick?) || orig_lrs.size == 0
      orig_lr = orig_lrs.first
      orig_area = orig_lr.try(:area_and_city, :consignor).presence ||  lane.origin_coordinate.try(:area_and_city)
      orig_company = orig_lr.try(:consignor_company_name) || lane.origin_facility.try(:company_name).presence || service_provider_name
      manifest_stops.create!(stop_area: orig_area,
                             stop_company: orig_company,
                             number_of_consignments: orig_lrs.size,
                             stop_type: ManifestStop::PICKUP,
                             facility_id: orig_lr.try(:consignor_address_id).presence || lane.origin_facility_id,
                             lat: orig_lr.try(:origin_coordinate).try(:lat).try(:to_f).presence || lane.origin_coordinate.try(:lat).try(:to_f),
                             lng: orig_lr.try(:origin_coordinate).try(:lng).try(:to_f).presence || lane.origin_coordinate.try(:lng).try(:to_f),
                             is_predefined_stop: pre_define_stop)
    else
      orig_lrs.each do |lr|
        manifest_stops.create!(:stop_area => lr.area_and_city(:consignor),
                            :stop_company => lr.consignor_company_name,
                            :number_of_consignments => 1,
                            :stop_type => ManifestStop::PICKUP,
                            :transport_order_id => lr.id,
                            :facility_id => lr.consignor_address_id,
                            :lat => lr.origin_coordinate.try(:lat).try(:to_f),
                            :lng => lr.origin_coordinate.try(:lng).try(:to_f),
                            :is_predefined_stop => pre_define_stop)
      end
    end
  end

  def create_destination_manifest_stop_for_routing!(_destination, lr_destinations_map, distance, duration, pre_define_stop=true)
    dest_lrs = lr_destinations_map[_destination].presence || []
    if lane.try(:single_drop?) || dest_lrs.size == 0
      dest_lr = dest_lrs.first
      dest_area = dest_lr.try(:area_and_city, :consignee).presence ||  lane.destination_coordinate.try(:area_and_city)
      dest_company = dest_lr.try(:consignee_company_name).presence || lane.destination_facility.try(:company_name).presence || service_provider_name
      manifest_stops.create!(stop_area: dest_area,
                             stop_company: dest_company,
                             number_of_consignments: dest_lrs.size,
                             stop_type: ManifestStop::DROP,
                             distance: distance,
                             duration: duration,
                             facility_id: dest_lr.try(:consignee_address_id).presence || lane.destination_facility_id,
                             lat: dest_lr.try(:destination_coordinate).try(:lat).try(:to_f).presence || lane.destination_coordinate.try(:lat).try(:to_f),
                             lng: dest_lr.try(:destination_coordinate).try(:lng).try(:to_f).presence || lane.destination_coordinate.try(:lng).try(:to_f),
                             is_predefined_stop: pre_define_stop)                           
    else
      dest_lrs.each do |lr|
        manifest_stops.create!(:stop_area => lr.area_and_city(:consignee),
                            :stop_company => lr.consignee_company_name,
                            :number_of_consignments => 1,
                            :stop_type => ManifestStop::DROP,
                            :transport_order_id => lr.id,
                            :distance => distance,
                            :duration => duration,
                            :facility_id => lr.consignee_address_id,
                            :lat => lr.destination_coordinate.try(:lat).try(:to_f),
                            :lng => lr.destination_coordinate.try(:lng).try(:to_f),
                            :is_predefined_stop => pre_define_stop)
      end
    end
  end

  def create_manifest_stops_for_routing!(_origin, _destination, _waypoints, lr_origins_map, lr_destinations_map, trip_details, calculate_distance=true, pre_define_stop=false)
    create_origin_manifest_stop_for_routing!(_origin, lr_origins_map, true)
    accumulated_distance = 0
    accumulated_duration = 0

    (trip_details[:waypoint_order].presence || []).each_with_index do |value, i|
      _waypoint = _waypoints[value]
      if calculate_distance
        _distance, _duration = trip_details[:trip_details][value].values_at(:distance, :duration)
        accumulated_distance += _distance.to_i
        accumulated_duration += _duration.to_i
      end
      pickup_lrs = lr_origins_map[_waypoint].presence || []
      drop_lrs = lr_destinations_map[_waypoint].presence || []

      pickup_lrs.each do |lr|
        manifest_stops.create!(:stop_area => lr.area_and_city(:consignor),
                            :stop_company => lr.consignor_company_name,
                            :number_of_consignments => 1,
                            :stop_type => ManifestStop::PICKUP,
                            :transport_order_id => lr.id,
                            :distance => accumulated_distance,
                            :duration => accumulated_duration,
                            :facility_id => lr.consignor_address_id,
                            :lat => lr.origin_coordinate.try(:lat).try(:to_f),
                            :lng => lr.origin_coordinate.try(:lng).try(:to_f),
                            :is_predefined_stop => pre_define_stop)
      end

      drop_lrs.each do |lr|
        manifest_stops.create!(:stop_area => lr.area_and_city(:consignee),
                            :stop_company => lr.consignee_company_name,
                            :number_of_consignments => 1,
                            :stop_type => ManifestStop::DROP,
                            :transport_order_id => lr.id,
                            :distance => accumulated_distance,
                            :duration => accumulated_duration,
                            :facility_id => lr.consignee_address_id,
                            :lat => lr.destination_coordinate.try(:lat).try(:to_f),
                            :lng => lr.destination_coordinate.try(:lng).try(:to_f),
                            :is_predefined_stop => pre_define_stop)
      end
    end
    total_distance = trip_details[:total_trip_distances].to_f * 1000
    total_duration = trip_details[:total_trip_duration].to_f
    create_destination_manifest_stop_for_routing!(_destination, lr_destinations_map, total_distance, total_duration, true)
  end

  def pickup_stops
    @pickup_stops ||= manifest_stops.select(&:pickup?).sort_by(&:stop_sequence)
  end

  def drop_stops
    @drop_stops ||= manifest_stops.select(&:drop?).sort_by(&:stop_sequence)
  end

  def pickup_stop_for(lr)
    return nil unless lr.present?
    pickup_stops.detect { |ms| ms.match_by_id?(lr) }.presence ||
      pickup_stops.detect { |ms| ms.match_by_pickup_area?(lr) }
  end

  def drop_stop_for(lr)
    return nil unless lr.present?
    drop_stops.detect { |ms| ms.match_by_id?(lr) }.presence ||
      drop_stops.detect { |ms| ms.match_by_drop_area?(lr) }
  end

  def pickup_stop_sequence_for(lr)
    pickup_stop_for(lr).try(:stop_sequence).presence || 0
  end

  def drop_stop_sequence_for(lr)
    drop_stop_for(lr).try(:stop_sequence).presence ||
      drop_stops.reject(&:transport_order_id).last.try(:stop_sequence) || 99999
  end

  def pickup_distance_for(lr)
    pickup_stop_for(lr).try(:distance_in_kms)
  end

  def drop_distance_for(lr)
    drop_stop_for(lr).try(:distance_in_kms)
  end

  def pickup_expected_for(lr)
    pickup_stop_for(lr).try(:expected_to_reach_at)
  end

  def drop_expected_for(lr)
    drop_stop_for(lr).try(:expected_to_reach_at)
  end

  def has_stops?
    @has_stops = manifest_stops.present? if @has_stops.nil?
    @has_stops
  end

  def sorted_lrs_print(lrs, print_type=:dispatch)
    sorted_lrs = lrs.sort_by { |lr| print_sort_value_for(print_sorter, lr) }
    return (print_type == :load && has_stops?) ? sorted_lrs.reverse : sorted_lrs
  end

  def print_sorter
    return :created unless has_stops?
    lane.try(:single_pick?) ? :drop_stop_sequence : :pickup_stop_sequence
  end

  def print_sort_value_for(sorter, lr)
    case sorter
    when :pickup_stop_sequence then pickup_stop_sequence_for(lr).to_i
    when :drop_stop_sequence then drop_stop_sequence_for(lr).to_i
    when :stop_sequence then drop_stop_sequence_for(lr).to_i
    else manifest_lrs.detect{ |mlr| mlr.lr_id == lr.id }.try(:created_at) || Time.current
    end
  end

  def added_lrs_sorted_by_pickup
    return added_lrs.sort_by { |lr| pickup_stop_sequence_for(lr) } if has_stops?
    _origin, _destination = trip_origin_destination_facility_or_coordinate
    _origin = _origin.coordinate if _origin.is_a?(Facility)
    added_lrs.sort_by { |lr| _origin.try(:p2p_distance_to, lr.origin_coordinate).to_i }
  end

  def added_lrs_sorted_by_drop
    return added_lrs.sort_by { |lr| drop_stop_sequence_for(lr) } if has_stops?
    _origin, _destination = trip_origin_destination_facility_or_coordinate
    _destination = _destination.coordinate if _destination.is_a?(Facility)
    added_lrs.sort_by { |lr| _destination.try(:p2p_distance_to, lr.destination_coordinate).to_i }
  end

  def sorted_added_lrs_by_drop_from(current_coordinate)
    return added_lrs.sort_by { |lr| drop_stop_sequence_for(lr) } if has_stops?
    if service_provider.compute_google_based_eta?
      sorted_lrs = added_lrs_sorted_by_drop_by_google_from(current_coordinate)
    else
      sorted_lrs = added_lrs_sorted_by_drop_by_p2p_from(current_coordinate)
    end
    sorted_lrs
  end


  def added_lrs_sorted_by_drop_by_p2p_from(current_coordinate)
    origin = current_coordinate
    remain_lrs = added_lrs
    sorted_lrs =[]
    while remain_lrs.size > 0
      nearest_lrs = remain_lrs.group_by(&:destination_coordinate).sort_by { |dest, lrs| origin.try(:p2p_distance_to, dest).to_i }.to_h.values.first
      origin = nearest_lrs.last.destination_coordinate
      sorted_lrs.push(nearest_lrs)
      remain_lrs -= nearest_lrs
    end
    sorted_lrs.flatten
  end

  def added_lrs_sorted_by_drop_by_google_from(current_coordinate)
    origin = current_coordinate.try(:latlng)
    _origin, _destination = trip_origin_destination_facility_or_coordinate
    destination = _destination.try(:latlng)
    lrs = added_lrs.group_by{ | l| l.destination_coordinate.try(:latlng)} 
    lrs.delete(origin)
    stop_points = lrs.keys
    gdirection = MultiDirectionCoder.directions(origin, destination, stop_points, service_provider.try(:id))
    order_list = gdirection[:waypoint_order]
    res = {}
    lrs.each_with_index {|(k,v),index| res.store(order_list[index], v)}
    sorted_lrs = res.sort_by{ |k,v| k}.to_h.values.flatten
  end

  def check_for_existing_active_challans
    
    return unless challan.present?
    #return if service_option.try(:service).try(:name).in?("Convoy-Rail")
    #updated code chaged here
    service_names = ["Convoy-Rail", "Convoy-Rail-CONVOY-TRAIN", "Own Power", "TRI_P", "TRI_P-CONV_OY", "Own Power-SURFACE", "RAIL"]
    # service_names = ["Convoy-Rail", "Own Power", "TRI_P", "TRI_P-CONV_OY", "Own Power-SURFACE"]
    Rails.logger.info "check_for_existing_active_challans >>> service_names #{service_option.try(:service).inspect} manifests: #{self.inspect}"
    return if service_option.try(:service).try(:name).in?(service_names)
  
    #return if service_option.try(:service).try(:name).in?("Convoy-Rail","Own Power", "TRI_P", "TRI_P-CONV_OY", "Own Power-SURFACE")
    
    if challan.is_a?(Challan)
    active_challans = challan.active_challans_for_vehicle unless outsourced_delivery? 
    end
    if active_challans.present?
      requestable_numbers = active_challans.map(&:procured_for).compact.uniq.join(", ")
      raise ShipxException.new("Already trip(s) active for vehicle: #{requestable_numbers}", self)
    end
  end

  def recompute_eta_from_intransit?
    active?
  end

  def remaining_pickup_facilities
    return nil unless dispatched? # consider all if not dispatched
    @remaining_pickup_facilities ||= visible_planned_stops.select(&:pickup_point?).map(&:facility_id).presence || []
  end

  def remaining_drop_to_facilities
    remaining_drop_facilities if line_haul?
  end

  def remaining_drop_facilities
    @remaining_drop_facilities ||= visible_planned_stops.select(&:drop_point?).map(&:facility_id).presence || []
  end

  def dispatch_facility_list(sp_facility_ids=[])
    visible_planned_stops.select { |s| s.dispatchable?(sp_facility_ids) }
      .map{|ps| [ps.facility.try(:show_name, service_provider_id), ps.facility_id,
                     {"data-curr_disp_time" => ps.try(:expected_dispatch_time, schedule_code).presence || 0,
                      "data-require_reason" => ps.try(:requires_dispatch_delay_reason?, schedule_code)
                      }]}
      .selectify('Facility')
  end

  def skippable_stops
    visible_planned_stops.intermediate.select(&:skippable?)
  end

  def skippable_manifest_stops
    manifest_stops.where(is_skipped: [false, nil], number_of_consignments: [0, nil])
  end

  def dispatch_pending_facilities(sp_facility_ids=[])
    visible_planned_stops.select { |s| s.dispatchable?(sp_facility_ids) }.map(&:facility_id)
  end

  def unload_pending_facilities(sp_facility_ids=[])
    visible_planned_stops.select { |s| s.unloadable?(sp_facility_ids) }.map(&:facility_id)
  end

  def create_planned_stops
    Manifest.transaction do
      create_origin_planned_stop!
      create_intermediate_planned_stops!
      create_destination_planned_stop!
      next_planned_stop.try(:mark_initial_availability)
    end
  end

  def create_origin_planned_stop!
    return unless lane.present? && lane.origin_facility_id.present? && (lane.single_pick? || lane.circular_route?)
    planned_stops.create!(sequence: PlannedStop::ORIGIN_STOP_SEQUENCE,
                          facility_id: lane.origin_facility_id,
                          service_provider_facility_id: origin_facility_id.presence || lane.origin_facility_id,
                          visible: true,
                          stop_sequence_id: nil,
                          dispatch_pending: false,
                          unload_pending: false,
                          curr_arrival_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                          exp_arrival_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                          curr_departure_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                          exp_departure_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                          curr_dock_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_docking_time, manifest_date),
                          exp_dock_time: lane.try(:origin_schedule, schedule_code).try(:scheduled_docking_time, manifest_date)
                         )

  end

  def create_intermediate_planned_stops!
    sequence = 10
    lane_stop_sequences.each do |stop|
      next unless stop.try(:facility).present?
      planned_stops.create!(sequence: sequence,
                            facility_id: stop.facility_id,
                            service_provider_facility_id: get_sp_facility_id_for_stop(stop),
                            visible: true,
                            stop_sequence_id: stop.id,
                            dispatch_pending: false,
                            unload_pending: false,
                            curr_arrival_time: stop.try(:stop_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                            exp_arrival_time: stop.try(:stop_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                            curr_departure_time: stop.try(:stop_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                            exp_departure_time: stop.try(:stop_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                            curr_dock_time: stop.try(:stop_schedule, schedule_code).try(:scheduled_docking_time, manifest_date),
                            exp_dock_time: stop.try(:stop_schedule, schedule_code).try(:scheduled_docking_time, manifest_date)
                           )
      sequence += 10
    end
  end

  def get_sp_facility_id_for_stop(stop)
    sp_facility = stop.facility.try(:facility_for, service_provider_id)
    sp_facility = origin_facility if origin_facility_id.present? &&
                                      (sp_facility.blank? ||
                                        (sp_facility.id == stop.facility_id && sp_facility.company_id != service_provider_id))
    sp_facility.try(:id)
  end

  def create_destination_planned_stop!
    if lane.try(:destination_facility).present?
      planned_stops.create!(sequence: PlannedStop::DESTINATION_STOP_SEQUENCE,
                            facility_id: lane.destination_facility_id,
                            service_provider_facility_id: (final_destination_facility_id.presence || lane.destination_facility_id),
                            visible: true,
                            stop_sequence_id: nil,
                            dispatch_pending: false,
                            unload_pending: false,
                            curr_arrival_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                            exp_arrival_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                            curr_departure_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                            exp_departure_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                            curr_dock_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_docking_time, manifest_date),
                            exp_dock_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_docking_time, manifest_date)
                           )
    elsif lane.try(:origin_facility_id).present? && lane.circular_route?
      planned_stops.create!(sequence: PlannedStop::DESTINATION_STOP_SEQUENCE,
                            facility_id: lane.origin_facility_id,
                            service_provider_facility_id: (origin_facility_id.presence || lane.origin_facility_id),
                            visible: true,
                            stop_sequence_id: nil,
                            dispatch_pending: false,
                            unload_pending: false,
                            curr_arrival_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                            exp_arrival_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_arrival_time, manifest_date),
                            curr_departure_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                            exp_departure_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_departure_time, manifest_date),
                            curr_dock_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_docking_time, manifest_date),
                            exp_dock_time: lane.try(:destination_schedule, schedule_code).try(:scheduled_docking_time, manifest_date)
                           )
    end
  end

  def lane_stop_sequences
    return @lane_stop_sequences.sort_by(&:position) unless @lane_stop_sequences.nil?
    @lane_stop_sequences = lane.present? ? lane.stop_sequences.includes(:stop_schedules).sort_by(&:position) : []
  end

  def origin_stop
    @origin_stop ||= planned_stops.detect { |ps| ps.sequence == PlannedStop::ORIGIN_STOP_SEQUENCE }
  end

  def destination_stop
    @destination_stop ||= planned_stops.detect { |ps| ps.sequence == PlannedStop::DESTINATION_STOP_SEQUENCE }
  end

  def intransit_stops
    if lane&.vehicle_request_only?
      @intransit_stops ||= manifest_stops.reject(&:is_predefined_stop?)
    elsif manifest_stops.blank? || line_haul?
      @intransit_stops ||= planned_stops.reject { |ps| [PlannedStop::ORIGIN_STOP_SEQUENCE, PlannedStop::DESTINATION_STOP_SEQUENCE].include?(ps.sequence) }
    else
      @intransit_stops = []
    end
    @intransit_stops
  end

  def barcode_base_name
    "Manifest_Barcode_#{id}_#{number}"
  end

  def set_status_as_active
    self.status = ACTIVE if self.status.blank?
  end

  def manifest_create_event
    generate_manifest_event({event_type: Event::CREATED, description: "#{self.class.name} - #{self.number} #{Event::CREATED}"})
  end

  # Old dynamic finder (no longer supported in Rails 5)
  def generate_manifest_event_old_code(attrs={})
    self.events.create!(:event_type => attrs[:event_type].presence || Event::GENERAL,
                      :description => attrs[:description].presence || nil,
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name("Manifest", attrs[:event_type].presence || Event::GENERAL).try(:id),
                      :creator_id => self.creator.try(:id),
                      :updater_id => self.creator.try(:id),
                      :occurred_at => attrs[:occurred_at].presence || Time.current,
                      :event_location_facility_id => attrs[:event_location_facility_id].presence || nil)
  end

  # New Rails-5 style syntax
  def generate_manifest_event(attrs = {})
    event_type = attrs[:event_type].presence || Event::GENERAL

    event_master_record = EventMasterRecord.find_by(
      entity_type: "Manifest",
      name: event_type
    )

    self.events.create!(
      event_type: event_type,
      description: attrs[:description].presence,
      event_master_record_id: event_master_record.try(:id),
      creator_id: self.creator.try(:id),
      updater_id: self.creator.try(:id),
      occurred_at: attrs[:occurred_at].presence || Time.current,
      event_location_facility_id: attrs[:event_location_facility_id].presence
    )
  end

  def set_origin_and_destination_facilities
    if lane.present? && service_provider.present?
      org_coordinate   = self.is_generic_trip? ? City.find_by_name(self.trip_origin_city).try(:coordinate)
                                               : lane.origin_coordinate
      dest_coordinate  = self.is_generic_trip? ? City.find_by_name(self.trip_destination_city).try(:coordinate)
                                               : lane.destination_coordinate
      self.origin_facility_id, self.final_destination_facility_id =
                service_provider.serving_facilities(lane.origin_facility, lane.destination_facility, org_coordinate, 
                                                      dest_coordinate, nil, only_ship_from=false, only_ship_to=false, deliver_from_pickup_for_same_state=true)
      self.is_delivery_to_customer = lane.customer_delivery?
    end
    true
  end

  def default_manifest_number
    "M#{self.id}"
  end

  def set_number_if_empty
    if self.number.blank?
      self.number = (origin_facility.present? && origin_facility.next_manifest_number_for(service_provider_id)) ||
                      (service_provider.present? && service_provider.next_manifest_number) ||
                      default_manifest_number
      self.save!
    end
  end

  def set_service_option_if_empty
    if service_option.blank?
      self.service_option_id = ProvidedServiceOption.find_by_id(provided_service_option_id).try(:service_option_id) if provided_service_option_id
      self.service_option_id ||= Service.ftl_service.service_options.select(&:normal?).first.try(:id)
    end
  end

  def set_service_option
    if can_change_service && (provided_service_option_id != provided_service_option.try(:id))
      provided_service_option_was = provided_service_option.try(:name)
      self.service_option_id = ProvidedServiceOption.find_by_id(provided_service_option_id).try(:service_option_id) if provided_service_option_id
      self.service_option_id ||= Service.ftl_service.service_options.select(&:normal?).first.try(:id)
      self.can_change_service = nil
      self.save!
      create_general_event({description: "Service option changed from #{provided_service_option_was} to #{provided_service_option.try(:name)}", creator_id: updater_id }) if provided_service_option_was != provided_service_option.try(:name)
    end
  end

  def set_final_destination_facility_if_empty
    if attr_destination_facility_id.present?
      attr_destination_facility = Facility.find_by_id(attr_destination_facility_id)
      if origin_facility.present? && attr_destination_facility.present? &&
        origin_facility.company_id == attr_destination_facility.company_id # NOTE hack, ie, is same company
        self.final_destination_facility_id = attr_destination_facility_id
      else
        self.destination_vendor_facility_id = attr_destination_facility_id
        self.destination_vendor_id = attr_destination_facility.company_id
        self.final_destination_facility_id = origin_facility_id
      end
    else
      self.final_destination_facility_id = origin_facility_id
    end
  end

  def procurement_weight_for_empty_manifest
    weight = truck_category.try(:max_weight) if is_full_load && truck_category.present?
    weight.to_f
  end

  def is_full_load
    service_option.present? ? service_option.service&.is_full_load : truck_category.present?
  end

  def cluster(lrs)
    return [] unless lrs.present?

    if service_provider.try(:require_clustering?) && lrs.size < 200
      lr_hash = {}
      clusterpoints = nil ;
      if (lane.try(:is_pickup_lane))
        clusterpoints = lrs.map do |lr| 
          lr_hash[lr.id] = lr
          ShipX::ClusterPoint.new( lr.id, lr.current_geo_vector.lat, lr.current_geo_vector.lng , lr.weight_in_kgs )
        end
      else
        clusterpoints = lrs.map do |lr| 
          lr_hash[lr.id] = lr
          ShipX::ClusterPoint.new( lr.id, lr.destination_geo_vector.lat, lr.destination_geo_vector.lng , lr.weight_in_kgs )
        end
      end
      cg = ShipX::ClusterGenerator.new

      lane_planning    = lane.lane_planning_attribute
      truck_max_wt     = lane_planning.try(:truck_category).try(:max_weight).to_f * 1000
      clust_rad        = lane_planning.try(:cluster_radius)

      max_weight = !truck_max_wt.to_f.zero? ? truck_max_wt : 2000
      max_radius = !clust_rad.to_f.zero? ? clust_rad : 10

      clusters = cg.cluster(clusterpoints, {:max_weight => max_weight, :max_radius=>max_radius})
      clusters.each_index do |i| 
        c = clusters[i]
        c.points.each do |p| 
          lr_hash[p.id].cluster_id = i
        end
      end
      lr_hash.clear

=begin
      pincodes = [nil] + lrs.map(&:consignee_pin).map{ |p| p.presence && p[0..2] }.uniq.compact.sort
      lrs.each do |lr|
        lr.cluster_id = "c-#{pincodes.index(lr.consignee_pin[0..2]).to_i.to_s.rjust(2,'0')}"
      end
=end
      lrs = lrs.sort_by(&:cluster_id)
    end

    lrs
  end

  def cached_sub_manifests
    return @cached_sub_manifests if @cached_sub_manifests.present?
    @cached_sub_manifests = sub_manifests.order(:number).all
  end

  def get_sub_manifest(lr, exit_facility_id=nil, only_direct_delivery = false, is_direct_pickup_lr = false)
    return nil unless lr.present?
    Manifest.transaction do
      manually_added_stops = visible_planned_stops.select(&:manually_added_stop?).map(&:facility_id)
      entry_point = lane.entry_point(lr,manually_added_stops)
      raise ShipxException.new("Entry facility and Exit facility should not be same.", self) if entry_point == exit_facility_id.to_i && !can_entry_exit_facility_be_same?
      if exit_facility_id.present? && only_direct_delivery
        exit_point = exit_facility_id
      else
        exit_point = exit_facility_id.presence || lane.exit_point(lr, entry_point,manually_added_stops)
        exit_point = planned_stops.detect { | ps| ps.facility_id == exit_point.to_i }.try(:service_provider_facility_id).presence
        exit_point = (lane.destination_facility_id.presence || lane.origin_facility_id.presence || final_destination_facility_id) if exit_point.blank?
      end

      if lane.is_round_trip? && delivery?
        entry_planned_stop = visible_planned_stops.sort_by(&:sequence).detect{|ps| ps.facility_id == entry_point}
        exit_planned_stop  = visible_planned_stops.sort_by(&:sequence).reverse.detect{|ps| ps.facility_id == exit_point}
      else
        entry_planned_stop = visible_planned_stops.sort_by(&:sequence).detect{|ps| ps.facility_id == entry_point}
        exit_planned_stop  = visible_planned_stops.sort_by(&:sequence).detect{|ps| ps.facility_id == exit_point}
      end
      sub_manifest = cached_sub_manifests.detect { |sm| sm.entry_facility_id == entry_point && sm.exit_facility_id == exit_point && (only_direct_delivery ? sm.marked_as_direct_delvery? : !sm.marked_as_direct_delvery?) &&
      (is_direct_pickup_lr ? sm.is_direct_pickup? : !sm.is_direct_pickup? ) }
      unless sub_manifest.present?
        sub_manifest = sub_manifests.create!(number: cached_sub_manifests.last.try(:number).to_i + 1,
                                             entry_facility_id: entry_point,
                                             exit_facility_id: exit_point,
                                             entry_planned_stop_id: entry_planned_stop.try(:id),
                                             exit_planned_stop_id: exit_planned_stop.try(:id),
                                             marked_as_direct_delvery: only_direct_delivery,
                                             is_direct_pickup: is_direct_pickup_lr
                                            )
       @cached_sub_manifests.to_a << sub_manifest
       @cached_sub_manifests.reload
      end
      return sub_manifest
    end
  end

  def get_unload_discrepancy(lr, lrs_with_discrepancy)
    return nil unless lr.present? && lrs_with_discrepancy.present?
    lrs_with_discrepancy.to_h.detect { |k, v| k.to_i == lr.id }.try(:last)
  end

  def get_unload_delivery_with_exception(lr, lrs_delivery_with_exception)
    return nil unless lr.present? && lrs_delivery_with_exception.present?
    lrs_delivery_with_exception.to_h.detect { |k, v| k.to_i == lr.id }.try(:last)
  end

  def unload_lr(lr, discrepancy, unloaded_at_facility, time, user, delivery_with_exception=nil, unloaded_by_mobile=false,unload_delay_reason_id=nil,bulk_unload=nil)
    return nil unless lr.present? && unloaded_at_facility.present?
    time = time.presence || Time.current
    user = user.presence || updater
    package_count = unload_packages_count(lr, discrepancy)
    unload_manifest_lr(lr, package_count, unloaded_at_facility, time, user,unloaded_by_mobile, delivery_with_exception,bulk_unload)
    lr.master_lr.refresh_ewb_ownership_if_required
    update_current_loc_on_unload(lr, unloaded_at_facility, time + 2.seconds, user,unload_delay_reason_id, discrepancy)
    if discrepancy.present?
      create_unit_level_deps(package_count[:short], "Shortage", lr, unloaded_at_facility, user) if package_count[:short].present? && package_count[:short] != 0
      create_unit_level_deps(package_count[:damaged], "Damaged", lr, unloaded_at_facility, user) if package_count[:damaged].present? && package_count[:damaged] != 0

      lr.consignment_holds.create!(hold_type: ConsignmentHold::HOLD_ON_DISCREPANCY) unless lr.hold_for_type(ConsignmentHold::HOLD_ON_DISCREPANCY) || lr.delivered?
      record_unload_exception_event(lr, discrepancy[:remarks], package_count, time, user, unloaded_at_facility, Event::HOLD) unless lr.delivered?
      record_unload_exception_message(lr, unloaded_at_facility, package_count, discrepancy[:remarks])
    end
    if delivery_with_exception.present?
      mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == lr.id }
      if delivery_with_exception.is_a?(Hash)
        exception_id = delivery_with_exception[:remarks] unless delivery_with_exception[:custom_text].present?
        delivery_with_exception[:remarks] = CategoryCode.find_by_id(delivery_with_exception[:remarks]).try(:name) || "Other - #{delivery_with_exception[:custom_text]}"
      end
      record_unload_exception_event(lr, delivery_with_exception[:remarks], nil, time, user, unloaded_at_facility, Event::DELIVERY_ATTEMPT_FAILED, exception_id) unless mlr.try(:delivery_attempted?)
    end
    lr.disassociate_last_mile_child_lr if lr.try(:last_mile_child_lr).present?
    lr.create_update_location_eway_api(unloaded_at_facility.try(:state))
  end

  def create_unit_level_deps(deps_units, deps_type, lr, unloaded_at_facility, user)
    return unless unloaded_at_facility.can_record_deps_incidents

    deps_incidents_attrs = {:manifest_id => self.id,
                               :facility_id => unloaded_at_facility&.id,
                               :units => deps_units,
                               :unit_level_deps => true,
                               :creator_id => user.id,
                               :status => "Open",
                               :incident_type => deps_type
                             }

    lr.build_deps_incident(deps_incidents_attrs, nil, user)
  end

  def unload_packages_count(lr, discrepancy)
    total = lr.number_of_packages
    unloaded = discrepancy.present? ? discrepancy[:units_unloaded].to_i : total
    damaged = discrepancy.present? ? discrepancy[:units_damaged].to_i : 0

    Hash.new.tap do |packages|
      packages[:total] = total
      packages[:unloaded] = unloaded
      packages[:damaged] = damaged
      packages[:short] = total - unloaded
    end
  end

  def unload_manifest_lr(lr, package_count, unloaded_at_facility, time, user,unloaded_by_mobile=false, delivery_with_exception=nil,bulk_unload=nil)
    puts "** Main manifest LR status update for LR : #{lr.id}"
    mlrs = active_manifest_lrs(bulk_unload)
    mlr = mlrs.detect { |mlr| mlr.lr_id == lr.id }
    # mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == lr.id }
    return unless mlr.present?
    return if mlr.manifest_lr_pickup? && mlr.status == ManifestLr::STATUS_ATTEMPTED
        if mlr.lr.delivered?
          status = ManifestLr::STATUS_UNLOADED_DELIVERED
        elsif package_count.present? && ((package_count[:short] != 0 && package_count[:short] > 0) || (package_count[:damaged] != 0 && package_count[:damaged] > 0))
          status = ManifestLr::STATUS_UNLOADED_WITH_ERROR
        elsif mlr.delivery_attempted? || delivery_with_exception.present?
          status = ManifestLr::STATUS_UNLOADED_DELIVERY_ATTEMPTED
        else
          status = ManifestLr::STATUS_UNLOADED
        end
    mlr.update_attributes!({:unloaded_at_facility_id => unloaded_at_facility.try(:id),
                            :unloaded_at_location    => unloaded_at_facility.try(:city_name),
                            :status                  => status,
                            :unloaded_at             => time,
                            :units_unloaded          => package_count[:unloaded],
                            :units_damaged           => package_count[:damaged],
                            :units_short             => package_count[:short],
                            :unloaded_by_mobile      => unloaded_by_mobile,
                            :updater_id              => user.try(:id) || self.class.try(:stamper_class).try(:stamper) || updater_id})
    lr.reload #This would prevent the updated manifest_lrs from having the old status
    if time.present? && time >= Rails.application.config.generate_fake_events_date
      [lr, lr.outsourced_lr, lr.outsourced_from_lr].compact.each do  |_lr|
        creation_of_unload_events_for_lr(_lr, user, time, unloaded_at_facility) if _lr.is_a?(Lr)
        _lr.creation_of_reached_delivery_branch_event(user, time, unloaded_at_facility) if _lr.is_a?(Lr) && _lr.unloaded_at_delivery_branch?
      end
    end
  end

  def creation_of_unload_events_for_lr(lr, user, time, unloaded_at_facility)
    lr.events.create!(creator_id: user.try(:id),
                      event_type: Event::UNLOADED,
                      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::UNLOADED).try(:id),
                      occurred_at: time.presence || Time.current,
                      event_location: unloaded_at_facility.try(:full_name),
                      description: "Unloaded from manifest #{number} at #{unloaded_at_facility.try(:facility_name_and_code)}",
                      event_location_facility_id: unloaded_at_facility.try(:id))
  end

  def creation_of_reached_delivery_branch_events_for_lr(lr, user, time, unloaded_at_facility)
    lr.events.create!(creator_id: user.try(:id),
                      event_type: Event::REACHED_DELIVERY_BRANCH,
                      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, Event::REACHED_DELIVERY_BRANCH).try(:id),
                      occurred_at: time.presence || Time.current,
                      event_location: unloaded_at_facility.try(:full_name),
                      description: "Unloaded at delivery branch #{unloaded_at_facility.try(:facility_name_and_code)}",
                      event_location_facility_id: unloaded_at_facility.try(:id))
  end

  def update_current_loc_on_unload(lr, unloaded_at_facility, time, current_user=nil,unload_delay_reason_id=nil, discrepancy = nil)
    mlr = active_manifest_lrs.detect { |mlr| mlr.lr_id == lr.id }
    return if mlr.present? && mlr.manifest_lr_pickup? && mlr.status == ManifestLr::STATUS_ATTEMPTED
    if (!lr.auto_delivery_on_manifest_unload?(unloaded_at_facility.try(:id)) || lr.prevent_auto_delivery?) || (lr&.request&.destination_facility&.id != lr&.consignee_address_id)
      lr.update_attributes!(current_location_facility_id: unloaded_at_facility.try(:id))
    else
      attrs = {:delivered_to_contact_name => unloaded_at_facility.try(:primary_user).try(:name) || events.last.try(:reported),
                               :delivered_at => time,
                               :delivered_at_location => unloaded_at_facility.try(:city_name),
                               :is_drop_to_door => 'false',
                               :is_pod_copy_received => 'false',
                               :current_user_id => current_user}
     if lr.late_delivery?
       attrs = unload_delay_reason_id.present? ?
            attrs.merge(reason_for_delay_code_id: unload_delay_reason_id) :
            attrs.merge(skip_late_delivery_reason: true)
     end
     attrs = get_lr_content_attrs(lr, discrepancy ,attrs) if discrepancy.present?
      lr.record_pod_and_update(attrs)
      mlr.update_attributes!(status: ManifestLr::STATUS_UNLOADED_DELIVERED) if lr.delivered? && mlr.present?
    end
  end

  def get_lr_content_attrs(lr,discrepancy, attrs)
    n = 0
    units_delivered = discrepancy[:units_unloaded]
    units_damaged   = discrepancy[:units_damaged]
     attrs["lr_contents_attributes"] = Hash.new
     lr.try(:lr_contents).each do |content|

      _units_delivered = units_delivered.to_i >= content.units ? content.units : units_delivered.to_i
      _units_damaged   = units_damaged.to_i   >= content.units ? content.units : units_damaged.to_i

      units_delivered     = units_delivered.to_i - _units_delivered.to_i
      units_damaged       = units_damaged.to_i   - _units_damaged.to_i

      attrs["lr_contents_attributes"]["#{n}"] = { "units"           => content.units,
                                                    "units_delivered" => _units_delivered,
                                                    "units_damaged"   => _units_damaged,
                                                    "id"              => content.try(:id)
                                                }
      n = n + 1
    end
    attrs
  end


  def record_unload_exception_event(lr, remarks, package_count, time, user, unloaded_at_facility, event_type, exception_id = nil)
    remarks = (event_type == Event::HOLD ? unload_hold_message(remarks, package_count[:unloaded], package_count[:damaged]) : remarks)
    _exception_id = exception_id if event_type == Event::DELIVERY_ATTEMPT_FAILED
    lr.events.create!(creator_id: user.try(:id),
                      event_type: event_type,
                      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(lr.class.name, event_type).try(:id),
                      occurred_at: time.presence || Time.current,
                      event_location: unloaded_at_facility.try(:city_name),
                      event_location_facility_id: event_type == Event::HOLD ? unloaded_at_facility.try(:id) : nil,
                      description: remarks,
                      operational_reason_code_id: _exception_id)
    [lr, lr.master_lr].compact.uniq.map{|_lr| _lr.create_or_update_transport_order_extension!(delivery_attempt_count: lr.events.where(event_type: Event::DELIVERY_ATTEMPT_FAILED).count)}
  end

  def unload_hold_message(remarks, unloaded, damaged)
    ["Hold #{ConsignmentHold::HOLD_ON_DISCREPANCY} added while unloading",
      remarks, "Unloaded: #{unloaded}", "Damaged: #{damaged}" ].reject(&:blank?).join(' - ')
  end

  def record_unload_exception_message(lr, unloaded_at_facility, package_count, remarks)
    message_detail= lr.message_details.build(
      subject: "Exception while unloading #{lr.number} at #{unloaded_at_facility.try(:print_name)}",
      message_type: MessageDetail::OPERATION_EXCEPTIONS,
      body:    unload_exception_message_body(lr, unloaded_at_facility, package_count, remarks),
      sender:  User.shipx_admin)
    message_detail.recipients = unload_exception_message_recipients(lr, unloaded_at_facility)
    message_detail.save!
  end

  def unload_exception_message_body(lr, unloaded_at_facility, package_count, remarks)
    message_body =  "Consignment#: #{lr.number}\n"
    message_body << "From: #{lr.consignor_company_name} - #{lr.consignor_address_text}\n"
    message_body << "To: #{lr.consignee_company_name} - #{lr.consignee_address_text}\n"
    message_body << "Exception recorded at #{unloaded_at_facility.try(:print_name)}\n"
    message_body << "Packages -- Total: #{package_count[:total]}, Unloaded: #{package_count[:unloaded]}, Damaged: #{package_count[:damaged]}\n"
    message_body << "Notes: #{remarks}\n"
  end

  def unload_exception_message_recipients(lr, unloaded_at_facility)
    last_facility_id = planned_stops.crossed.last.try(:service_provider_facility_id)
    [service_provider.try(:primary_facility_id), lr.consignor_address_id, lr.serving_facility_at_origin_id, last_facility_id, entry_facility_id_for(lr.id)].compact.uniq
  end

  def origin_coordinate
    lane.try(:origin_coordinate)
  end

  def destination_coordinate
    lane.try(:destination_coordinate)
  end

  def add_way_points(stops, orig, dest, origin_time)
    return unless orig.present? && dest.present?
    waypoints_for(orig, dest).each do |waypoint|
      next if waypoint.blank?
      waypoint.set_coordinate
      waypoint_time = waypoint.eta(origin_time)
      stops.push(location_id: waypoint.display_name, location_db_id: nil, eta: waypoint_time,
                 planned_arrival_date: waypoint_time, planned_departure_date: nil, city: waypoint.city, state: waypoint.state, pin: nil,
                 stop_type: TransportOrder::WAYPOINT_STOP, coordinate: waypoint.coordinate, geo_fence_radius: waypoint.geo_fence_radius)
    end
  end

  def tracking_data(planned_stop, coordinate, default_arrival_time, default_departure_time)
    Hash.new.tap do |hash|
      facility = planned_stop.try(:facility).presence || coordinate.try(:facility)
      if facility.present?
        hash[:location_id] = facility.code.presence || facility.full_name
        hash[:location_db_id] = facility.id
        hash[:city] = facility.city
        hash[:state] = facility.state
        hash[:pin] = facility.pin
        facility.set_coordinate unless coordinate.present?
        hash[:coordinate] = coordinate.presence || facility.coordinate
        hash[:geo_fence_radius] = facility.geo_fence_radius
        hash[:arrival_time] = get_time_data_for(planned_stop, "exp_arrival_time").presence || get_time_data_for(planned_stop, "vehicle_reached_eta").presence || default_arrival_time
        hash[:departure_time] = get_time_data_for(planned_stop, "exp_departure_time").presence || get_time_data_for(planned_stop, "vehicle_left_eta").presence || default_departure_time
      else
        hash[:location_id] = coordinate.present? ? "#{coordinate.city}, #{coordinate.state}" : ""
        hash[:location_db_id] = nil
        hash[:city] = coordinate.try(:city)
        hash[:state] = coordinate.try(:state)
        hash[:pin] = coordinate.try(:pin)
        hash[:coordinate] = coordinate
        hash[:arrival_time] = get_time_data_for(planned_stop, "exp_arrival_time").presence || default_arrival_time
        hash[:departure_time] = get_time_data_for(planned_stop, "exp_departure_time").presence || default_departure_time
        hash[:geo_fence_radius] = nil
      end
    end
  end

  def waypoints_for(orig, dest)
    return [] unless orig.present? && dest.present? && service_provider_id.present?
    company_ids = [service_provider_id]
    CityPair.waypoints_between_coordinates(company_ids, city_coordinate_for(orig), city_coordinate_for(dest))
  end

  def create_manifest_stops_automatically?(origins, destinations)
    (lane.single_pick_multi_drop? && destinations.size == 0) ||
      (lane.multi_pick_single_drop? && origins.size == 0)
  end

  def consider_lr_current_location?(lr)
    !dispatched? && # if trip is dispatched, then this is recomputation
     lr.left_origin?
  end

  def city_coordinate_for(obj)
    case
    when obj.is_a?(Coordinate) && obj.coordinatable_type == 'Facility' then obj.coordinatable.try(:city_coordinate)
    when obj.is_a?(Coordinate) && obj.coordinatable_type == 'City' then obj.coordinatable.coordinate
    when obj.is_a?(Facility) then obj.city_coordinate
    else nil
    end
  end

  def location_id_for(obj)
    coordinatable = obj.is_a?(Coordinate) ? obj.coordinatable : obj
    return "" unless coordinatable.present?

    case
    when coordinatable.is_a?(Facility) then coordinatable.code.presence || coordinatable.full_name
    when coordinatable.is_a?(City) then coordinatable.print_name
    else ""
    end
  end

  def reference_number_uniqueness
    return true if !self.reference_number_changed? || reference_number.blank?
    return true if lane_id.blank? || lane.shipper_id.blank?
    manifests = Manifest.where(reference_number: reference_number).where("number is not null")
    if manifests.present?
      record = manifests.eager_load(:lane).where("coordinate_pairs.shipper_id = ?", lane.try(:shipper_id)).last
      errors.add :reference_number, "has already been present in #{record.number}" if record.present?
    end
  end

  def validate_lane_vehicle_request_enabled_and_lane_services_present
    errors.add(:base, "No subscribed service/ Vehicle request  Only is not enabled for this lane") if lane.present? && !lane&.vehicle_request_only? && lane&.lane_services.blank?
  end

  def update_procurement_type
    if schedule_code.present?
      self.procurement_type = SCHEDULED
    end
  end

  def email_content(template_base_name,manifest=nil, attachment_uri=nil)
    company_ids = [manifest.try(:service_provider_id).presence].compact
    template = TemplateHelper.template(EMAIL, template_base_name, company_ids)
    ShipX::Xslt.new(template).apply_to(manifest.emailbody_xml(nil, attachment_uri))
  end

end

# == Schema Information
#
# Table name: manifests
#
#  id                             :integer          not null, primary key
#  number                         :string(25)
#  vehicle_number                 :string(15)
#  string                         :string(15)
#  origin_facility_id             :integer
#  final_destination_facility_id  :integer
#  service_provider_id            :integer
#  status                         :string(15)
#  creator_id                     :integer
#  updater_id                     :integer
#  created_at                     :datetime
#  updated_at                     :datetime
#  is_delivery_to_customer        :boolean          default(FALSE)
#  truck_category_id              :integer
#  trip_distance                  :integer
#  demo_is_vhc_generated          :boolean          default(FALSE)
#  destination_vendor_facility_id :integer
#  destination_vendor_id          :integer
#  lane_id                        :integer
#  manifest_date                  :datetime
#  service_option_id              :integer
#  delivery_user_id               :integer
#  trip_order_id                  :integer
#  last_event_at                  :datetime
#  last_event_type                :string(255)
#  last_event_description         :string(255)
#  first_dispatch_date            :datetime
#  from_challan_id                :integer
#  reference_number               :string(255)
#  notes                          :string(255)
#  procurement_type               :string(255)
#  schedule_code                  :string(255)
#  is_confirmed                   :boolean          default(FALSE)
#  manually_resequenced           :boolean          default(FALSE)
#  shipper_id                     :integer
#  trip_origin_city               :string(255)
#  trip_destination_city          :string(255)
#  trip_origin_state              :string(255)
#  trip_destination_state         :string(255)
#  billing_for                    :string(255)
#  parent_trip_id                 :integer
#  is_scan_complete               :boolean          default(FALSE)
#  direct_pickup_from_customer    :boolean
#  close_notes                    :string(255)
#
# Indexes
#
#  idx_manifests_on_sp_status_lane_id                 (service_provider_id,status,lane_id)
#  index_manifests_on_service_provider_id_and_number  (service_provider_id,number)
#