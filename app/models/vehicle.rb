class Vehicle < ActiveRecord::Base
  # stampable
  include Notifiable
  include AdditionalRefConcern
  include Xmlable
  #VEHICLE_DOCUMENT_TYPES = ['PERMIT','REGN_CERTIFICATE','PAN','INSURANCE']
  VEHICLE_NUMBER_FORMAT  = /^(?:[A-Z]{2}\d{1,2}\w*|[A-Z]{3})\d{4}$/
  ACTIVE                 = 'Active'
  EXPIRED                = 'Expired'
  belongs_to             :truck_category
  belongs_to             :gps_device
  belongs_to             :managed_by_company, class_name: 'Company'
  belongs_to             :owned_by_company, class_name: 'Company'
  has_one                :vehicle_availability, dependent: :destroy
  has_many               :attached_vehicles, dependent: :destroy
  has_many               :attached_vehicle_replacements, dependent: :destroy
  has_many               :attached_vehicle_orders, dependent: :destroy
  has_many               :dynamic_attached_vehicles, dependent: :destroy
  has_many               :events, as: :eventable, dependent: :destroy
  has_many               :subscribed_vehicles, dependent: :destroy
  has_many               :attachments, :as => :attachable, :dependent => :destroy, :class_name => '::Attachment'
  has_many               :supplementary_service_orders,   :as => :provided_for, :dependent => :destroy
  has_many               :message_details,            :as => :messageable
  
  before_validation      :sanitize_registration_number
  before_create          :build_creation_event
  before_create          :build_subscribed_vehicle
  after_create           :build_subscribed_vehicle_for_shipx_customer, :if => Proc.new {|v| v.creator_company != v.creator_company&.shipx_customer }
  after_update           :update_truck_category_for_availability

  configure_additional_ref [:managed_by_company_id,:owned_by_company_id], 'Vehicle', {manage_privileges: [:manage_fleet]}

  validates              :registration_number, presence: true, uniqueness: true
  validates              :truck_category_id, presence: true, inclusion: { in: TruckCategory.all_ids, allow_blank: true }
  validates              :manufactured_year, inclusion: {in: 1980..DateTime.now.year, message: "Manufactured Year should be between 1980 and #{DateTime.now.year}" }, allow_nil: true
  validates_uniqueness_of :fastag_number , :allow_blank => true, :message => "^FASTag Number is already taken"
  validate               :validate_document_expiry_dates
  attr_accessor          :company_id, :create_or_modify

  # acts_as_xapian texts: [:searchable_vehicle_registration_number, :searchable_companies, :truck_category_name]

  def self.valid_vehicle_number?(vehicle_number) 
    vehicle_number.present? && sanitize(vehicle_number).match(VEHICLE_NUMBER_FORMAT).present?
  end

  def self.sanitize(vehicle_number)
    vehicle_number.present? ? vehicle_number.upcase.gsub(/\W+/, '') : ''
  end


  def self.find_by_id_or_number(id_or_number)
    (id_or_number.to_s.is_numeric? && find_by_id(id_or_number.to_i)) ||
      find_by_registration_number(sanitize(id_or_number.to_s))
  end

  def gps_unit_identifier
    gps_device.try(:display_name)
  end

  def vehicle_number
    registration_number
  end

  def number
    registration_number
  end

  def validate_document_expiry_dates
    return unless new_record? || 
      (changed? && (changes.keys & ['fc_expiring_at', 'permit_expiring_at', 'insurance_expiring_at', 'pollution_control_expiring_at']).present?)

    raise ShipxException.new("Documents Expired -" + "#{self.document_status_detail}", self) if self.document_status == "Expired"
  end

  def searchable_vehicle_registration_number
    [registration_number, registration_number[0..3], registration_number[-4..-1]].reject(&:blank?).join(', ') if registration_number.present?
  end

  def searchable_companies
    companies = attached_vehicles.includes(:service_provider, :service_receiver).map { |av| [av.service_provider, av.service_receiver] }.presence || []
    companies += subscribed_vehicles.includes(:company).map(&:company).presence || []
    companies.flatten.compact.uniq.map(&:name).join(', ')
  end

  def truck_category_name
    truck_category.try(:name)
  end

  def in_use?
    Manifest.where(status: Manifest::ACTIVE, vehicle_number: registration_number).count.nonzero? ||
      Challan.where(archive: false).where("state NOT IN ('#{TransportOrder::DELIVERED}', '#{TransportOrder::CANCELED}')").where(vehicle_id: id).count.nonzero? ||
      attached_vehicles.map { |av| Time.current.between?(av.starts_at.midnight, av.ends_at.end_of_day) }.any?
  end

  def driver
    (vehicle_availability.presence || attached_vehicles.first).try(:driver)
  end

  def autocomplete_data
    {
      id: id,
      label: "#{registration_number} #{truck_category.try(:name)}",
      value: registration_number,
      engine_number: engine_number,
      chasis_number: chasis_number,
      permit_number: permit_number,
      insurance_number: insurance_number,
      insurance_with: insurance_with,
      gps_device_id: gps_device_id,
      service_provider_id: vehicle_availability.try(:service_provider_id) || attached_vehicles.first.try(:service_provider_id),
      service_receiver_id: vehicle_availability.try(:creator_company_id) || attached_vehicles.first.try(:service_receiver_id),
      truck_category_id: truck_category_id,
      driver_id: driver.try(:id),
      driver_number: TranstechHelper.parse_mobile_number(driver.try(:mobile_number)),
      country_code: TranstechHelper.get_country_code(driver.try(:mobile_number)).presence || "IN",
      driver_name_and_license: driver.try(:name_and_license),
      available_at_facility_id: vehicle_availability.try(:available_at_facility_id) || attached_vehicles.first.try(:facility_id),
      available_at_city: vehicle_availability.try(:available_at_city),
      available_at_state: vehicle_availability.try(:available_at_state)
    }
  end

  def self.record_availability(vehicle_number, truck_category_id, attrs={})
    vehicle_number = Vehicle.sanitize(vehicle_number)
    vehicle = Vehicle.find_by_registration_number(vehicle_number) || Vehicle.create(registration_number: vehicle_number,
                                                                                    truck_category_id: truck_category_id,company_id:attrs[:creator_company_id])
    if vehicle.errors.present?
      va = vehicle.build_vehicle_availability(vehicle_number: vehicle_number, truck_category_id: truck_category_id)
      va.errors.add(:vehicle_number, vehicle.errors[:registration_number]) if vehicle.errors[:registration_number].present?
      va.errors.add(:truck_category_id, vehicle.errors[:truck_category_id]) if vehicle.errors[:truck_category_id].present?
      va
    else
      vehicle.record_availability!(attrs)
    end
  end

  # Supported attrs: truck_category_id, service_provider_id, creator_company_id, available_date
  # available_at_facility_id, driver_name, driver_mobile_number, status
  def record_availability!(attrs={})
    vehicle_availability = self.vehicle_availability ||
      self.build_vehicle_availability(vehicle_number: self.registration_number, truck_category_id: self.truck_category_id)
    self.truck_category_id = attrs[:truck_category_id] if attrs[:truck_category_id].present?
    vehicle_availability.service_provider_id = attrs[:service_provider_id] if attrs[:service_provider_id].present?
    vehicle_availability.creator_company_id = attrs[:creator_company_id] if attrs[:creator_company_id].present?
    vehicle_availability.available_at_facility_id = attrs[:available_at_facility_id] if attrs[:available_at_facility_id].present?
    vehicle_availability.available_at_city = attrs[:available_at_city] if attrs[:available_at_city].present?
    vehicle_availability.available_at_state = attrs[:available_at_state] if attrs[:available_at_state].present?
    vehicle_availability.driver_id = attrs[:driver_id] if attrs[:driver_id].present?
    vehicle_availability.notes = attrs[:notes] if attrs[:notes].present?
    vehicle_availability.available_date = attrs[:available_date].presence || Time.current
    vehicle_availability.status = attrs[:status].presence || VehicleAvailability::AVAILABLE
    vehicle_availability.checkin_time = attrs[:checkin_time].presence || Time.current if [VehicleAvailability::AVAILABLE, VehicleAvailability::GATE_CHECK_IN_ALLOWED].include?(vehicle_availability.status)
    vehicle_availability.model_number = attrs[:model_number] if attrs[:model_number].present?
    vehicle_availability.tyre_number = attrs[:tyre_number] if attrs[:tyre_number].present?
    vehicle_availability.ref1 = attrs[:ref1] if attrs[:ref1].present?
    vehicle_availability.ref2 = attrs[:ref2] if attrs[:ref2].present?
    vehicle_availability.ref3 = attrs[:ref3] if attrs[:ref3].present?
    vehicle_availability.ref4 = attrs[:ref4] if attrs[:ref4].present?
    vehicle_availability.ref5 = attrs[:ref5] if attrs[:ref5].present?
    vehicle_availability.is_check_in = [VehicleAvailability::BOOKED, VehicleAvailability::DISPATCHED].include?(vehicle_availability.status) ? vehicle_availability.is_check_in : attrs[:is_check_in]
    vehicle_availability.gate_id = attrs[:gate_id] if attrs[:gate_id].present?
    vehicle_availability.document_status = attrs[:document_status] if attrs[:document_status].present?
    vehicle_availability.is_empty = attrs[:is_empty] if attrs[:is_empty].present?
    vehicle_availability.driver_license_valid  = attrs[:driver_license_valid]  if attrs[:driver_license_valid].present?
    vehicle_availability.vehicle_health_status = attrs[:vehicle_health_status] if attrs[:vehicle_health_status].present?
    vehicle_availability.driver_license_number = attrs[:driver_license_number] if attrs[:driver_license_number].present?
    vehicle_availability.manifest_or_challan_number = attrs[:manifest_or_challan_number] if attrs[:manifest_or_challan_number].present?
    vehicle_availability.reason_for_reject = attrs[:reason_for_reject] if attrs[:reason_for_reject].present?
    vehicle_availability.save!
    vehicle_availability
  end

  def active_attached_vehicle_for(provider_id, receiver_id, date=Time.zone.now)
    av_ids = attached_vehicle_replacements.where("? BETWEEN start_date AND end_date", date).map(&:attached_vehicle_id)
    if av_ids.present?
      AttachedVehicle.where(id: av_ids, service_provider_id: provider_id, service_receiver_id: receiver_id)
    elsif attached_vehicles.present?
      avs = attached_vehicles.where(service_provider_id: provider_id, service_receiver_id: receiver_id).where("? BETWEEN starts_at AND ends_at", date)
      avs.where("NOT EXISTS (Select '1' from attached_vehicle_replacements where attached_vehicle_id = attached_vehicles.id AND ? BETWEEN start_date AND end_date)", date)
    else
      []
    end
  end

  def active_challans
    Challan.where(archive: false).where("state NOT IN ('#{TransportOrder::DELIVERED}', '#{TransportOrder::CANCELED}')").where(vehicle_id: id)
  end

  def first_active_challan
    active_challans.first
  end

  def last_active_challan
    active_challans.last
  end

  def temperature_controlled?
    return @temperature_controlled unless @temperature_controlled.nil?
    @temperature_controlled = truck_category.try(:temperature_controlled?)
  end
  
  def create_with_subscription
    begin
      create_with_subscription!
      true
    rescue => e
      self.errors.add(:base, e.message)
      false
    end
  end

  def create_with_subscription!
    vehicle = Vehicle.where(registration_number: Vehicle.sanitize(registration_number)).first

    Vehicle.transaction do
      if vehicle.blank? || company_id.blank?
        self.save! 
      else
        subscribed  = vehicle.subscribed_vehicles.where(company_id: company_id).present?
        raise ShipxException.new("Vehicle already exists", self) if subscribed && create_or_modify.blank?
        vehicle.subscribed_vehicles.create!(company_id: company_id) unless subscribed
        vehicle.update_attributes!(self.attributes.reject{|k, v| v.blank?})
      end
    end
  end

  def all_events(user, from_time=nil, to_time=nil,event_count=nil)
    evnts = events
    evnts = events.select { |e| (from_time.blank? || e.created_at > from_time) && (to_time.blank? || e.created_at <= to_time) } if from_time.present? || to_time.present?
    evnts = evnts.last(event_count) if event_count.present? && evnts.count >= event_count
    evnts
  end

  def all_events_with_hold_events(user, from_time=nil, to_time=nil,event_count=nil)
    evnts = all_events(user, from_time, to_time, event_count)
    subscribed_vehicle = subscribed_vehicle_for(user.try(:employed_by))
    evnts = evnts + subscribed_vehicle.try(:events)
    evnts
  end


  def fetch_last_event
    evnts = events.to_a || []
    last_challan = Challan.where("state NOT IN ('#{TransportOrder::CANCELED}')").where(vehicle_id: id).last
    if last_challan.present?
      evnts = evnts + last_challan.events if last_challan.events.present?
      requestable_evnts = last_challan.requestable&.events&.where(event_type: Lr::EXTERNAL_TRACKING_EVENT_TYPES)
      evnts += requestable_evnts if requestable_evnts.present?
    end
    evnts.sort! {|a,b| b <=> a}
    evnts_desc = evnts.first.try(:description)
    evnts_desc = evnts.first.try(:event_location) if evnts.first.try(:event_location).present?
    evnts_desc = evnts.first.event_location_facility.try(:company_and_city_name) if evnts.first.try(:event_location_facility).present?
    evnts_desc
  end

  def subscribed_vehicle_for(company)
    company_id = company.is_a?(Company) ? company.id : company
    subscribed_vehicles.where(company_id: company_id).last if company_id.present?
  end

  def create_or_update_subscribed_vehicle!(current_user,status)
    raise "Unknown company" if current_user.blank?
    SubscribedVehicle.transaction do
      subscribed_vehicle = subscribed_vehicle_for(current_user.company.id)
      if subscribed_vehicle.blank?
         subscribed_vehicle = subscribed_vehicles.create!(company_id: current_user.company.id, last_inspected_by: current_user.id, last_inspected_status: status, last_inspected_at: Time.now)
      else
         subscribed_vehicle.update_attributes!(company_id: current_user.company.id, last_inspected_by: current_user.id, last_inspected_status: status, last_inspected_at: Time.now)
      end
       subscribed_vehicle.create_general_event({creator_id: current_user.id, description: "Vehicle Inspected(#{subscribed_vehicle.last_inspected_status})"})
       subscribed_vehicle
    end 
  end

  def vehicle_subscription(company_ids=[])
    company_ids = company_ids - subscribed_vehicles.map(&:company_id)
    return if company_ids.blank?
    company_ids.map{|c_id| subscribed_vehicles.create(company_id: c_id)}
  end

  # def all_active_challans(shipper_id)
  #   Challan.where(vehicle_id: self.id, state: TransportOrder::DISPATCHED).where(shipper_id: shipper_id)
  # end

  def create_general_event(attrs, event_type = Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => attrs[:creator_id],
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :description => attrs[:description])
  end

  def latest_adhoc_avo_for(_to, contract, date)
    cycle_start_date, cycle_end_date = billing_cycle_dates(contract, date)
    query = attached_vehicle_orders.where(shipper_id: _to.shipper_id, service_provider_id: _to.service_provider_id)
    query = query.where("attached_vehicle_id is null")
    query = query.where("vehicle_arrived_at >= ?", cycle_start_date.midnight) 
    query = query.where("vehicle_arrived_at <= ?", cycle_end_date.end_of_day)
    query = query.order("vehicle_arrived_at DESC")
    query.select { |avo| avo.invoice.blank? || (avo.invoice.in_progress? && avo.date_within_invoice_range?(date)) }.first
  end

  def billing_cycle_dates(contract, date)
    if contract.attached_vehicle_period.present? && contract.attached_vehicle_period == Contract::BILLING_CYCLE_PERIOD_DAILY
      [date.midnight, date.end_of_day]
    else
      unless contract.billing_cycle_period.eql?(Contract::BILLING_CYCLE_PERIOD_NEVER)
        contract.invoice_duration_dates_per_billing_cycle(date.to_date)
      else
        [date.beginning_of_month, date.end_of_month]
      end
    end
  end

  def defaul_service_provider(service_receiver_id)
    default = AttachedVehicle.where("? BETWEEN starts_at AND ends_at", Time.now).where(service_receiver_id: service_receiver_id,vehicle_id: self.id).first
    default.try(:service_provider_id)
  end

  def check_in_if_required(service_provider_id,current_user,truck_category_id)
    # If Vehicle is not checked in, check in while inspecting(for that facility)
    is_between_date = vehicle_availability.present? && vehicle_availability.try(:available_date) <= Time.now && Time.now <= vehicle_availability.try(:expiry_date)
    vehicle_checked_in = is_between_date && vehicle_availability.try(:is_check_in) && vehicle_availability.try(:available_at_facility_id).to_i == current_user.primary_facility.try(:id)
    record_availability!({available_at_facility_id: current_user.primary_facility.try(:id), is_check_in: true, truck_category_id: truck_category_id, service_provider_id: service_provider_id, available_at_city: current_user.primary_facility.try(:city), available_at_state: current_user.primary_facility.try(:state), creator_company_id: current_user.company_id}) unless vehicle_checked_in
  end

  def service_order_display_string
    "Vehicle: #{registration_number}"
  end

  def vendor_attached_vehicles(receiver_id, current_date)
    av_ids = attached_vehicle_replacements.where("? BETWEEN start_date AND end_date", current_date).map(&:attached_vehicle_id)
    if av_ids.present?
      AttachedVehicle.where(id: av_ids, service_receiver_id: receiver_id)
    elsif attached_vehicles.present?
      avs = attached_vehicles.where(service_receiver_id: receiver_id).where("? BETWEEN starts_at AND ends_at", current_date)
      avs.where("NOT EXISTS (Select '1' from attached_vehicle_replacements where attached_vehicle_id = attached_vehicles.id AND ? BETWEEN start_date AND end_date)", current_date)
    else
      []
    end
  end

   def email_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :registration_number, :service_provider_name, :truck_category_name, :managed_by_company_name, :owners_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_message_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :registration_number, :service_provider_name, :truck_category_name, :managed_by_company_name, :owners_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def sms_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('event-description', event.try(:description))
    end

    methods = [:id, :registration_number, :service_provider_name, :truck_category_name, :managed_by_company_name, :owners_name]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def service_provider
    last_active_challan.try(:service_provider).presence || owned_by_company
  end

  def service_provider_name
    service_provider.try(:name)
  end

  def managed_by_company_name
    managed_by_company.try(:name)
  end

  def service_provider_facilities(event=nil)
    _service_providers = [vehicle_availability&.service_provider, owned_by_company, creator_company].compact

    [[vehicle_availability.try(:available_at_facility), creator.try(:primary_facility)], [], 
     _service_providers.map(&:primary_facility), [event.try(:event_location_facility_for, _service_providers.map(&:id))]]
  end

  def customer_facilities(event=nil)
    _customers = [managed_by_company, creator_company].compact
    [[], [], _customers.map(&:primary_facility), [event.try(:event_location_facility_for, _customers.map(&:id))]]
  end

  def creator_company
    @creator_company ||= creator.try(:company)
  end

  def shipx_customer
    @shipx_customer ||= case
                        when vehicle_availability.try(:service_provider).try(:shipx_customer?) then vehicle_availability.try(:service_provider)
                        when owned_by_company.try(:shipx_customer?) then owned_by_company
                        when creator_company.try(:shipx_customer?) then creator_company
                        else vehicle_availability.try(:service_provider).try(:shipx_customer) || owned_by_company.try(:shipx_customer?) || creator_company.try(:shipx_customer) || vehicle_availability.try(:service_provider) || owned_by_company || creator_company
                        end
  end

  def document_status
    return status = 'NA' if fc_expiring_at.blank? && permit_expiring_at.blank? && insurance_expiring_at.blank? && pollution_control_expiring_at.blank?
    status = fc_expiring_at.present? && fc_expiring_at&.to_date < Time.now.to_date
    status ||= permit_expiring_at.present? && permit_expiring_at&.to_date < Time.now.to_date
    status ||= insurance_expiring_at.present? && insurance_expiring_at&.to_date < Time.now.to_date
    status ||= pollution_control_expiring_at.present? && pollution_control_expiring_at&.to_date < Time.now.to_date
    status ? EXPIRED : ACTIVE
  end

  def document_status_detail
    status = []
    return status.push('NA') if fc_expiring_at.blank? && permit_expiring_at.blank? && insurance_expiring_at.blank? && pollution_control_expiring_at.blank?
    
    status.push(" FC Expired") if fc_expiring_at.present? && fc_expiring_at&.to_date < Time.now.to_date
    status.push(" Permit Expired") if permit_expiring_at.present? && permit_expiring_at&.to_date < Time.now.to_date
    status.push(" Insurance Expired") if insurance_expiring_at.present? && insurance_expiring_at&.to_date < Time.now.to_date
    status.push(" Pollution control Expired") if pollution_control_expiring_at.present? && pollution_control_expiring_at&.to_date < Time.now.to_date
    status.join(',')
  end

  def last_active_trip
    @last_active_trip ||= last_active_challan.requestable if last_active_challan.present?
  end

  def driver_mobile_number
    last_active_challan.try(:driver1_mobile_number)
  end

  def inspection_status_for(company)
    return unless company.present?
    subscribed_vehicle = subscribed_vehicle_for(company)
    subscribed_vehicle.try(:last_inspected_status)
  end

  def can_allow_check_in_for_subsequent_facilities(facility_id)
    return false if facility_id.blank? || last_active_trip.blank? || !last_active_trip.is_a?(Manifest)
    manifest = last_active_trip
    stop_facility_ids = manifest.planned_stops.map(&:facility_id).uniq

    vehicle_availability.present? && [VehicleAvailability::GATE_CHECK_IN_ALLOWED, VehicleAvailability::GATE_CHECK_OUT_ALLOWED, VehicleAvailability::BOOKED].include?(vehicle_availability.status) &&
    vehicle_availability.manifest_or_challan_number == manifest.try(:number) && manifest.try(:dispatched?)
    stop_facility_ids.include?(vehicle_availability.try(:available_at_facility_id).to_i)
  end

  def can_record_dock?(user)
    last_active_trip.present? && last_active_trip.is_a?(Manifest) && last_active_trip.origin_facility == user.primary_facility && user.has_privilege?(:can_record_dock)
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

  private

  def build_creation_event
    self.events.build(description: "Vehicle record created",
                      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::VEHICLE_CREATED).try(:id),
                      event_location: self.creator&.primary_facility.try(:full_name),
                      event_location_facility_id: self.creator&.facility_id,
                      occurred_at: Time.current)
  end

  def build_subscribed_vehicle
    return unless company_id.present?
    self.subscribed_vehicles.build(company_id: company_id)
  end

  def build_subscribed_vehicle_for_shipx_customer
    return unless creator_company&.shipx_customer.present?
    return if creator_company.shipx_customer.id == company_id
    self.subscribed_vehicles.build(company_id: creator_company.shipx_customer.id)
    self.save!
  end
  
  def sanitize_registration_number
    if changed? && changes['registration_number'].present?
      self.registration_number = Vehicle.sanitize(registration_number)
    end
  end

  def update_truck_category_for_availability
    return if vehicle_availability.blank?
    vehicle_availability.update_attributes(truck_category_id: truck_category_id) if self.truck_category_id != vehicle_availability.truck_category_id
  end
