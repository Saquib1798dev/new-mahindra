class Driver < ActiveRecord::Base
  include TranstechHelper
  include WithScopeConcern
   
  validates_presence_of   :name, :mobile_number
  before_validation       :sanitize_numbers
  validates_uniqueness_of :mobile_number, if: Proc.new { |d| d.mobile_number_changed? }
  validates_uniqueness_of :license, :allow_blank => true, if: Proc.new { |d| d.license_changed? }
  validate                :mobile_number_format
  has_many                :driver_tracking_statuses
  has_many                :subscribed_drivers, dependent: :destroy
  has_many                :events,      as: :eventable,  dependent: :destroy
  has_many                :attachments, as: :attachable, dependent: :destroy, class_name: '::Attachment'
  has_many                :payment_accounts,  as: :payment_account_entity,  :dependent => :destroy
  has_many                :ledgers,  as: :ledgerable,  :dependent => :destroy
  before_validation       :set_aadhar_number
  before_validation       :set_pan_number
  attr_accessor           :country_code
  validate                :validate_age
  #before_create           :build_creation_event

  acts_as_xapian texts: [:license, :name, :searchable_mobile_number]

  def mobile_number_format   
    unless mobile_number.blank?
      prefix = '+' if country_code.blank?
      errors.add(:base, "Please enter valid phone number") unless TranstechHelper.valid_for_country?([prefix, mobile_number].join, country_code)  
    end
  end

  def searchable_mobile_number
    mobile_number[2..12] if mobile_number.present?
  end

  def contact_info
    [name, mobile_number, license].select(&:present?).join(' / ')
  end

  def name_and_license
    [name, license].select(&:present?).join(' / ')
  end

  def sanitize_numbers
    self.mobile_number = TranstechHelper.normalize_phone(mobile_number, false, country_code).presence || mobile_number.presence
    self.license = self.license.gsub(/\s/, '').upcase if self.license.present?
  end

  def set_pan_number
    return unless pan_number_changed?
    masked_pan_num = self.class.masked_data(pan_number_was)
    self.pan_number = pan_number_was if masked_pan_num == pan_number
  end

  def set_aadhar_number
    return unless aadhar_number_changed?
    masked_aadhar_num = self.class.masked_data(aadhar_number_was)
    self.aadhar_number = aadhar_number_was if masked_aadhar_num == aadhar_number
  end

  def self.masked_data(data)
    return data unless data.to_s.size >= 4
    "X"*(data.size-4) + data[-4..-1]
  end

  def masked_aadhar_number
    Driver.masked_data(aadhar_number)
  end

  def masked_pan_number
    Driver.masked_data(pan_number)
  end

  def autocomplete_data
    { id: id,
      name: name,
      label: contact_info,
      value: TranstechHelper.parse_mobile_number(mobile_number),
      country_code: TranstechHelper.get_country_code(mobile_number),
      normalized_phone: TranstechHelper.normalize_phone(mobile_number),
      license: license,
      name_and_license: name_and_license,
      pan_number: masked_pan_number,
      aadhar_number: masked_aadhar_number,
      licence_expiring_at: licence_expiring_at
    }
  end
 
  def self.get_driver(mo)
    return nil if mo.blank?
    self.where(mobile_number: mo).last
  end

  def completed_trip
    self.driver_tracking_statuses.where(tracking_status: DriverTrackingStatus::CLOSED).order(:closed_time).map(&:challan).flatten.compact.last
  end

  def active_trip
    incomplete_trips.first
  end

  def planned_trip
    incomplete_trips.last if incomplete_trips.size > 1
  end

  def incomplete_trips
    return @incomplete_trips unless @incomplete_trips.nil?
    @incomplete_trips = []
    challans = self.driver_tracking_statuses.where('tracking_status <> ?', DriverTrackingStatus::CLOSED).order(:id).includes(:challan).map(&:challan).compact
    challans.select { |c| c.canceled? || c.delivered? }.map(&:close_driver_tracking_status_records!)
    @incomplete_trips = challans.reject { |c| c.canceled? || c.delivered? }.sort_by { |c| c.dispatched? ? [0, c.id] : [1, c.id] }.first(2)
  end

  def shipx_customer_id
    subscribed_drivers.first&.company&.shipx_customer_id
  end

  def license_number
    self.license
  end

  def driver_subscription(company_ids=[])
    company_ids = company_ids - subscribed_drivers.map(&:company_id)
    return if company_ids.blank?
    company_ids.map{|c_id| subscribed_drivers.create(company_id: c_id)}
  end

  def active_payment_accounts
    payment_accounts.where(active: true)
  end

  def active_payor_payment_accounts
    payment_accounts.where(active: true, can_pay_from: true)
  end

  def active_payee_payment_accounts
    payment_accounts.where(active: true, can_receive_into: true)
  end

  def ledgers_owned_by_company(company)
    ledgers.where(company_id: company.id)
  end

  def active_ledgers_owned_by_company(company)
    ledgers_owned_by_company(company).where(active: true)
  end

  def active_ledgers(company)
    active_ledgers_owned_by_company(company)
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
  
  def self.driver_facility_ids(requestable_type, requestable_id, current_user)
    facility_ids = []
    if requestable_type == "Lr"
      lr = Lr.find_by_id(requestable_id)
      facility_ids = [lr.try(:serving_facility_at_origin_id), lr.try(:serving_facility_at_destination_id)]
    elsif requestable_type == "VehicleOrder"
      vehicle_order = VehicleOrder.find_by_id(requestable_id)
      facility_ids = [vehicle_order.try(:serving_facility_at_origin_id), vehicle_order.try(:serving_facility_at_destination_id)]
    elsif requestable_type == "Manifest"
      manifest = Manifest.find_by_id(requestable_id)
      facility_ids =[manifest.try(:origin_facility_id), manifest.try(:final_destination_facility_id)]
    elsif requestable_type == "Request" || requestable_type == "Quote"
      facility_ids = [current_user.try(:facility_id)]
    elsif requestable_type == "AttachedVehicle"
      attached_vehicle = AttachedVehicle.find_by_id(requestable_id)
      facility_ids = [attached_vehicle.try(:facility_id)]
    end
    facility_ids.compact.uniq
  end

  private

  def build_creation_event
    self.events.build(description: "Driver record created",
                      event_master_record_id: EventMasterRecord.find_or_create_by_entity_type_and_name(self.class.name, Event::CREATED).try(:id),
                      occurred_at: Time.current)
  end

  def validate_age
    if date_of_birth.present? && date_of_birth > 18.years.ago.to_date
      errors.add(:driver,'should be over 18 years old')
    end
  end

end

# == Schema Information
#
# Table name: drivers
#
#  id                       :integer          not null, primary key
#  name                     :string(100)
#  mobile_number            :string(20)
#  license                  :string(255)
#  licensecopy_file_name    :string(255)
#  licensecopy_content_type :string(255)
#  licensecopy_file_size    :integer
#  created_at               :datetime
#  updated_at               :datetime
#  company_id               :integer
#  pan_number               :string(255)
#  aadhar_number            :string(255)
#  bank_name                :string(255)
#  account_number           :string(255)
#  bank_branch              :string(255)
#  licence_expiring_at      :date
#
# Indexes
#
#  index_drivers_on_id    (id)
#  index_drivers_on_name  (name)
#
