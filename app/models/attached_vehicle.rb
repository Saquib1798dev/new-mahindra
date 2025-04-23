class AttachedVehicle < ActiveRecord::Base

  TARGET_UOM_TYPES = ['Month']
  include Xmlable


  belongs_to  :service_provider
  belongs_to  :service_receiver, class_name: 'Company'
  belongs_to  :vehicle
  belongs_to  :driver
  belongs_to  :contract
  belongs_to  :facility
  belongs_to  :attached_vehicle
  belongs_to  :truck_category
  has_one     :vehicle_availability, through: :vehicle
  has_many    :attached_vehicle_replacements, dependent: :destroy
  has_many    :dynamic_attached_vehicles, dependent: :destroy
  has_many    :events, as: :eventable, dependent: :destroy
  has_many    :provided_vehicles, foreign_key: :attached_vehicle_id, class_name: 'AttachedVehicle', dependent: :destroy
  # multiple AttachedVehicleOrders, one for each billing period
  # during which this vehicle has been active
  has_many :attached_vehicle_orders do
    def latest
      order("vehicle_arrived_at DESC").first
    end
  end

  accepts_nested_attributes_for :provided_vehicles, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs['service_receiver_id'].blank? }

  attr_accessor     :vehicle_number, :driver_number, :country_code
  attr_accessor     :type # Can be "leased" or "provided". Used
                          # for validation

  before_validation :set_vehicle_id_from_vehicle_number

  validates_presence_of :vehicle_id, message: "not found. Should be added to vehicles listing first", if: Proc.new { |av| av.name.blank? }
  validates_presence_of :service_provider, :service_receiver, :facility, :starts_at, :ends_at, :truck_category
  validate :start_date_is_within_contract_validity, if: Proc.new { |av| av.contract_id.present? }
  validate :end_date_is_within_contract_validity, if: Proc.new { |av| av.contract_id.present? }
  validate :contract_should_have_correct_rating_rules, if: Proc.new { |av| av.contract_id.present? }
  validate :contract_belongs_to_service_provider, if: Proc.new { |av| av.contract_id.present? }
  validate :vehicle_attachments_should_not_overlap, if: Proc.new { |av| vehicle_id.present? && service_provider_id.present? && av.starts_at.present? && av.ends_at.present? }
  validate :driver_number_format
  # validate :leased_vehicle_should_exist_for_a_provided_vehicle
  validate :provided_vehicles_should_within_attached_vehicle, if: Proc.new { |av| av.provided_vehicles.present? }
  validates_uniqueness_of :name, :scope => [:service_receiver_id, :service_provider_id], if: Proc.new { |av| av.name.present? }

  before_save   :add_event
  after_create  :record_creation_with_vehicle
  after_create  :generate_attached_vehicle_order, if: Proc.new { |av| av.starts_at.midnight <= Time.zone.now }
  after_save    :set_driver_subscription,         if: Proc.new { |av| av.driver_id_previously_changed? }

  acts_as_xapian texts: [:searchable_vehicle_registration_number, :searchable_companies, :truck_category_name, :facility_name, :searchable_by_company_code]

  scope :active, -> { where("starts_at <= ? AND ends_at > ?", Time.zone.now, Time.zone.now - 1.day) }

  def facility_name
    facility.try(:name)
  end

  def driver_number_format
    unless driver_number.blank?
      prefix = '+' if country_code.blank?
      errors.add(:base, "Please enter the valid phone number for Driver") unless TranstechHelper.valid_for_country?([prefix, driver_number].join, country_code)   
    end
  end

  def vehicle_number
    @vehicle_number ||= vehicle.presence.try(:registration_number)
  end

  def in_use?
    attached_vehicle_orders.present? || Manifest.where(status: Manifest::ACTIVE, vehicle_number: vehicle_number).count.nonzero? ||
      Challan.where(archive: false).where("state NOT IN ('#{TransportOrder::DELIVERED}', '#{TransportOrder::CANCELED}')").where(attached_vehicle_id: self.id).count.nonzero?
  end


  def generate_attached_vehicle_order(date=Time.current)
    return nil unless avo_required?(date)

    latest_avo = latest_avo_for(date)

    if latest_avo.present? && latest_avo.invoice_id.blank?
      latest_avo.generate_invoice_offline(date.to_date) if contract.invoicing_required?  #generate invoice if required
    elsif latest_avo.blank?
      latest_avo = AttachedVehicleOrder.create!(default_avo_options(date)) # create avo
    end

    return latest_avo 
  end

  def current_run_status
    latest_avo = attached_vehicle_orders.latest
    if latest_avo.present?
      free, used = latest_avo.free_and_used_kms
      "Current billing cycle has #{'%.2f' % free} free Kms, #{'%.2f' % used} is used"
    end
  end

  def current_free_kms_remaining
    latest_avo = attached_vehicle_orders.latest
    if latest_avo.present?
      free, used = latest_avo.free_and_used_kms
      free > used ? free - used : 0.0
    else
      0.0
    end
  end

  def searchable_vehicle_registration_number
    vehicle.try(:searchable_vehicle_registration_number).presence || name
  end

  def searchable_companies
    [service_provider, service_receiver].select(&:present?).sort_by(&:id).uniq(&:id).map(&:name).join(', ')
  end

  def searchable_by_company_code
    [service_provider, service_receiver].select(&:present?).sort_by(&:id).uniq(&:id).map(&:code).join(', ')
  end

  def active_challans
    Challan.where(attached_vehicle_id: self.id, state: [TransportOrder::DISPATCHED, TransportOrder::CREATED])
  end

  def truck_category_name
    truck_category.try(:name).presence || vehicle&.truck_category_name
  end

  def leased_service_provider
    leased_vehicles.last.try(:service_provider)
  end

  def active_vehicle(time=Time.zone.now)
    (attached_vehicle_replacements.where("? BETWEEN start_date AND end_date", time).last.presence || self).vehicle
  end

  def create_general_event(attrs, user, event_type=Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => attrs[:creator_id] || user.presence,
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :reported_by => attrs[:reported_by],
                        :event_location => attrs[:event_location],
                        :description => attrs[:description])
  end

  def recompute(recompute_from, recompute_to, type)
    recompute_from = Time.zone.parse(recompute_from.to_s) unless recompute_from.is_a?(Time)
    recompute_to = Time.zone.parse(recompute_to.to_s) unless recompute_to.is_a?(Time)

    AttachedVehicle.transaction do
      if type == 'provided'
        #challans = []
        # active_attached_vehicles_for_period(recompute_from, recompute_to).each do |av|
        #   # Challans for each of attached vehicles for date range
        #   challans << av.active_challans_for_vehicle_for_period(recompute_from, recompute_to)
        # end
        attached_vehicle_orders.where("vehicle_arrived_at BETWEEN ? and ?",recompute_from.midnight, recompute_to.end_of_day).map(&:compute_rate_and_save)
      else #leased
        challans = active_challans_for_vehicle_for_period(recompute_from, recompute_to)
        recompute_leased_vehicle_order(challans.compact.uniq)
      end
    end
  end

  #{attached_vehicle: {start: date, end: date}}
