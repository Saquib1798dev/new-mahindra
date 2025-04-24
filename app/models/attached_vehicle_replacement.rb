class AttachedVehicleReplacement < ActiveRecord::Base
  ATTACHED = 'Attached'
  PROVIDED = 'Provided'

	belongs_to  :attached_vehicle
	belongs_to  :vehicle
  belongs_to  :driver
  validates_presence_of 	:attached_vehicle_id, :vehicle_id, :start_date, :end_date
  validate      :validate_vehicle,    if: Proc.new { |avr| avr.vehicle_id_changed? }
  validate 		  :validate_date_range, if: Proc.new { |avr| avr.start_date_changed? || avr.end_date_changed? }
  after_destroy :destroy_attached_or_provided_vehicle_replacements

  attr_accessor :vehicle_number

  def vehicle_number
    @vehicle_number ||= vehicle.presence.try(:registration_number)
  end

  def is_permanent?
    !self.is_temporary?
  end

  def get_provided_vehicles
    avs = AttachedVehicle.where(vehicle_id: is_temporary? ? attached_vehicle.vehicle_id : vehicle_id, service_provider_id: attached_vehicle.service_receiver_id)
    avs.where("id != ? AND ((? BETWEEN starts_at AND ends_at) OR (? BETWEEN starts_at AND ends_at))", attached_vehicle_id, start_date, end_date)
  end

  def set_and_create(user=nil)
    begin
      set_vehicle
      if view_type == ATTACHED
        self.is_temporary? ? create_temporary_replacements : create_permanent_replacements
      end
      attached_vehicle.create_general_event({description: "#{vehicle_number} is replaced for the period of #{Request.formatted_date2(start_date, false)} to #{Request.formatted_date2(end_date, false)}"}, user.presence || updater)
    rescue Exception => e
      errors.add(:base, e.message)
      false
    end
  end

  protected

  def set_vehicle
    return unless vehicle_number.present?
    v = Vehicle.find_by_registration_number(vehicle_number)
    v = v ? v : Vehicle.create!(registration_number: vehicle_number, truck_category_id: attached_vehicle.vehicle.try(:truck_category_id))
    self.vehicle_id = v.try(:id)
    #testcase 1
    
    if v.present?
      if SidekiqWorker.is_worker_active?(VehicleSubscriptionWorker)
        Rails.logger.info("attached vehicle replacement---VehicleSubscriptionWorker---")
        VehicleSubscriptionWorker.perform_async(v.id, attached_vehicle.service_provider_id, attached_vehicle.service_receiver_id)
      else
        Rails.logger.info("attached vehicle replacement---vehicle_subscription---")
        v.send_later(:vehicle_subscription, [attached_vehicle.service_provider_id, attached_vehicle.service_receiver_id]) if v.present?
      end
    end
  end

  def validate_vehicle
    errors.add(:vehicle_id, "Truck Category Mismatch") if vehicle.try(:truck_category_id) != attached_vehicle.try(:vehicle).try(:truck_category_id)
    errors.add(:base, "Attached/Provided Vehicle can't be used for Replacement") if vehicle.attached_vehicles.where("id != ? AND service_provider_id != ?", attached_vehicle_id, attached_vehicle.try(:service_receiver_id)).present?
  end

  def validate_date_range
  	self.end_date = self.end_date.try(:end_of_day)
  	errors.add(:base, "Replacement should be between Attached Vehicle period #{Request.formatted_date2(attached_vehicle.starts_at, false)} to #{Request.formatted_date2(attached_vehicle.ends_at, false)}") if !start_date.between?(attached_vehicle.starts_at.midnight, attached_vehicle.ends_at.end_of_day) || !end_date.between?(attached_vehicle.starts_at.midnight, attached_vehicle.ends_at.end_of_day)
  	errors.add(:base, "Date not within Range") if start_date.try(:to_date) > end_date.try(:to_date)
  	avr = AttachedVehicleReplacement.where("(start_date <= ? AND end_date > ?) AND view_type = ? AND attached_vehicle_id = ?", self.end_date.try(:to_date), self.start_date.try(:to_date), self.view_type, self.attached_vehicle_id)
  	avr = avr.where("id != ?", self.id) if self.id.present? && avr.present?
  	errors.add(:base, "#{avr.last.vehicle_number} replacement already exists for this period") if avr.present?
  end

  def create_temporary_replacements
    return unless is_temporary?
    AttachedVehicleReplacement.transaction do
      self.save!
      get_provided_vehicles.each do |pv|
        pvr = pv.attached_vehicle_replacements.where(vehicle_id: self.vehicle_id)
        if pv.attached_vehicle_replacements.blank? || pvr.blank? || pvr.where(start_date: [pv.starts_at, start_date].compact.max, end_date: [pv.ends_at, end_date].compact.min).blank?
          new_pvr = pv.attached_vehicle_replacements.new(vehicle_id: self.vehicle_id, start_date: [pv.starts_at, start_date].compact.max, end_date: [pv.ends_at, end_date].compact.min)
          raise ShipxException.new("Provided Vehicle " + new_pvr.errors.join(', '), self) unless new_pvr.save!
        end
      end
    end
  end

  def create_permanent_replacements
    return unless is_permanent?
    AttachedVehicleReplacement.transaction do
      av_vehicle_id, _start_date, avrs = attached_vehicle.vehicle_id, self.start_date, attached_vehicle.attached_vehicle_replacements.where("id is not null").order('start_date').all
      attached_vehicle.update_attributes(vehicle_id: self.vehicle_id)
      if avrs.blank?
        self.vehicle_id = av_vehicle_id
        self.start_date = attached_vehicle.starts_at
        self.end_date   = _start_date - 1.day
        save!
      else
        attached_vehicle.attached_vehicle_replacements.new({start_date: attached_vehicle.starts_at, end_date: avrs.first.start_date - 1.day, vehicle_id: av_vehicle_id, is_temporary: false, view_type: ATTACHED})
        avrs.each_with_index{|avr, i| attached_vehicle.attached_vehicle_replacements.new({vehicle_id: av_vehicle_id, is_temporary: false, view_type: ATTACHED, start_date: avr.end_date + 1.day, end_date: avrs[i + 1].present? ? (avrs[i + 1].start_date - 1.day) : _start_date - 1.day})}
        attached_vehicle.attached_vehicle_replacements.select(&:new_record?).each do |avr|
          avr.save!
        end
      end
      create_provided_vehicles_permanent_replacements(_start_date)
    end
  end

  def create_provided_vehicles_permanent_replacements(_start_date=Date.current)
    return unless is_permanent?
    AttachedVehicleReplacement.transaction do
      get_provided_vehicles.each do |pv|
        pv_vehicle_id, pvrs = pv.vehicle_id, pv.attached_vehicle_replacements.order('start_date').all
        pv.update_attributes(vehicle_id: attached_vehicle.vehicle_id)
        if pvrs.blank?
          pv.attached_vehicle_replacements.create(vehicle_id: pv_vehicle_id, start_date: pv.starts_at, end_date: _start_date - 1.day, is_temporary: false, view_type: PROVIDED)
        else
          pv.attached_vehicle_replacements.new({start_date: pv.starts_at, end_date: pvrs.first.start_date - 1.day, vehicle_id: pv_vehicle_id, is_temporary: false, view_type: PROVIDED})
          pvrs.each_with_index{|pvr, i| pv.attached_vehicle_replacements.new({vehicle_id: pv_vehicle_id, is_temporary: false, view_type: PROVIDED, start_date: pvr.end_date + 1.day, end_date: pvrs[i + 1].present? ? (pvrs[i + 1].start_date - 1.day) : _start_date - 1.day})}
          pv.attached_vehicle_replacements.each{|pvr| (pvr.id.blank? && !pvr.valid?) ? pvr.destroy : pvr.save}
          pv.attached_vehicle_replacements.select(&:new_record?).each do |pvr|
            pvr.save!
          end
        end
      end
    end
  end

  def destroy_attached_or_provided_vehicle_replacements
  	avs = AttachedVehicle.where(vehicle_id: attached_vehicle.vehicle_id).where("starts_at <= ? AND ends_at >= ?", attached_vehicle.starts_at, attached_vehicle.ends_at)
  	AttachedVehicleReplacement.where(attached_vehicle_id: avs.map(&:id), vehicle_id: vehicle_id, start_date: start_date, end_date: end_date).map(&:destroy)
  end
end

# == Schema Information
#
# Table name: attached_vehicle_replacements
#
#  id                  :integer          not null, primary key
#  attached_vehicle_id :integer
#  vehicle_id          :integer
#  driver_id           :integer
#  status              :string(50)
#  view_type           :string(50)
#  start_date          :datetime
#  end_date            :datetime
#  is_temporary        :boolean          default(TRUE)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
