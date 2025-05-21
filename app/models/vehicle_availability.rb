class VehicleAvailability < ActiveRecord::Base
  # stampable
  NOT_READY  = 'not_ready'
  AVAILABLE  = 'available'
  BOOKED     = 'booked'
  DISPATCHED = 'dispatched'
  EXPIRED    = 'expired'
  CANCELED   = 'canceled'

  GATE_CHECK_IN_ALLOWED  = "Check In Allowed"
  GATE_CHECK_OUT_ALLOWED  = "Check Out Allowed"
  
  DROPDOWN_STATUSES  = [AVAILABLE, NOT_READY]
  DROPDOWN_STATUSES_FOR_VA = [AVAILABLE, BOOKED, NOT_READY, GATE_CHECK_IN_ALLOWED]
  DASHBOARD_STATUSES = DROPDOWN_STATUSES.map { |e| "'#{e}'" }.join(',')

 GATE_CHECK_IN_REJECTED = "Rejected"
 GATE_CHECK_OUT_REJECTED = "Gate Check Out Rejected"
 SENT_FOR_APPROVAL      = "Waiting For Approval"
 APPROVED               = "Approved"
 PENDING_REGISTRATION   = "Pending registration"
 VEHICLE_REGISTERED     = "Vehicle registered"
 # CHECK_OUT              = "Check Out"

 TASK_BASED_VEHICLE_CHECK_STATUS  = [GATE_CHECK_OUT_REJECTED, GATE_CHECK_IN_REJECTED, SENT_FOR_APPROVAL, APPROVED, VEHICLE_REGISTERED, PENDING_REGISTRATION]
 STATUSES   = [AVAILABLE, NOT_READY, BOOKED, EXPIRED, CANCELED, GATE_CHECK_IN_ALLOWED, GATE_CHECK_IN_REJECTED, SENT_FOR_APPROVAL, APPROVED, PENDING_REGISTRATION, VEHICLE_REGISTERED, GATE_CHECK_OUT_ALLOWED, DISPATCHED, GATE_CHECK_OUT_REJECTED]

 ACTIVE_GATE_IN_STATUS = [SENT_FOR_APPROVAL, PENDING_REGISTRATION, VEHICLE_REGISTERED, APPROVED, GATE_CHECK_OUT_REJECTED]

  belongs_to :service_provider
  belongs_to :creator_company,       :class_name => 'Company'
  belongs_to :available_at_facility, :class_name => 'Facility'
  belongs_to :vehicle
  belongs_to :truck_category
  belongs_to :driver
  belongs_to :coordinate
  belongs_to :lane
  belongs_to  :gate
  has_many               :attachments, :as => :attachable, :dependent => :destroy, :class_name => '::Attachment'
  has_many               :ct_tasks, class_name: "Ct::Task", as: :trackable, dependent: :destroy

  validates_inclusion_of :status, :in => STATUSES
  validates_presence_of  :vehicle_number, :available_date, :service_provider_id
  validate               :presence_of_city_record_or_facility
  validate               :uniqueness_of_vehicle_number, :on => :create
  validate               :uniqueness_of_vehicle_in_waiting_list
  validate               :record_gate_check_in_only_if_trip_dispatched_from_previous_stop
  validate               :record_gate_check_out_only_if_trip_dispatched_from_checked_in_stop
  validate               :checkin_time_in_past, :if => Proc.new { |x| x.checkin_time.present? }
  validate               :driver_number_format
  validate               :restrict_gate_in_if_gate_out_is_not_recorded_in_previous_stop

  before_save            :set_attributes
  after_save             :record_event_with_vehicle
  before_validation      :update_checkin_time
  after_save             :update_act_arrival_time_and_gate_in_time_on_trip, if: Proc.new { |va| va.status_changed? }
  after_save             :update_gate_out_time_on_trip, if: Proc.new { |va| va.status_changed? }
  after_save             :set_driver_subscription,  if: Proc.new { |va| va.driver_id_previously_changed? }

  acts_as_xapian :texts =>  [:available_at_city_name, :available_at_state_name, :driver_name, :driver_mobile_number, :status, :truck_category_name, :vehicle_number, :created_by, :created_by_email],
                 :terms =>  [[:service_provider_id_to_s, "T", "service_provider"],
                             [:creator_company_id_to_s, "A", "company"],
                             [:created_by_email, "U", "user"],
                            ]
  attr_accessor  :driver_number,:country_code, :vendor_name, :vendor_id

  def driver_number_format
    unless driver_number.blank?
      prefix = '+' if country_code.blank?
      errors.add(:base, "Please enter the valid phone number for Driver") unless TranstechHelper.valid_for_country?([prefix, driver_number].join, country_code)
    end
  end

  def self.reason_for_rejection_list(company_id)
    CategoryCode.list_for("VehicleAvailabilityRejectReasonCode" , true, company_id)
  end

  def created_by
    creator.try(:name)
  end

  def created_by_email
    creator.try(:email)
  end

  def available_at_city_name
      available_at_facility.present? ? available_at_facility.try(:city) : available_at_city
  end

  def available_at_state_name
      available_at_facility.present? ? available_at_facility.try(:state) : available_at_state
  end

  def service_provider_id_to_s
    "#{service_provider_id}"
  end

  def creator_company_id_to_s
    "#{creator_company_id}"
  end

  def city_record
    @city_record ||= City.find_by_name_and_state(available_at_city, available_at_state)
  end

  def available_at
    available_at_facility.present? ? available_at_facility.full_name : "#{available_at_city}, #{available_at_state}"
  end

  def truck_category_name
    truck_category.try(:name).presence || vehicle.truck_category.try(:name)
  end

  def readable_status
    status.titleize
  end

  def self.dropdown_status_list
    DROPDOWN_STATUSES.map { |e| [e.titleize, e] }
  end

  def self.list_from(vehicle_availability_records)
    vehicle_availability_records.map { |v| [v.vehicle_number, v.vehicle_number] }.selectify
  end

  def book!
    self.update_attributes!(:status => BOOKED)
  end

  def checked_in?
    [AVAILABLE, BOOKED, GATE_CHECK_IN_ALLOWED].include?(status)
  end

  def gate_pass_print_template(current_company=nil)
    'gate_pass_print'
  end

  def driver_name
    driver.try(:name)
  end

  def driver_mobile_number
    driver.try(:mobile_number)
  end

  def driver_license_number
    driver.try(:license_number)
  end

  def driver_aadhar_number
    driver.try(&:aadhar_number)
  end

  def gate_pass_print_xml(current_user=nil)
    _proc = Proc.new do |op, rec|
      op[:builder].tag!('service-provider-name', service_provider.try(:name))
      op[:builder].tag!('available-date', TranstechHelper.notify_date(available_date))
      op[:builder].tag!('available-at-facility-name', available_at_facility.try(:name))
      op[:builder].tag!('checkin-time', TranstechHelper.notify_date(checkin_time))
      op[:builder].tag!('current-user-name', current_user.try(:name))
      op[:builder].tag!('current-user-facility-name', current_user.facility.try(:name))
      op[:builder].tag!('current-user-facility-address', current_user.facility.address)
      op[:builder].tag!('current-date',TranstechHelper.notify_date_without_time(Time.now))
    end

    methods = [:vehicle_number, :truck_category_name, :driver_name, :driver_mobile_number, :readable_status, :notes, :created_by, :available_at_city_name, :available_at_state_name,
               :id, :ref1, :ref2, :ref3, :ref4, :ref5, :driver_license_number, :model_number, :tyre_number, :created_at, :updated_at]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: [_proc], root: 'vehicle-availability')
  end

  def is_attached_vehicle?(sr_id)
    vehicle.active_attached_vehicle_for(service_provider_id, sr_id).present?
  end

  def create_ct_tasks(current_user, task_notes=nil, task_type="Gate CheckIn")
    if task_type == "Gate CheckIn"
      vehicle_check_task_types = VehicleCheckInApprovalTaskType.fetch_vehicle_check_in_approval_task_types(current_user.employed_by.id).where(vehicle_check_type_id: 1)
    else
      vehicle_check_task_types = VehicleCheckInApprovalTaskType.fetch_vehicle_check_in_approval_task_types(current_user.employed_by.id).where(vehicle_check_type_id: 4)
    end
    
    company_id = current_user.employed_by
    vehicle_check_task_types.each do |vehicle_check_task_type|
        group = Ct::Group.find_best_match1(company_id, self.id)
        if group.present?
        task_type = vehicle_check_task_type.task_type
        auto_close_after = Time.current + task_type&.auto_close_after_hours&.hour if task_type.auto_closure_allowed?
        tasks_obj = self.ct_tasks.create!({task_type_id: vehicle_check_task_type.task_type_id,
                            task_priority: vehicle_check_task_type.task_type.task_priority,
                            group_id: group.id,
                            status: Ct::Task::OPEN,
                            start_no_earlier_than: Time.current,
                            auto_close_after: auto_close_after,
                            notes: task_notes,
                            vehicle_check_in_approval_task_type_id: vehicle_check_task_type.id})
        self.update_attributes!(status: VehicleAvailability::SENT_FOR_APPROVAL) if status != VehicleAvailability::SENT_FOR_APPROVAL && tasks_obj.present?
      end
    end if vehicle_check_task_types.present?
  end

