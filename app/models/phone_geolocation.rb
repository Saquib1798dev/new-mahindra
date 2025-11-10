class PhoneGeolocation < ActiveRecord::Base
  GPS_TRACKING_EVENTS = [Event::VEHICLE_REACHED, Event::VEHICLE_LEFT, Event::IN_TRANSIT, Event::NO_NEW_UPDATE, Event::REACHED_DESTINATION]
  TRANSPORTER_EVENTS = [Event::OUT_FOR_DELIVERY, Event::OUT_FOR_PICKUP]
  ALL_TRACKABLE_EVENTS = GPS_TRACKING_EVENTS + TRANSPORTER_EVENTS

  belongs_to          :gps_device
  belongs_to          :eventable, polymorphic: true
  belongs_to          :vehicle_service_provider, class_name: 'ServiceProvider'
  belongs_to          :event_location_facility, class_name: 'Facility'

  before_validation          :sanitize_phone_number
  before_validation          :sanitize_vehicle_number
  before_validation          :set_vehicle_service_provider_id
  before_validation          :set_gps_device_id
  before_validation          :set_eventable
  before_validation          :set_event_location_facility_id
  validates_inclusion_of     :event_type, in: GPS_TRACKING_EVENTS, allow_blank: true, unless: Proc.new { |geo| geo.reported_by == TransporterGpsIntegration::API_NAME}
  validates_inclusion_of     :event_type, in: ALL_TRACKABLE_EVENTS, allow_blank: true, if: Proc.new { |geo| geo.reported_by == TransporterGpsIntegration::API_NAME}
  validate                   :validate_phone_number, if: Proc.new { |geo| geo.phone_number.present? }

  after_create               :record_event_offline

  attr_accessor   :vehicle_service_provider_code,
                  :gps_service_provider_id,
                  :event_location_facility_code

  def record_event_offline(re_record=false)
    if (!event_location.blank? || !event_location_facility.try(:print_name).blank?)
      if SidekiqWorker.is_worker_active?(RecordEventWorker)
        Rails.logger.info("▶ Sidekiq active - enqueuing RecordEventWorker for #{self.class}(#{self.id})")
        RecordEventWorker.perform_in(30.second, self.class.name, self.id, re_record)
      else
        Rails.logger.info("🔁 Sidekiq inactive - falling back to Delayed Job for record_event on #{self.class}(#{self.id})")
        self.send_later(:record_event, re_record)
      end
    end 
  end

  def record_event(re_record=false)
    return unless eventable.present? && (!event_recorded? || re_record)
    if !eventable.respond_to?(:can_record_tracking_update?) || eventable.can_record_tracking_update?(logged_at, event_type)
      if [Event::VEHICLE_LEFT, Event::VEHICLE_REACHED, Event::REACHED_DESTINATION].include?(event_type) && eventable.is_a?(Manifest) && eventable.get_extension_flag_for_lr_level_event
        valid_lrs = get_eventable_for_event_based_on_location_id
        Rails.logger.info("inside record event valid_lrs #{valid_lrs&.inspect}")
        valid_lrs.each do |lr|
          generate_event_from_phone_geolocation(lr)
          sleep 15
        end
      else
        generate_event_from_phone_geolocation
      end
    end
  end

  private

  def generate_event_from_phone_geolocation(eventable_obj=eventable)
      PhoneGeolocation.transaction do
        curr_time = Time.current
        occurred_at = (logged_at.present? && logged_at < curr_time) ? logged_at : curr_time
        eventable_obj.events.create!(description: event_description,
                               occurred_at: occurred_at,
                               reported_by: reported_by || 'GPS Tracking',
                               creator_id: recorded_by.presence || "",
                               event_location: event_location_description,
                               event_location_facility_id: event_location_facility_id,
                               event_master_record_id: event_master_record_id(eventable_obj),
                               lat: lat,
                               lng: lng,
                               temperature: temperature)
        self.update_attributes(event_recorded: true) unless event_recorded?
      end
  end

  def event_master_record_id(eventable_obj=eventable)
    return nil unless eventable_obj.present?
    EventMasterRecord.where(entity_type: eventable_obj.class.name).
                      where(name: event_type.presence || Event::VEHICLE_REACHED).
                      select(:id).map(&:id).first
  end

  def event_description
    case event_type
    when Event::IN_TRANSIT then "At #{event_location_description}"
    when Event::VEHICLE_LEFT then "Left from #{event_location_description}"
    when Event::NO_NEW_UPDATE then "#{event_location_description}"
    else "Reached #{event_location_description}"
    end
  end

  def event_location_description
    event_location.presence || event_location_facility.try(:print_name) || "At #{lat},#{lng}"
  end

  def sanitize_phone_number
    self.phone_number = TranstechHelper.normalize_phone(phone_number, false) if phone_number.present?
  end

  def sanitize_vehicle_number
    self.vehicle_number = Vehicle.sanitize(vehicle_number) if vehicle_number.present?
  end

  def validate_phone_number
    # Not counting the beginning +91 or 0, phone number should have 10 digits
    if phone_number.present? &&
        phone_number.gsub(/\D+/, '').gsub(/^91/, '').gsub(/^0/, '').length != 10
        errors.add(:phone_number, "seems to be incorrect. Please check the number of digits")
    end
  end

  def set_vehicle_service_provider_id
    if vehicle_service_provider_id.blank? && vehicle_service_provider_code.present?
      self.vehicle_service_provider_id = ServiceProvider.where(code: vehicle_service_provider_code).select(:id).map(&:id).first.presence || 
                                           ServiceProvider.where(name: vehicle_service_provider_code).select(:id).map(&:id).first
    end
  end

  def set_gps_device_id
    if gps_device_id.blank? && gps_device_identifier.present? && gps_service_provider_id.present?
      self.gps_device_id = GpsDevice.where(service_provider_id: gps_service_provider_id, identifier: gps_device_identifier).select(&:id).map(&:id).first
    end
  end

  def set_eventable
    return if eventable_type.present? && eventable_id.present?
    self.eventable = get_challan || get_manifest
  end

  def set_event_location_facility_id # TODO: facility code may be duplicated across companies
    # Note: Here we are assuming API is taking Location_id as id earlier it was taking code and checking code.
    if event_location_facility_id.blank? && event_location_facility_code.present?
      fc = Facility.where(id: event_location_facility_code).last
      # fc_id = Facility.where(code: event_location_facility_code).select(:id).map(&:id).first unless fc_id.present?
      self.event_location_facility_id = fc&.id if fc.present?
      self.event_location = fc&.name if fc.present?
    end
  end

  def get_challan
    return unless shipment_identifier.present?
    query = Challan.where(number: shipment_identifier)
    #query = query.where(service_provider_id: vehicle_service_provider_id) if vehicle_service_provider_id.present? #temporarily turning off
    query = query.select('id, vehicle_id')

    return query.detect { |c| c.vehicle_number == vehicle_number }
  end

  def get_eventable_for_event_based_on_location_id
    eventable.lrs.select{|lr| lr.consignor_address_id == event_location_facility_id || lr.consignee_address_id == event_location_facility_id }
  end

  def get_manifest
    return unless shipment_identifier.present?

    query = Manifest.where(number: shipment_identifier)
    if false && vehicle_service_provider_id.present? # temporarily turning off
      query = query.joins(:booked_procurement_response)
      query = query.where('responses.service_provider_id = ?', vehicle_service_provider_id)
    end
    query = query.select('manifests.id, manifests.vehicle_number')

    return query.detect { |m| m.vehicle_number == vehicle_number }
  end

  def self.find_shipment_by(number, attrs={})
    return nil if number.blank?
    _tros = TransportOrder.where(number: number).where("state != ?", Lr::CANCELED).all

    challans = []
    _tros.each do |_tro|
      if _tro.is_a?(Lr)
        challans << (_tro.challan.is_a?(VehicleOrder) ? _tro.challan.challan : _tro.challan)
      else
        challans << _tro
      end
    end

    shipments = challans.select{|ch| ch.is_a?(Challan) }.uniq
    shipments = shipments.select{|ch| find_shipment_by_additional_data(ch, attrs)}
    if shipments.blank?
      shipments = Manifest.where(number: number)
      shipments = shipments.select {|sh| _ch = sh.challan.is_a?(VehicleOrder) ? sh.challan.challan : sh.challan; find_shipment_by_additional_data(_ch, attrs)}
    end

    shipments.size == 1 ? shipments.last : nil
  end

  def self.find_shipment_by_additional_data(challan, attrs={})
    return false if challan.blank?
    if attrs[:driver_phone_number].blank?
      return false if attrs[:gps_identifier].blank? || (challan.gps_device.try(:identifier) != attrs[:gps_identifier])
      return false if attrs[:vehicle_number].blank? || (challan.try(:vehicle_number) != attrs[:vehicle_number])
    else
      return false if (challan.driver1_mobile_number != attrs[:driver_phone_number])
    end
    true
  end

  # def self.get_service_provider_value(challan)
  #   @deployed_date ||= Time.parse("08/10/2018")
  #   actual_dispatched_at = challan.events.select{|e| e.event_type == Event::DISPATCHED}.try(:last).try(:created_at)
  #   if actual_dispatched_at.present? && actual_dispatched_at < @deployed_date
  #     challan.service_provider.try(:code).presence || challan.service_provider.try(:name).presence
  #   else
  #     "#{challan.service_provider.try(:name)} |#{challan.service_provider.try(:code)}"
  #   end
  # end
end

# == Schema Information
#
# Table name: phone_geolocations
#
#  id                          :integer          not null, primary key
#  phone_number                :string(20)
#  logged_at                   :datetime
#  lat                         :decimal(10, 7)
#  lng                         :decimal(10, 7)
#  created_at                  :datetime
#  updated_at                  :datetime
#  gps_device_id               :integer
#  event_type                  :string(50)
#  event_location              :string(256)
#  gps_device_identifier       :string(256)
#  shipment_identifier         :string(256)
#  eventable_type              :string(64)
#  eventable_id                :integer
#  vehicle_number              :string(16)
#  vehicle_service_provider_id :integer
#  event_location_facility_id  :integer
#  event_recorded              :boolean          default(FALSE)
#  temperature                 :float
#  reported_by                 :string(255)
#  recorded_by                 :string(255)
#