#   def active_attached_vehicles_for_period(recompute_from, recompute_to)
#     # Get vehicles for period.
#     v_ids = active_vehicle_and_replacement_vehicle(recompute_from,recompute_to)
#     # Get attched/leased vehicle for v_id in date_range (Buyside)
#     pvs = AttachedVehicle.where(service_receiver_id: service_provider_id).where('vehicle_id in (?)',v_ids).where("starts_at <= ? AND ends_at
# >= ?", starts_at, ends_at)
#   end

  def active_challans_for_vehicle_for_period(start_date, end_date)
    v_ids = active_vehicle_and_replacement_vehicle(start_date,end_date)
    chs = Challan.where(service_provider_id: service_provider_id, shipper_id: service_receiver_id).where(vehicle_id: v_ids).uncanceled.
                where("dispatch_date BETWEEN ? and ?",start_date.midnight, end_date.end_of_day).preload(:vehicle)
  end

  def replacements_between(from_date, end_date)
     attached_vehicle_replacements.where('start_date <= ?', end_date).where('end_date >= ?', from_date)
  end

  def active_vehicle_and_replacement_vehicle(start_date,end_date)
    ([vehicle_id] + replacements_between(start_date, end_date).map(&:vehicle_id)).compact.uniq
  end

  # def recompute_provided_vehicle_order(challans)
  #   challans.map do |ch|
  #     parent_lrs = ch.send(:parent_lrs)
  #     pvo = parent_lrs.select(&:attached_vehicle_order_id).compact.first.try(:attached_vehicle_order)
  #     continue = pvo.present? ? pvo.edit_charge? : parent_lrs.select(&:automatic_charge_computation_required?).detect(&:edit_charge?)
  #     next unless continue
  #     leased_vehicle = ch.try(:get_attached_vehicle_id, ch.vehicle)
  #     if leased_vehicle.blank? && ch.attached_vehicle_id.present?
  #       ch.remove_avo_for(Challan::BOTH_SIDE)
  #     else
  #       ch.attached_vehicle_id = leased_vehicle.try(:id)
  #       ch.save!
  #       ch.send(:process_attached_vehicle)
  #     end#senthil Attached Vehicle Recompute required Both BUY and SELL side
  #   end
  # end

  def recompute_leased_vehicle_order(challans)
    challans = challans.select(&:edit_charge?)
    challans.map do |ch|
      leased_vehicle = ch.try(:get_attached_vehicle_id, ch.vehicle)
      if leased_vehicle.blank? && ch.attached_vehicle_id.present?
        ch.remove_avo_for(Challan::BOTH_SIDE)
      else
        ch.attached_vehicle_id = leased_vehicle.try(:id)
        ch.save!
        ch.send(:process_attached_vehicle)
        ch.attached_vehicle_order.try(:compute_rate_and_save)
        ch.try(:parent_lrs).to_a.map(&:attached_vehicle_order).compact.uniq.map(&:compute_rate_and_save)
      end
    end
    challans.map(&:attached_vehicle_order).uniq.compact.map(&:compute_rate_and_save)
  end
  
  def start_end_date_is_within_contract_validity
    from_date = starts_at.midnight > contract.start_date.midnight ? starts_at.midnight : contract.start_date.midnight
    to_date = ends_at.end_of_day < contract.end_date.end_of_day ? ends_at.end_of_day : contract.end_date.end_of_day
    [from_date,to_date]
  end

  def display_name
    name.presence || vehicle_number
  end

  def provided_vehicle_for(shipper_id=nil, date=Date.today)
    pvs = shipper_id.present? ? provided_vehicles.where(service_receiver_id: shipper_id) : provided_vehicles
    pvs.where("? BETWEEN starts_at AND ends_at", date)
  end

  def dynamic_provided_vehicle_for(shipper_id=nil, date=Date.today)
    pvs = shipper_id.present? ? provided_vehicles.where(service_receiver_id: shipper_id) : provided_vehicles
    pvs.where("? BETWEEN starts_at AND ends_at AND attached_vehicles.vehicle_id is NULL", date)
  end

  protected

  def set_vehicle_id_from_vehicle_number
    vehicle_id = Vehicle.find_by_registration_number(@vehicle_number).try(:id) if @vehicle_number.present?
  end

  def start_date_is_within_contract_validity
    if contract.present? && starts_at.present? && !starts_at.between?(contract.start_date.midnight, contract.end_date.end_of_day)
      errors.add(:starts_at, "not within contract validity range")
    end
  end

  def end_date_is_within_contract_validity
    if contract.present? && ends_at.present? && !ends_at.between?(contract.start_date.midnight, contract.end_date.end_of_day)
      errors.add(:ends_at, "not within contract validity range")
    end
  end

  def provided_vehicles_should_within_attached_vehicle
    if provided_vehicles.present? && ( (!provided_vehicles.map(&:starts_at).any?{ |e| e.nil? }  && !provided_vehicles.map(&:starts_at).min.between?(starts_at.midnight, ends_at.end_of_day)) || (!provided_vehicles.map(&:ends_at).any?{ |e| e.nil? } && !provided_vehicles.map(&:ends_at).max.between?(starts_at.midnight, ends_at.end_of_day)) )
      errors.add(:provided_vehicles, "not within leased vehicle validity range")
    end
  end

  def contract_belongs_to_service_provider
    if contract.present? && !service_receiver.attached_vehicle_contracts_for(service_provider_id).include?(contract)
      errors.add(:contract_id, "does not belong to service provider")
    end
  end

  def contract_should_have_correct_rating_rules
    unless self.contract.present? && self.contract.rating_rules.where(charge_type: RatingRule::FREIGHT_CHARGE).find { |rule| self.truck_category_id == rule.serviced_truck_category.try(:truck_category_id) }
      errors.add(:contract_id, "does not have rule for this vehicle type")
    end
  end

  def vehicle_attachments_should_not_overlap
    if AttachedVehicle.where("starts_at <= :e AND :s <= ends_at", {s: starts_at.midnight, e: ends_at.end_of_day}).where(vehicle_id: vehicle_id, service_receiver_id: service_receiver_id).where(new_record? ? "id IS NOT NULL" : ["id != ?", id]).count > 0
      errors.add(:vehicle_id, "has already been attached")
    end

    if AttachedVehicle.where("starts_at <= :e AND :s <= ends_at", {s: starts_at.midnight, e: ends_at.end_of_day}).where(vehicle_id: vehicle_id, service_provider_id: service_provider_id).where(new_record? ? "id IS NOT NULL" : ["id != ?", id]).count > 0
      errors.add(:vehicle_id, "has already been attached")
    end

    if AttachedVehicleReplacement.where("start_date <= :e AND :s <= end_date", {s: starts_at.midnight, e: ends_at.end_of_day}).where(vehicle_id: vehicle_id, is_temporary: true).count > 0
      errors.add(:vehicle_id, "has already been used for some attached/provided vehicle replacement")
    end
  end

  def leased_vehicles
    AttachedVehicle.where(vehicle_id: vehicle_id).
          where(service_receiver_id: service_provider_id).
          where("starts_at <= ? AND ends_at >= ?", starts_at, ends_at)
  end

  # def leased_vehicle_should_exist_for_a_provided_vehicle
  #   if @type.eql?('provided')
  #     unless leased_vehicles.count == 1
  #       errors.add(:base, "Leased vehicle must exist for a provided vehicle")
  #     end
  #   end
  # end

  def add_event
    if self.changes.present?
      description = if new_record?
                      "Attached Vehicle recorded"
                    else
                      "Updated: " + self.changes.map { |attr, val| "#{attr.humanize} changed from #{val.first || '-'} to #{val.last || '-'}" }.join(', ')
                    end
      events.build(description: description,
                   event_master_record_id: EventMasterRecord.find_by_entity_type_and_name("Vehicle", Event::VEHICLE_CREATED).try(:id),
                   occurred_at: Time.current)
    end
  end

  def record_creation_with_vehicle
    if vehicle.present?
      vehicle.events.create(description: "Attached by #{service_provider.name} to #{service_receiver.name}",
                            event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(vehicle.class.name, Event::VEHICLE_UPDATED).try(:id),
                            occurred_at: Time.current)
    end
  end

  def avo_required?(date)
    # there should be a contract present
    # date should be within attached vehicle's active period or contracts 
    is_required = contract.present? &&
                    date >= starts_at.midnight &&
                    date <= ends_at.end_of_day &&
                    date >= contract.start_date.midnight &&
                    date <= contract.end_date.end_of_day
    (is_required && (contract.attached_vehicle_attachment_period == Contract::BILLING_CYCLE_PERIOD_DAILY.humanize && contract.calendar_id.present?)) ? contract.calendar.try(:open_on_day?, date) : is_required
  end

  def latest_avo_for(date)
    cycle_start_date, cycle_end_date = billing_cycle_dates(date)
    query = attached_vehicle_orders
    query = query.where("vehicle_arrived_at >= ?", cycle_start_date.midnight) 
    query = query.where("vehicle_arrived_at <= ?", cycle_end_date.end_of_day)
    query = query.order("vehicle_arrived_at DESC")
    query.select { |avo| avo.invoice.blank? || (avo.invoice.in_progress? && avo.date_within_invoice_range?(date)) }.first
  end

  def billing_cycle_dates(date)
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

  def default_avo_options(date)
    _start_date = [billing_cycle_dates(date).first.midnight, starts_at.midnight].max
    _end_date   = [billing_cycle_dates(date).last.end_of_day, ends_at.end_of_day].min
    {attached_vehicle_id: id,
      vehicle_id: vehicle_id,
      truck_category_id: truck_category_id,
      driver1_id: driver_id,
      provided_service_option_id: contract.provided_service_option_id,
      service_id: contract.provided_service_option.service_id,
      service_provider_id: service_provider_id,
      shipper_id: service_receiver_id,
      contract_id: contract_id,
      vehicle_arrived_at: _start_date,
      dispatch_date: _start_date,
      loading_finished_at: _end_date,
      delivered_at: _end_date}
  end

  def set_driver_subscription
    #testcase 1 
    #sidekiq
    if SidekiqWorker.is_worker_active?(DriverSubscriptionWorker)
      Rails.logger.info("attached-vehilce-model---DriverSubscriptionWorker---")
      DriverSubscriptionWorker.perform_async(driver.id, service_provider_id, service_receiver_id)
    else
      Rails.logger.info("attached-vehilce-model---driver_subscription---")
      driver.send_later(:driver_subscription, [service_provider_id, service_receiver_id])
    end 
  end
end

# == Schema Information
#
# Table name: attached_vehicles
#
#  id                  :integer          not null, primary key
#  service_provider_id :integer
#  service_receiver_id :integer
#  vehicle_id          :integer
#  contract_id         :integer
#  starts_at           :datetime
#  ends_at             :datetime
#  facility_id         :integer
#  created_at          :datetime
#  updated_at          :datetime
#  driver_id           :integer
#  target_distance     :decimal(12, 3)
#  target_distance_uom :string(255)
#  name                :string(255)
#  attached_vehicle_id :integer
#  truck_category_id   :integer
#  trip_type           :string(255)
#
# Indexes
#
#  index_attached_vehicles_on_vehicle_id  (vehicle_id)
#