end

# == Schema Information
#
# Table name: vehicles
#
#  id                            :integer          not null, primary key
#  registration_number           :string(20)
#  owners_name                   :string(100)
#  permit_number                 :string(50)
#  chasis_number                 :string(50)
#  insurance_number              :string(50)
#  insurancecopy_file_name       :string(255)
#  insurancecopy_content_type    :string(255)
#  insurancecopy_file_size       :integer
#  rcbookcopy_file_name          :string(255)
#  rcbookcopy_content_type       :string(255)
#  rcbookcopy_file_size          :integer
#  vehicle_category              :string(255)
#  creator_id                    :integer
#  updater_id                    :integer
#  created_at                    :datetime
#  updated_at                    :datetime
#  insurance_with                :string(60)
#  engine_number                 :string(25)
#  truck_category_id             :integer
#  manufacturer_name             :string(255)
#  manufactured_on               :string(255)
#  manufacturer_model            :string(255)
#  np_available                  :boolean
#  permit_expiring_at            :datetime
#  fc_status                     :string(255)
#  is_blacklisted                :boolean
#  blacklist_reason_code         :string(255)
#  notes                         :text
#  gps_device_id                 :integer
#  managed_by_company_id         :integer
#  owned_by_company_id           :integer
#  insurance_expiring_at         :datetime
#  fc_expiring_at                :datetime
#  manufactured_year             :integer
#  fastag_number                 :string(255)
#  pollution_control_number      :string(255)
#  pollution_control_expiring_at :datetime
#
# Indexes
#
#  index_vehicles_on_id                   (id)
#  index_vehicles_on_registration_number  (registration_number)
#
