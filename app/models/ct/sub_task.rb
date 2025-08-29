class Ct::SubTask < ActiveRecord::Base
  include CtEventable
  belongs_to :task, class_name: 'Ct::Task'
  belongs_to :sub_trackable, polymorphic: true
  after_create :update_sub_task_existance
  before_save :create_audit_record

  validates_presence_of :task_id, :sub_trackable_id, :sub_trackable_type

  EVENT_UPLOAD_ATTRS = [:event_type, :service_provider_id, :consignment_number, :event_date, :event_location,
                        :current_user_id, :delivered_with_exception,:reached_destination_at, :delivered_to, :reason_for_delay_code_id, :notes, :revised_eta]
  attr_accessor *EVENT_UPLOAD_ATTRS

  def update_sub_task_existance
    task.update_attribute(:sub_task_exists, true)
  end

  def close!
    return if closed?
    Ct::SubTask.transaction do
      update_attributes!({is_open: false, closed_at: Time.current})
      if SidekiqWorker.is_worker_active?(SetupTrackingWorker)
        Rails.logger.info("Sidekiq active - queuing SetupTrackingWorker for #{self.sub_trackable.class}(#{self.sub_trackable.id})")  
        SetupTrackingWorker.perform_in(
          10.seconds,
          'Ct::Task',
          self.sub_trackable.id,
          self.sub_trackable.class.name,
          Time.current.iso8601,
          self.task.tracking_rule&.id
        )
      else
        Rails.logger.info("Sidekiq inactive - falling back to Delayed Job for Ct::Task.setup_tracking with #{self.sub_trackable.class}(#{self.sub_trackable.id})")
        Ct::Task.send_later(:setup_tracking, self.sub_trackable, Time.current, self.task.tracking_rule)
      end      
      if task.sub_tasks.where(is_open: true).count.zero?
        task.close!
      end
    end
  end

  def to_row(override_attrs={})
    trip_number, lane_name, consignment_number, service_provider, secondary_service_provider =
      Ct::Task.extract_trip_and_consignment_details_from_object(self.sub_trackable)

    vehicle_registration, driver_name, driver_mobile = Ct::Task.extract_vehicle_and_driver_details_from_object(self.sub_trackable)

    original_eta, current_eta, is_delay = Ct::Task.extract_etas_from_object(self.sub_trackable)

    origin_city, consignor_company_name, consignee_company_name, destination_city, tracking_status, last_event_type, last_event_notes, last_intransit_location, last_intransit_date_time, trip_id, lr_id = Ct::Task.additional_details(self.sub_trackable, self.task.try(:operator).try(:company))

    last_event_delay_reason, last_event_notes = Ct::Task.extract_last_event_note(task, self.sub_trackable, last_event_notes)

    Ct::Task::Row.new({event_type: override_attrs[:event_type] || 'In-transit',
                        task_type: self.task.task_type.name,
                        task_id: self.task.id,
                        sub_task_id: self.id,
                        status: self.is_open ? "Open" : "Closed",
                        service_provider_id: service_provider.try(:id),
                        service_provider_name: service_provider.try(:name),
                        actual_service_provider_id: secondary_service_provider.try(:id),
                        actual_service_provider_name: secondary_service_provider.try(:name),
                        trip_id: trip_id,
                        trip_number: trip_number,
                        lane_name: lane_name,
                        lr_id: lr_id,
                        consignment_number: consignment_number,
                        shipper_name: self.task.customer.try(:name),
                        origin_city: origin_city,
                        consignor_company_name: consignor_company_name,
                        consignee_company_name: consignee_company_name,
                        destination_city: destination_city,
                        driver_name: driver_name,
                        driver_mobile: driver_mobile,
                        vehicle_registration: vehicle_registration,
                        tracking_status: tracking_status,
                        last_event_type: last_event_type,
                        last_event_notes: last_event_notes,
                        last_event_delay_reason: last_event_delay_reason,
                        last_intransit_location: last_intransit_location,
                        last_intransit_date_time: last_intransit_date_time,
                        original_eta: original_eta,
                        current_eta: current_eta,
                        is_delay: is_delay,
                        lr_date: self.sub_trackable.respond_to?(:lr_date) ? Lr.formatted_date2(self.sub_trackable.lr_date, true) : nil
                      })
  end

  def upload_update!(in_task)
    Ct::SubTask.transaction do
      raise ShipxException.new("Invalid sub task", self) unless in_task.present? && in_task.id == task_id
      copy_attributes_from_task(in_task)
      execute_event!
    end
  end

  def open?
    is_open?
  end

  def closed?
    !is_open?
  end

  def autoclose?
    task.try(:autoclose?).present?
  end

  def eventable
    sub_trackable
  end

  private

  def copy_attributes_from_task(in_task)
    return unless in_task.present?
    EVENT_UPLOAD_ATTRS.map { |attr| self.send("#{attr}=", in_task.send(attr)) }
  end

  def valid_event_type?
    event_type.present? &&
      Ct::Task::EVENT_TYPES.include?(event_type) &&
      task.is_bulk? ? Ct::Task::LR_EVENT_TYPES.include?(event_type) : (delivery_event? || reached_destination_event?)
  end

  def eventable_match?
    consignment_number.present? &&
      eventable.present? &&
      consignment_number == sub_trackable.number
  end

  def create_audit_record
    activity = []
    activity << if self.is_open_changed?
                  prev_status = self.is_open_was ? "Open" : "Closed"
                  curr_status = self.is_open ? "Open" : "Closed"
                  "#{sub_trackable_type} #{sub_trackable.respond_to?(:number) ? sub_trackable.number : ''} Status: #{prev_status} -> #{curr_status}"
                end

    self.task.task_audits.create(event: new_record? ? 'Sub task added' : 'Sub task edited',
                                 activity: activity.compact.join(' '),
                                 user_id: Ct::TaskAudit.current_user.try(:id))
  end
end

# == Schema Information
#
# Table name: ct_sub_tasks
#
#  id                 :integer          not null, primary key
#  task_id            :integer
#  sub_trackable_id   :integer
#  sub_trackable_type :string(10)
#  created_at         :datetime
#  updated_at         :datetime
#  is_open            :boolean          default(TRUE)
#  closed_at          :datetime
#
# Indexes
#
#  index_ct_sub_tasks_on_task_id  (task_id)
#