def approve_or_reject_vehicle_check_in(can_approve_vehicle_check_in)
  if can_approve_vehicle_check_in
    self.update_attributes!(status: APPROVED)
  elsif can_approve_vehicle_check_in == false && is_check_in == true
   self.update_attributes!(status: GATE_CHECK_OUT_REJECTED) 
  else
    self.update_attributes!(status: GATE_CHECK_IN_REJECTED) 
  end
 end

  def service_provider
    Company.where(id: service_provider_id).last
  end

  def manifest
    Manifest.where(number: manifest_or_challan_number).last.presence || vehicle.last_active_trip.is_a?(Manifest) ? vehicle.last_active_trip : nil
  end

  def record_event_for_vehicle_checkin_reject
    vehicle.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name("Vehicle", Event::REJECTED).try(:id),
                           :occurred_at => Time.current,
                           :event_location => self.creator&.primary_facility.try(:full_name),
                           :event_location_facility_id => self.creator&.facility_id,
                           :description => "Vehicle Checkin rejected - " + reason_for_reject.presence
                          ) 
  end

  private

  def set_attributes
    c = available_at_facility.present? ? available_at_facility : city_record
    c.set_coordinate if c.coordinate.blank? || c.coordinate.lat.blank?
    self.coordinate_id = c.coordinate.id
    self.status = AVAILABLE if self.status.blank?
    self.expiry_date = self.available_date + 2.days
    self.available_at_state = '' if self.available_at_state == State::SELECT_STATE
  end

  # validation
  def presence_of_city_record_or_facility
    errors.add(:base, "Please choose a facility or enter city and state") if available_at_facility.blank? && city_record.blank?
  end

  # validation
  # I am storing denormalized vehicle number, just to support this usecase.
  def uniqueness_of_vehicle_number
    return if status != AVAILABLE
    if vehicle_number.present?
      v = VehicleAvailability.where(:status => DROPDOWN_STATUSES, :vehicle_number => vehicle_number).first
      errors.add(:base, "Status of this vehicle is already recorded") if v.present?
    end
  end

  def uniqueness_of_vehicle_in_waiting_list
    return unless changes.keys.include?("available_date")
    return unless [SENT_FOR_APPROVAL, APPROVED, GATE_CHECK_IN_ALLOWED].include?(status)
    if vehicle_number.present?
     v = VehicleAvailability.where(:status => [SENT_FOR_APPROVAL, APPROVED, GATE_CHECK_IN_ALLOWED], :vehicle_number => vehicle_number, available_at_facility_id: available_at_facility_id, gate_id: gate_id).first
     if v.present? && v.status == SENT_FOR_APPROVAL
      errors.add(:base, "This vehicle #{vehicle_number} is already in waiting list.")
     elsif v.present? && v.status == APPROVED
      errors.add(:base, "This vehicle #{vehicle_number} is already Approved, Please Record check in.")
     elsif v.present? && v.status == APPROVED && self.is_check_in == "true"
      errors.add(:base, "This vehicle #{vehicle_number} is already Approved, Please Record check Out.")
     elsif v.present? && v.status == GATE_CHECK_IN_ALLOWED
      errors.add(:base, "Check in already recorded for vehicle #{vehicle_number}.")
     elsif v.present? && v.status == GATE_CHECK_OUT_ALLOWED
      errors.add(:base, "Check Out already recorded for vehicle #{vehicle_number}.")
    end
    end
  end

  def record_gate_check_in_only_if_trip_dispatched_from_previous_stop
    return unless [AVAILABLE, GATE_CHECK_IN_ALLOWED, SENT_FOR_APPROVAL].include?(status)
    return unless manifest.present?
    return if checkin_time.present? && is_check_in
    return if manifest.closed? || !is_check_in

    curr_checked_in_stop = manifest.visible_planned_stops.where('(dispatch_pending = ? OR unload_pending = ?) AND service_provider_facility_id = ?', true, true,  available_at_facility_id).sort_by(&:sequence).first
    unless curr_checked_in_stop.present? && (manifest.try(:origin_stop) == curr_checked_in_stop ||  manifest.dispatched?)
      errors.add(:base, "#{manifest.number} not dispatched from previous stop.")
    end
  end

  def record_gate_check_out_only_if_trip_dispatched_from_checked_in_stop
    return unless status == GATE_CHECK_OUT_ALLOWED
    return unless !is_check_in
    return unless manifest.present?

    curr_checked_in_stop = manifest.visible_planned_stops.where('(dispatch_pending = ? OR unload_pending = ?)', true, true).sort_by(&:sequence).first
    if curr_checked_in_stop.present? && curr_checked_in_stop&.service_provider_facility_id == available_at_facility_id.to_i
      errors.add(:base, "#{manifest.number} not dispatched from stop #{curr_checked_in_stop&.facility&.full_name}.")
    end
  end

  def restrict_gate_in_if_gate_out_is_not_recorded_in_previous_stop
    return unless [AVAILABLE, GATE_CHECK_IN_ALLOWED, SENT_FOR_APPROVAL].include?(status)
    return unless manifest.present?
    return if manifest.closed? || !is_check_in?

    curr_checked_in_stop = manifest.visible_planned_stops.where('(dispatch_pending = ? OR unload_pending = ?) AND service_provider_facility_id = ?', true, true,  available_at_facility_id).sort_by(&:sequence).first
    return false unless curr_checked_in_stop.present?

    errors.add(:base, "Gate Check Out pending in #{manifest.vehicle_available_at_facility_name}.") if manifest.check_gate_check_out_is_pending(available_at_facility_id.to_i)

    _previous_stop = curr_checked_in_stop.previous_stop(manifest)
    if status_was == DISPATCHED && [_previous_stop&.facility_id, _previous_stop&.service_provider_facility_id].include?(available_at_facility_id_was.to_i) && manifest.lane.is_round_trip?
      previous_location_facility = Facility.where(id: available_at_facility_id_was.to_i).last
      errors.add(:base, "Gate Check Out pending in #{previous_location_facility&.full_name}.") if previous_location_facility.try(:manual_gate_check_out_mandatory)
    end
  end

  def update_checkin_time
    return if self.status == DISPATCHED || self.status == GATE_CHECK_OUT_REJECTED || (self.status == SENT_FOR_APPROVAL && self.checkin_time.present?)
    self.checkin_time = checked_in? ? checkin_time.presence || Time.current : nil
  end

  def update_act_arrival_time_and_gate_in_time_on_trip
    return unless [AVAILABLE, GATE_CHECK_IN_ALLOWED].include?(status)
    return unless manifest.present?
    attrs = {}

    curr_checked_in_stop = manifest.visible_planned_stops.where('(dispatch_pending = ? OR unload_pending = ?) AND service_provider_facility_id = ?', true, true,  available_at_facility_id).sort_by(&:sequence).first
    attrs[:act_gate_in_time] = checkin_time if curr_checked_in_stop.present? && curr_checked_in_stop.act_gate_in_time.blank?
    attrs[:act_arrival_time] = checkin_time if curr_checked_in_stop.try(:act_arrival_time).blank? || curr_checked_in_stop.try(:act_arrival_time) >= checkin_time

    curr_checked_in_stop.update_attributes(attrs) if curr_checked_in_stop.present? && attrs.present?
    if curr_checked_in_stop.present? && attrs[:act_arrival_time].present?
      if SidekiqWorker.is_worker_active?(RecomputeCurrentTimeWorker)
        Rails.logger.info("VehicleAvailability---update_act_arrival_time_and_gate_in_time_on_trip---RecomputeCurrentTimeWorker---")
        RecomputeCurrentTimeWorker.perform_async(manifest.id, curr_checked_in_stop&.id, curr_checked_in_stop&.class&.name, Manifest::ARRIVAL_DELAY)
      else
        Rails.logger.info("VehicleAvailability---update_act_arrival_time_and_gate_in_time_on_trip---DelayedJob---")
        manifest.send_later(:recompute_current_time, curr_checked_in_stop, Manifest::ARRIVAL_DELAY)
      end
    end
  end

  def checkin_time_in_past
    if checkin_time.present?
      errors.add(:base, "Check in time cannot be in future") if checkin_time > Time.current
    end
  end

  def record_event_with_vehicle
    if vehicle.present? && (new_record? || self.changes.present?)
      occured_at  = [AVAILABLE, GATE_CHECK_IN_ALLOWED].include?(status) ?  checkin_time : updated_at
      description = if created_at_previously_changed?
                      "Vehicle availability recorded"
                    else
                      "Vehicle availability updated: " + self.changes.map { |attr, val| "#{attr.humanize} changed from #{val.first || '-'} to #{val.last || '-'}" }.join(', ')
                    end
      vehicle.events.create(description: description,
                            event_location_facility_id:self.available_at_facility_id,
                            event_location: (self.available_at_city.blank? ? nil : (self.available_at_city + "," + self.available_at_state)),
                            event_master_record_id: EventMasterRecord.find_or_create_by(entity_type: vehicle.class.name, name: Event::VEHICLE_REACHED).try(:id),
                            occurred_at: occured_at)
    end
  end

  def set_driver_subscription
    #testcase1
    #driver.send_later(:driver_subscription, [service_provider_id, creator_company_id])

    #sidekiq
    if SidekiqWorker.is_worker_active?(DriverSubscriptionWorker)
      DriverSubscriptionWorker.perform_async(driver.id, service_provider_id, creator_company_id)
    else
      driver.send_later(:driver_subscription, [service_provider_id, creator_company_id])
    end  
  end

  def update_gate_out_time_on_trip
    return unless status == GATE_CHECK_OUT_ALLOWED
    return unless !is_check_in
    return unless manifest.present?

    curr_checked_out_stop = manifest.planned_stops.where('(dispatch_pending = ? OR unload_pending = ?) AND service_provider_facility_id = ? AND visible = ?', false, false, available_at_facility_id, false).sort_by(&:sequence).last
    curr_checked_out_stop = manifest.visible_planned_stops.where('(dispatch_pending = ? OR unload_pending = ?) AND service_provider_facility_id = ?', true, true, available_at_facility_id).sort_by(&:sequence).first unless curr_checked_out_stop.present?
    curr_checked_out_stop.record_act_gate_out_time(updated_at) if curr_checked_out_stop.present?
  end
end

# == Schema Information
#
# Table name: vehicle_availabilities
#
#  id                         :integer          not null, primary key
#  service_provider_id        :integer
#  creator_company_id         :integer
#  vehicle_id                 :integer
#  vehicle_number             :string(15)
#  truck_category_id          :integer
#  available_date             :datetime
#  expiry_date                :datetime
#  available_at_facility_id   :string(255)
#  available_at_city          :string(50)
#  available_at_state         :string(50)
#  coordinate_id              :integer
#  driver_name                :string(50)
#  driver_mobile_number       :string(20)
#  lane_id                    :integer
#  current_location           :string(50)
#  status                     :string(30)
#  notes                      :string(255)
#  creator_id                 :integer
#  updater_id                 :integer
#  created_at                 :datetime
#  updated_at                 :datetime
#  country_code               :string(2)
#  checkin_time               :datetime
#  ref1                       :string(255)
#  ref2                       :string(255)
#  ref3                       :string(255)
#  ref4                       :string(255)
#  driver_license_number      :string(255)
#  model_number               :string(255)
#  tyre_number                :string(255)
#  ref5                       :string(255)
#  driver_id                  :integer
#  is_check_in                :boolean
#  gate_id                    :integer
#  is_empty                   :boolean
#  manifest_or_challan_number :string(255)
#  document_status            :string(255)
#  vehicle_health_status      :string(255)
#  odometer_reading           :string(255)
#  driver_license_valid       :boolean
#  task_notes                 :string(255)
#
# Indexes
#
#  index_vehicle_availabilities_on_status      (status)
#  index_vehicle_availabilities_on_vehicle_id  (vehicle_id)
#
