class Ct::Task < ActiveRecord::Base
  include CtEventable
  include Notifiable
  include Xmlable

  # NOTE : polymorphic association not supporting in act_as_xapian
  # While doing Xapian reindex it is checking all assoctions in that class
  # if model having any polymorphic associations, Xapian reindex not working
  # That why we are added exciplity polymorphic class for supporting Xapian works
  class Trackable
  end
  attr_accessor :reason_for_closing

  belongs_to :task_type, class_name: 'Ct::TaskType'
  belongs_to :tracking_rule, class_name: 'Ct::TrackingRule'
  belongs_to :trackable, polymorphic: true
  belongs_to :group, class_name: 'Ct::Group'
  belongs_to :customer, class_name: 'Company'
  belongs_to :transporter, class_name: 'Company'
  belongs_to :operator, class_name: 'User'
  has_many :sub_tasks, class_name: 'Ct::SubTask', dependent: :destroy
  has_many :task_audits, class_name: 'Ct::TaskAudit', dependent: :destroy
  has_many :events, :as => :eventable,  :dependent => :destroy
  has_many    :message_details,  -> { includes([{:received_messages => :recipient}, {:sent_message => :sender}]) },         :as         => :messageable,  :dependent => :destroy
  belongs_to :hold_type
  belongs_to :vehicle_check_in_approval_task_type
  # belongs_to :creator, class_name: 'User'
  belongs_to :location, class_name: 'Facility'
  belongs_to :task_rule, class_name: 'TaskRule'
  after_create  :call_extension_after_create
  after_create  :record_task_creation_event

  serialize :valid_shifts, Array

  delegate :sam, to: :task_type

  before_validation :set_reference
  before_save :create_audit_record

  validates_presence_of :reference, :task_type_id,
                        :task_priority, :start_no_earlier_than,
                        :trackable_id, :trackable_type,
                        :group_id, :status
  validates_presence_of :transporter_id, if: Proc.new { |a| a.task_type.category_code.name == "Tracking" }
  validates_presence_of :customer_id, if: Proc.new { |t| t.trackable_type == Lr.to_s }

  EVENT_UPLOAD_ATTRS = [:sub_task_id, :event_type, :service_provider_id, :trackable_str, :consignment_number,
                        :current_eta, :event_date, :event_location, :current_user_id,
                        :delivered_with_exception, :delivered_to,:reached_destination_at, :reason_for_delay_code_id, :revised_eta]
  attr_accessor *EVENT_UPLOAD_ATTRS

  OPEN = 'open'
  ASSIGNED = 'assigned'
  IN_PROGRESS = 'in_progress'
  CLOSED = 'closed'
  STATUSES = [OPEN, ASSIGNED, IN_PROGRESS, CLOSED]
  OPEN_TASK_STATUSES = [OPEN, ASSIGNED, IN_PROGRESS]
  validates_inclusion_of :status, in: STATUSES

  PRIORITY_LOW = 'low'
  PRIORITY_NORMAL = 'normal'
  PRIORITY_HIGH = 'high'
  PRIORITY_URGENT = 'urgent'
  PRIORITIES = [PRIORITY_LOW, PRIORITY_NORMAL, PRIORITY_HIGH, PRIORITY_URGENT]
  validates_inclusion_of :task_priority, in: PRIORITIES

  EVENT_TYPE_INTRANSIT     = 'In-transit'
  EVENT_TYPE_DELIVERY      = 'Delivery'
  EVENT_TYPE_NO_TRACE      = 'No Trace'
  EVENT_TYPE_REACHED_DESTINATION  = 'Reached Destination'
  #EVENT_TYPE_NO_NEW_UPDATE = 'No New Updates'
  EVENT_TYPES = [EVENT_TYPE_INTRANSIT, EVENT_TYPE_DELIVERY, EVENT_TYPE_NO_TRACE,EVENT_TYPE_REACHED_DESTINATION]
  TRIP_EVENT_TYPES = [EVENT_TYPE_INTRANSIT, EVENT_TYPE_NO_TRACE]
  LR_EVENT_TYPES = [EVENT_TYPE_INTRANSIT,EVENT_TYPE_REACHED_DESTINATION, EVENT_TYPE_NO_TRACE, EVENT_TYPE_DELIVERY]
  scope :check_tasks,->(hold_type_ids,trackable_type,trackable_id) {where("hold_type_id in (?) and trackable_type = ? and trackable_id =? and status != ?",hold_type_ids,trackable_type,trackable_id, CLOSED)}

  acts_as_xapian                :texts =>  [:id, :status, :trackable_name, :group_name, :task_type_name, :task_priority,
                                             :creator_id, :reference, :dynamic_display_reference, :task_requested_by],
                                :terms => [[:task_type_id_to_s, "W", "reference1"],
                                           [:group_id_to_s, "O", "owner"], 
                                           [:operator_id_to_s, "U", "user"],
                                           [:creator_id_to_s, "S", "sender"],
                                           [:valid_shifts_to_s, "Y", "shift"],
                                           [:location_id_to_s, "F", "facility"]
                                          ],
                                :eager_load => [:task_type => :not_tracking_category_code]      
  def status_to_s
    status.to_s
  end

  def call_extension_after_create
    ExtensionManager.call_extension(:auto_assignment_task_on_create, trackable.try(:participants), task: self) if trackable.respond_to?(:participants)
  end

  def record_task_creation_event
    self.events.create!(event_type: Event::CREATED,
                        event_master_record_id: EventMasterRecord.where(entity_type: self.class.name, name: Event::CREATED).first.try(:id),
                        occurred_at: Time.current,
                        creator_id: creator_id.presence,
                        event_location: creator.try(:facility).try(:full_name),
                        event_location_facility_id: creator.try(:facility).try(:id),
                        description: "Task #{task_type_name}(#{task_type_category_name}) Created."
                       )
  end

  def trackable_class_name
    @trackable_class_name ||= trackable.class.name
  end

  def trackable_entityable_class_name
    @trackable_entityable_class_name ||= trackable.entityable.class.name
  end

  def request_reference_number
    if trackable.is_a?(Request)
      trackable.reference_number
    else
      "R" + trackable_id.to_s
    end
  end

  def dynamic_display_reference
    if trackable
      case trackable_type
      when "RevisionRequestHeader"
        if trackable.entityable
          if trackable.entityable.is_a?(Contract)
            trackable.entityable&.name
          elsif trackable.entityable.response_id.blank?
            if trackable.entityable.is_a?(SuppServiceOrderBill)
              trackable.entityable&.bill_reference
            elsif trackable.entityable.number.blank?
              trackable_entityable_class_name + " - " + trackable.entityable.manifest.try(:number)
            else
              trackable_entityable_class_name + " - " + trackable.entityable.number
            end
          else
            trackable_entityable_class_name + " - " + trackable.entityable.number
          end
        end
      when "TransportOrder", "Lr", "Challan", "Manifest"
        trackable_class_name + " - " + trackable.number
      when "User"
        reference
      when "VehicleAvailability"
        if self.vehicle_check_in_approval_task_type.vehicle_check_type_id == 4 
           "Check Out" + " - " + trackable.vehicle_number
        else
           "Check In" + " - " + trackable.vehicle_number
        end
      when "MarketVehicleAuth"
        trackable.request.requestable.class.name + " - " + trackable.request.requestable.number if trackable.request&.requestable
      when "Request"
          request_reference_number
      when "SupplementaryServiceOrder"
        trackable&.number
      when "Invoice"
        trackable_class_name + " - " + trackable&.shipx_reference.to_s
      when "Manifest"
        trackable&.number
      when "Pod"
        trackable_class_name + " - Lr " + trackable&.lr&.number
      else
        trackable.name
      end
    end
  end

  def trackable_name
    if trackable.try(:has_attribute?, :name)
       trackable.try(:name).to_s
    else
      if trackable.is_a?(RevisionRequestHeader)
        if trackable.entityable.try(:has_attribute?, :number)
          trackable.entityable.try(:number).to_s
        else
          trackable.entityable.try(:name).to_s
        end
      end
    end
  end

  def task_type_name
    task_type.try(:name).to_s
  end

  def group_name
    group.try(:name).to_s
  end

  def operator_name
    operator.try(:name).to_s
  end

  def task_type_id_to_s
    task_type_id.to_s
  end

  def group_id_to_s
    group_id.to_s
  end

  def operator_id_to_s
    operator_id.to_s
  end

  def valid_shifts_to_s
    valid_shifts.to_s
  end

  def location_id_to_s
    location_id.to_i.to_s
  end

  def vehicle_detail
    return '' if trackable_type != "Manifest" && trackable.try(:challan).blank?
    "#{self.trackable.vehicle_number} (#{trackable.challan.service_provider_name} / #{trackable.challan.driver1_name })"
  end

  def self.fetch_open_task_for(obj)
    task = where(trackable_id: obj.id, trackable_type: obj.class.to_s, status: OPEN_TASK_STATUSES).first
    return task if task.present?

    sub_task = Ct::SubTask.where(sub_trackable_id: obj.id, sub_trackable_type: obj.class.to_s, is_open: true).first
    return [sub_task.task, sub_task] if sub_task.present? && sub_task.task.open?
  end

  def self.fetch_open_tracking_task_for(obj)
    category_id = CategoryCode.where(category: 'Task', name: 'Tracking').pluck(:id)
    _trackable_type = [obj.class.to_s]
    _trackable_type += [TransportOrder.to_s] if obj.is_a?(TransportOrder) #trackable_type could be Lr/Challan or TransportOrder
    task = where(trackable_id: obj.id, trackable_type: _trackable_type, status: Ct::Task::OPEN_TASK_STATUSES).eager_load(:task_type).where(ct_task_types: {category: category_id}).first
    return task if task.present?

    sub_task = Ct::SubTask.where(sub_trackable_id: obj.id, sub_trackable_type: _trackable_type, is_open: true).first
    return [sub_task.task, sub_task] if sub_task.present? && sub_task.task.open?
  end

  def self.setup_entity_level_tracking(rule, obj, dispatch_time)
    customer_id, transporter_id = Ct::TrackingRule.fetch_object_params_for_tracking_rules(obj)
    transporter_id = rule&.transporter_id if transporter_id.blank?
    valid_shifts = rule.task_type.valid_shifts(customer_id, transporter_id)
    group = Ct::Group.find_best_match(rule.company_id, customer_id, transporter_id)
    tracking_start_at, tracking_end_at = rule.tracking_window(valid_shifts, dispatch_time)
    loc_id, loc_desc = obj.respond_to?(:task_location) && obj.try(:task_location)
    obj.ct_tasks.create!({task_type_id: rule.task_type_id,
                      tracking_rule_id: rule.id,
                      customer_id: customer_id,
                      transporter_id: transporter_id,
                      location_id: loc_id,
                      location_name: loc_desc,
                      start_no_earlier_than: tracking_start_at,
                      task_priority: rule.task_type.task_priority,
                      valid_shifts: valid_shifts.map(&:id),
                      eta: tracking_end_at,
                      group_id: group.id,
                      status: OPEN,
                      notes: "" }) if group.present? && valid_shifts.present? && transporter_id.present?
  end

  def self.setup_gps_tracking(rule, obj, dispatch_time)
    return unless can_track_by_gps?(rule, obj)

    customer_id, transporter_id = Ct::TrackingRule.fetch_object_params_for_tracking_rules(obj)
    transporter_id = obj.try(:challan).try(:gps_vendor_id)

    valid_shifts = rule.task_type.valid_shifts(customer_id, transporter_id)
    group = Ct::Group.find_best_match(rule.company_id, customer_id, transporter_id)
    tracking_start_at, tracking_end_at = rule.tracking_window(valid_shifts, dispatch_time)
    loc_id, loc_desc = obj.respond_to?(:task_location) && obj.try(:task_location)
    obj.ct_tasks.create!({task_type_id: rule.task_type_id,
                      tracking_rule_id: rule.id,
                      customer_id: customer_id,
                      transporter_id: transporter_id,
                      location_id: loc_id,
                      location_name: loc_desc,
                      start_no_earlier_than: tracking_start_at,
                      task_priority: rule.task_type.task_priority,
                      valid_shifts: valid_shifts.map(&:id),
                      eta: tracking_end_at,
                      group_id: group.id,
                      status: OPEN,
                      notes: "" }) if group.present? && valid_shifts.present?
  end

  def self.fetch_or_create_ba_level_task(rule, obj, dispatch_time)
    customer_id, transporter_id = Ct::TrackingRule.fetch_object_params_for_tracking_rules(obj)
    group = Ct::Group.find_best_match(rule.company_id, customer_id, transporter_id)
    return nil if group.blank?

    parent_task = Ct::Task.where(trackable_type: "Company",
                                 trackable_id: transporter_id,
                                 tracking_rule_id: rule.id,
                                 group_id: group.id,
                                 status: [OPEN, ASSIGNED]).first
    if parent_task.blank?
      valid_shifts = rule.task_type.valid_shifts(nil, transporter_id)
      tracking_start_at, tracking_end_at = rule.tracking_window(valid_shifts, dispatch_time)
      transporter = Company.find_by_id(transporter_id)
      loc_id, loc_desc = transporter.try(:primary_facility_id), transporter.try(:primary_facility).try(:full_name)
      parent_task = Ct::Task.create!({task_type_id: rule.task_type_id,
                                      tracking_rule_id: rule.id,
                                      customer_id: rule.try(:customer_id),
                                      transporter_id: transporter_id,
                                      trackable_id: transporter_id,
                                      location_id: loc_id,
                                      location_name: loc_desc,
                                      trackable_type: "Company",
                                      start_no_earlier_than: tracking_start_at,
                                      task_priority: rule.task_type.task_priority,
                                      valid_shifts: valid_shifts.map(&:id),
                                      eta: tracking_end_at,
                                      group_id: group.id,
                                      status: OPEN,
                                      notes: ""}) if valid_shifts.present?
    end
    return parent_task
  end

  def self.setup_ba_level_tracking(rule, obj, dispatch_time)
    parent_task = self.fetch_or_create_ba_level_task(rule, obj, dispatch_time)
    if parent_task.present?
      [parent_task,
       parent_task.sub_tasks.create!(task: parent_task, sub_trackable_id: obj.id, sub_trackable_type: obj.class.to_s)]
    end
  end

  # main public method
  def self.setup_tracking(obj, dispatch_time=Time.current, rule=nil)
    # obj is LR or Manifest and not delivered already
    return unless obj.is_a?(Lr) || obj.is_a?(Manifest)
    return if obj.closed?

    current_task = Ct::Task.fetch_open_tracking_task_for(obj)
    return current_task if current_task.present?  # task already exists

    is_delivery_lr = false
    Ct::Task.transaction do
      if obj.is_a?(Lr) && obj.manifests.present? &&
          obj.manifests.last.delivery? && !obj.manifests.last.outsourced_delivery?
        is_delivery_lr = true
        parent_task, sub_task = Ct::Task.setup_tracking(obj.manifests.last, dispatch_time)
        if parent_task.present? && parent_task.is_a?(Ct::Task)
          return [parent_task,
                  parent_task.sub_tasks.where(sub_trackable_id: obj.id, sub_trackable_type: obj.class.to_s).last.presence ||
                  parent_task.sub_tasks.create!(task: parent_task,
                                               sub_trackable_id: obj.id,
                                               sub_trackable_type: obj.class.to_s)]
        end
      end

      rule = Ct::TrackingRule.find_best_match(obj) if rule.blank?
      return if rule.blank? || rule.task_type.blank? # no tracking needed

      if rule.task_type.is_bulk?
        Ct::Task.setup_ba_level_tracking(rule, obj, dispatch_time) if obj.is_a?(Lr)
      elsif !is_delivery_lr && can_track_by_gps?(rule, obj)
        Ct::Task.setup_gps_tracking(rule, obj, dispatch_time)
      else
        Ct::Task.setup_entity_level_tracking(rule, obj, dispatch_time) unless is_delivery_lr
      end
    end
  end

  def self.can_track_by_gps?(rule, obj)
    rule.present? && rule.gps_auto_tracking_required? &&
      obj.respond_to?(:challan) && obj.challan.present? &&
      obj.challan.respond_to?(:gps_auto_tracking_required?) && obj.challan.gps_auto_tracking_required?
  end

  def self.auto_close_tracking_task(obj, auto_close_check=true)
    ct_task, sub_task = Ct::Task.fetch_open_tracking_task_for(obj)

    # no task or task can't be closed
    return if ct_task.blank? || ct_task.closed? || (auto_close_check && !ct_task.autoclose?)

    if sub_task.present?
      sub_task.close!
    else
      ct_task.close!
    end
  end
  def completion_reason
    CategoryCode.find_by_id(closing_reason_code_id.presence).try(:name)
  end

  def close!(reason=nil, closing_reason_code_id=nil, notes = nil, exec_status = nil)
    return if closed?
    if task_type_category_name == "Tracking"
    next_task_dispatch_time = eta.present? && eta > Time.current && start_no_earlier_than < Time.current ? start_no_earlier_than : Time.current
    Ct::Task.transaction do
      self.sub_tasks.each { |sub_task|
        sub_task.update_attributes!({is_open: false, closed_at: Time.current})
        if SidekiqWorker.is_worker_active?(SetupTrackingWorker)
          Rails.logger.info("Sidekiq active - queuing SetupTrackingWorker for #{sub_task.sub_trackable.class}(#{sub_task.sub_trackable.id})")
          SetupTrackingWorker.perform_in(
            10.seconds,
            'Ct::Task',
            sub_task.sub_trackable.id,
            sub_task.sub_trackable.class.name,
            next_task_dispatch_time.iso8601,
            self.tracking_rule&.id
          )
        else
          Rails.logger.info("Sidekiq inactive - falling back to Delayed Job for setup_tracking on #{sub_task.sub_trackable.class}(#{sub_task.sub_trackable.id})")
          Ct::Task.send_later(:setup_tracking, sub_task.sub_trackable, next_task_dispatch_time, self.tracking_rule)
        end        
      }
      self.reason_for_closing = reason
      self.update_attributes!({status: CLOSED, closed_at: Time.current, closing_reason_code_id: closing_reason_code_id})
      if SidekiqWorker.is_worker_active?(SetupTrackingWorker)
        Rails.logger.info("Sidekiq active - enqueuing SetupTrackingWorker for #{self.trackable.class}(#{self.trackable.id})")
      
        SetupTrackingWorker.perform_in(
          10.seconds,
          'Ct::Task',
          self&.trackable&.id,
          self&.trackable&.class&.name,
          next_task_dispatch_time.iso8601,
          self&.tracking_rule&.id
        )
      else
        Rails.logger.info("Sidekiq inactive - using Delayed Job for Ct::Task.setup_tracking with #{self.trackable.class}(#{self.trackable.id})")
      
        Ct::Task.send_later(:setup_tracking, self.trackable, next_task_dispatch_time, self.tracking_rule)
      end      
    end
   else
    self.update_attributes!(status: Ct::Task::CLOSED,closed_at: Time.current, notes:notes, closing_reason_code_id: closing_reason_code_id, execution_status: exec_status)
   end
  end

  def unassign!
    self.update_attributes!({status: OPEN, operator_id: nil})
  end

  def delivery_delay_reasons
    @delivery_delay_reasons ||= Lr.allowed_delay_reason_list(operator.try(:company_id))
  end

  def self.fetch_task_stats(opts)
    tasks = fetch_tasks(opts)
    open_tasks = tasks.select { |t| t.status.eql?(Ct::Task::OPEN) }
    assigned_tasks = tasks.select { |t| t.status.eql?(Ct::Task::ASSIGNED) }
    in_progress_tasks = tasks.select { |t| t.status.eql?(Ct::Task::IN_PROGRESS) }
    closed_tasks = tasks.select { |t| t.status.eql?(Ct::Task::CLOSED) }
    [open_tasks.count, assigned_tasks.count,
     in_progress_tasks.count, closed_tasks.count,
     open_tasks.map(&:sam).sum, assigned_tasks.map(&:sam).sum,
     in_progress_tasks.map(&:sam).sum, closed_tasks.map(&:sam).sum,
     tasks]
  end

  def self.fetch_task_stats_new(opts)
    tasks = Ct::Task.unscoped.includes(:task_type)
    [:task_type_id, :group_id, :operator_id, :customer_id, :transporter_id, :task_priority].each do |attr|
      tasks = tasks.where(attr => opts[attr]) if opts[attr].present?
    end
    start_time = Time.zone.parse(opts[:start_time].to_s) if opts[:start_time].present?
    end_time = Time.zone.parse(opts[:end_time].to_s) if opts[:end_time].present?
    # Task without sub_task`
    ct_tasks = tasks.where(sub_task_exists: [false, nil])
    completed_tasks = ct_tasks.where("status = ? AND closed_at BETWEEN ? AND ?", Ct::Task::CLOSED, start_time, end_time)
    remaining_open_tasks = ct_tasks.where("status in (?) AND start_no_earlier_than <= ?", Ct::Task::OPEN_TASK_STATUSES, end_time)
    assigned_remaining_tasks = remaining_open_tasks.where("status in (?) AND start_no_earlier_than <= ?", [Ct::Task::ASSIGNED, Ct::Task::IN_PROGRESS], end_time)
    remaining_closed_tasks = ct_tasks.where("status = ? AND closed_at > ? AND start_no_earlier_than <= ?", Ct::Task::CLOSED, end_time, end_time)
    unassigned_ct_task_count = remaining_open_tasks.where(operator_id: nil).select { |t| t.valid_shifts.include?(opts[:shift_id].to_i) && t.task_type.category_code.name == "Tracking"}.count
    if opts[:shift_id].blank?
      all_ct_task = (completed_tasks + remaining_open_tasks + remaining_closed_tasks).uniq.select { |t| t.task_type.category_code.name == "Tracking" }
      remaining_ct_task_count  = (remaining_open_tasks + remaining_closed_tasks).uniq.select { |t| t.task_type.category_code.name == "Tracking" }.count
    else
      all_ct_task = (completed_tasks + remaining_open_tasks + remaining_closed_tasks).uniq.select { |t| t.valid_shifts.include?(opts[:shift_id].to_i) && t.task_type.category_code.name == "Tracking" }
      remaining_ct_task_count  = (remaining_open_tasks + remaining_closed_tasks).uniq.select { |t| t.valid_shifts.include?(opts[:shift_id].to_i) && t.task_type.category_code.name == "Tracking" }.count
    end
    # Task with sub_task
    sub_tasks = tasks.where(sub_task_exists: true).joins(:sub_tasks)
    completed_sub_tasks = sub_tasks.where("is_open = ? AND ct_sub_tasks.closed_at BETWEEN ? AND ?", false, start_time, end_time)
    remaining_open_sub_tasks = sub_tasks.where("is_open = ? AND ct_tasks.start_no_earlier_than <= ?", true , end_time)
    assigned_remaining_sub_tasks = remaining_open_sub_tasks.where("status in (?) AND start_no_earlier_than <= ?", [Ct::Task::ASSIGNED, Ct::Task::IN_PROGRESS], end_time)
    remaining_closed_sub_tasks = sub_tasks.where("is_open = ? AND ct_sub_tasks.closed_at > ? AND ct_tasks.start_no_earlier_than <= ?", false, end_time, end_time)
    unassigned_sub_task_count = remaining_open_sub_tasks.where(operator_id: nil).select { |t| t.valid_shifts.include?(opts[:shift_id].to_i) && t.task_type.category_code.name == "Tracking" }.count
    if opts[:shift_id].blank?
      all_sub_task = (completed_sub_tasks + remaining_open_sub_tasks + remaining_closed_sub_tasks).select { |t| t.task_type.category_code.name == "Tracking" }
      remaining_sub_task_count  = (remaining_open_sub_tasks + remaining_closed_sub_tasks).select { |t| t.task_type.category_code.name == "Tracking" }.count
    else
      all_sub_task = (completed_sub_tasks + remaining_open_sub_tasks + remaining_closed_sub_tasks).select { |t| t.task_type.category_code.name == "Tracking" && t.valid_shifts.include?(opts[:shift_id].to_i) }
      remaining_sub_task_count  = (remaining_open_sub_tasks + remaining_closed_sub_tasks).select { |t| t.valid_shifts.include?(opts[:shift_id].to_i) && t.task_type.category_code.name == "Tracking" }.count
    end

    # Total of task and sub_task

    total_tasks = all_ct_task + all_sub_task
    total_task_count = all_ct_task.count + all_sub_task.count
    if opts[:shift_id].blank?
      completed_task_count = (completed_tasks + completed_sub_tasks).select { |t| t.task_type.category_code.name == "Tracking" }.count
    else
      completed_task_count = (completed_tasks + completed_sub_tasks).select { |t| t.valid_shifts.include?(opts[:shift_id].to_i) && t.task_type.category_code.name == "Tracking" }.count
    end
    remaining_task_count = remaining_ct_task_count + remaining_sub_task_count
    unassigned_task_count = unassigned_ct_task_count +  unassigned_sub_task_count
    assigned_open_task_count = (assigned_remaining_tasks + assigned_remaining_sub_tasks).select { |t| t.valid_shifts.include?(opts[:shift_id].to_i) && t.task_type.category_code.name == "Tracking" }.count
    perc_remaining = total_task_count.to_i.zero? ? 0 : (remaining_task_count.to_i * 100 ) / total_task_count.to_i
    [total_task_count, completed_task_count, remaining_task_count, unassigned_task_count, perc_remaining, assigned_open_task_count, total_tasks]
  end

  def self.fetch_tasks_new(opts)
    ct_tasks = Ct::Task.unscoped.includes(:task_type)
    [:task_type_id, :group_id, :operator_id, :customer_id, :transporter_id, :task_priority, :location_id].each do |attr|
      ct_tasks = ct_tasks.where(attr => opts[attr]) if opts[attr].present?
    end
    start_time = Time.zone.parse(opts[:start_time].to_s) if opts[:start_time].present?
    end_time = Time.zone.parse(opts[:end_time].to_s) if opts[:end_time].present?
    if opts[:status].blank?
      completed_tasks = ct_tasks.where("status = ? AND closed_at BETWEEN ? AND ?", Ct::Task::CLOSED, start_time, end_time)
      remaining_open_tasks = ct_tasks.where("status in (?) AND start_no_earlier_than <= ?", Ct::Task::OPEN_TASK_STATUSES, end_time)
      remaining_closed_tasks = ct_tasks.where("status = ? AND closed_at > ? AND start_no_earlier_than <= ?", Ct::Task::CLOSED, end_time, end_time)
      all_tasks = (completed_tasks + remaining_open_tasks + remaining_closed_tasks).uniq.select { |t| (opts[:shift_id].blank? || t.valid_shifts.include?(opts[:shift_id].to_i)) && t.task_type.category_code.name == "Tracking" }
    elsif opts[:status] == "completed"
      ct_main_tasks = ct_tasks.where(sub_task_exists: [false, nil])
      completed_tasks = ct_main_tasks.where("status = ? AND closed_at BETWEEN ? AND ?", Ct::Task::CLOSED, start_time, end_time).select { |t| (opts[:shift_id].blank? || t.valid_shifts.include?(opts[:shift_id].to_i)) && t.task_type.category_code.name == "Tracking" }
      ct_sub_tasks = ct_tasks.where(sub_task_exists: true).joins(:sub_tasks)
      completed_sub_tasks = ct_sub_tasks.where("is_open = ? AND ct_sub_tasks.closed_at BETWEEN ? AND ?", false, start_time, end_time)
      all_tasks = (completed_tasks + completed_sub_tasks).uniq.select { |t| (opts[:shift_id].blank? || t.valid_shifts.include?(opts[:shift_id].to_i)) && t.task_type.category_code.name == "Tracking" }
    elsif opts[:status] == "remaining"
      remaining_open_tasks = ct_tasks.where("status in (?) AND start_no_earlier_than <= ?", Ct::Task::OPEN_TASK_STATUSES, end_time)
      remaining_closed_tasks = ct_tasks.where("status = ? AND closed_at > ? AND start_no_earlier_than <= ?", Ct::Task::CLOSED, end_time, end_time)
      all_tasks  = (remaining_open_tasks + remaining_closed_tasks).uniq.select { |t| (opts[:shift_id].blank? || t.valid_shifts.include?(opts[:shift_id].to_i)) && t.task_type.category_code.name == "Tracking" }
    elsif opts[:status] == "unassigned"
      remaining_open_tasks = ct_tasks.where("status in (?) AND start_no_earlier_than <= ?", Ct::Task::OPEN_TASK_STATUSES, end_time)
      all_tasks = remaining_open_tasks.where(operator_id: nil).select { |t| (opts[:shift_id].blank? || t.valid_shifts.include?(opts[:shift_id].to_i)) && t.task_type.category_code.name == "Tracking"}
    elsif opts[:status] == "assigned"
      all_tasks = ct_tasks.where("status = ? AND start_no_earlier_than <= ?", Ct::Task::ASSIGNED, end_time).select { |t| (opts[:shift_id].blank? || t.valid_shifts.include?(opts[:shift_id].to_i)) && t.task_type.category_code.name == "Tracking"}
    elsif opts[:status] == "in_progress"
      all_tasks = ct_tasks.where("status = ? AND start_no_earlier_than <= ?", Ct::Task::IN_PROGRESS, end_time).select { |t| (opts[:shift_id].blank? || t.valid_shifts.include?(opts[:shift_id].to_i)) && t.task_type.category_code.name == "Tracking"}
    elsif opts[:status] == "assigned_remaining"
      all_tasks = ct_tasks.where("status in (?) AND start_no_earlier_than <= ?", [Ct::Task::ASSIGNED, Ct::Task::IN_PROGRESS], end_time).select { |t| (opts[:shift_id].blank? || t.valid_shifts.include?(opts[:shift_id].to_i)) && t.task_type.category_code.name == "Tracking"}
    elsif opts[:status] == "open"
      all_tasks = ct_tasks.where("status = ? AND start_no_earlier_than <= ?", Ct::Task::OPEN, end_time).select { |t| (opts[:shift_id].blank? || t.valid_shifts.include?(opts[:shift_id].to_i)) && t.task_type.category_code.name == "Tracking"}
    end
    return all_tasks.presence || []
  end

def self.fetch_tasks(opts)
    # opts: task_type_id, shift_id, group_id, operator_id,
    # customer_id, transporter_id, task_priority, start_time,
    # end_time, status, number

    tasks = Ct::Task.unscoped.includes(:task_type)
    [:task_type_id, :group_id, :operator_id, :customer_id, :transporter_id, :task_priority].each do |attr|
      tasks = tasks.where(attr => opts[attr]) if opts[attr].present?
    end

    start_time = Time.zone.parse(opts[:start_time].to_s) if opts[:start_time].present?
    end_time = Time.zone.parse(opts[:end_time].to_s) if opts[:end_time].present?

    statuses = if opts[:status].blank?
                 [Ct::Task::OPEN, Ct::Task::ASSIGNED, Ct::Task::IN_PROGRESS, Ct::Task::CLOSED]
               elsif opts[:status].is_a?(Array)
                 opts[:status]
               else
                 opts[:status].split(',')
               end
    regular_statuses = statuses - [Ct::Task::CLOSED]
    regular_statuses_query = "(status IN (:regular_statuses))" if regular_statuses.present?
    closed_status_query = "(status = :closed_status AND (closed_at BETWEEN :start_time AND :end_time))" if statuses.include?(Ct::Task::CLOSED) && start_time.present? && end_time.present?
    tasks = tasks.where([regular_statuses_query, closed_status_query].compact.join(' OR '),
                        {regular_statuses: regular_statuses,
                          closed_status: Ct::Task::CLOSED,
                          start_time: start_time,
                          end_time: end_time})

    if start_time.present? && end_time.present?
      tasks = if start_time <= Time.current
                tasks.where("start_no_earlier_than < ?", end_time)
              else
                tasks.where("start_no_earlier_than >= ? AND start_no_earlier_than < ?", start_time, end_time)
              end
    end

    tasks = tasks.select { |t| t.valid_shifts.include?(opts[:shift_id].to_i) } if opts[:shift_id].present?
    
    # if opts[:number].present?
    #   tasks = tasks.select { |t|
    #     (t.trackable.respond_to?(:number) &&
    #      t.trackable.number == opts[:number]) ||
    #     (t.sub_tasks.present? &&
    #      t.sub_tasks.any? { |s| s.sub_trackable.respond_to?(:number) && s.sub_trackable.number == opts[:number] })
    #   }
    # end

    return tasks
  end

  class Row
    def initialize(attr)
      @data = attr
    end

    def method_missing(m, *args, &blk)
      @data[m] || @data[m.to_sym]
    end
  end

  def to_rows
    if self.trackable.is_a?(Manifest) &&
        self.trackable.delivery? && !self.trackable.outsourced_delivery?
      [self.to_row] << self.sub_tasks.where(is_open: true).map { |s| s.to_row(event_type: "") }
    elsif self.sub_tasks.present?
      self.sub_tasks.where(is_open: true).map(&:to_row)
    else
      [self.to_row]
    end
  end

  def to_row
    trip_number, lane_name, consignment_number, service_provider, secondary_service_provider =
      Ct::Task.extract_trip_and_consignment_details_from_object(self.trackable)

    vehicle_registration, driver_name, driver_mobile = Ct::Task.extract_vehicle_and_driver_details_from_object(self.trackable)

    original_eta, current_eta, is_delay = Ct::Task.extract_etas_from_object(self.trackable)

    origin_city, consignor_company_name, consignee_company_name, destination_city, tracking_status, last_event_type, last_event_notes, last_intransit_location, last_intransit_date_time, trip_id, lr_id = Ct::Task.additional_details(self.trackable, self.try(:operator).try(:company))

    last_event_delay_reason, last_event_notes = Ct::Task.extract_last_event_note(self, self.trackable, last_event_notes)
    
    [Row.new({event_type: EVENT_TYPE_INTRANSIT,
               task_type: self.task_type.name,
               task_id: self.id,
               sub_task_id: nil,
               status: self.status,
               service_provider_id: service_provider.try(:id),
               service_provider_name: service_provider.try(:name),
               actual_service_provider_id: secondary_service_provider.try(:id),
               actual_service_provider_name: secondary_service_provider.try(:name),
               trip_id: trip_id,
               trip_number: trip_number,
               lane_name: lane_name,
               lr_id: lr_id,
               consignment_number: consignment_number,
               shipper_name: self.customer.try(:name),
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
               sub_task_exists: self.sub_task_exists,
               trackable_type: self.respond_to?(:trackable_type) ? self.trackable_type : nil,
               lr_date: self.trackable.respond_to?(:lr_date) ? Lr.formatted_date2(self.trackable.lr_date, true) : nil
             })]
  end

  def event_types_for_edit(sub_task = false)
    if sub_task && is_bulk? 
      [EVENT_TYPE_INTRANSIT,EVENT_TYPE_REACHED_DESTINATION, EVENT_TYPE_NO_TRACE]
    elsif sub_task
      [EVENT_TYPE_REACHED_DESTINATION]
    elsif trackable.is_a?(Manifest) 
      [EVENT_TYPE_INTRANSIT, EVENT_TYPE_NO_TRACE]
    else
      [EVENT_TYPE_INTRANSIT,EVENT_TYPE_REACHED_DESTINATION, EVENT_TYPE_NO_TRACE]
    end
  end

  def self.additional_details(obj, current_company)
    ## origin_city, consignor_company_name, consignee_company_name, destination_city, tracking_status, last_event_type, last_event_notes, last_intransit_location, last_intransit_date_time, trip_id, lr_id
    if obj.is_a?(Manifest)
      [obj.get_origin_city + ', ' + obj.get_origin_state, nil, nil, obj.get_destination_city + ', ' + obj.get_destination_state, nil, obj.get_last_event_type, obj.get_last_event_description, obj.get_last_intransit_location(current_company), Lr.formatted_date2(obj.get_last_intransit_date_time,true), obj.try(:id), nil]
    elsif obj.is_a?(Lr)
      [obj.try(:consignor_city).to_s + ', ' + obj.try(:consignor_state), obj.try(:consignor_company_name).to_s, obj.try(:consignee_company_name).to_s, obj.try(:consignee_city) + ', ' + obj.try(:consignee_state), obj.tracking_status, obj.get_last_event_type, obj.get_last_event_description, obj.get_last_intransit_location(current_company), Lr.formatted_date2(obj.get_last_intransit_date_time, true), nil, obj.try(:id)]
    end
  end

  def self.extract_trip_and_consignment_details_from_object(obj)
    # trip_number, lane_name, consignment_number, service_provider, secondary_service_provider
    if obj.is_a?(Manifest)
      [obj.number, obj.lane_name, nil, obj.service_provider, obj.challan.try(:service_provider)]
    elsif obj.is_a?(Lr)
      [nil, nil, obj.number, obj.service_provider, obj.procurement_challans.try(:last).try(:service_provider)]
    end
  end

  def self.extract_vehicle_and_driver_details_from_object(obj)
    challan = if obj.is_a?(Manifest)
                obj.challan
              elsif obj.is_a?(Lr) && obj.manifests.present?
                obj.manifests.last.challan
              elsif obj.is_a?(Lr)
                obj.procurement_challans.try(:last)
              end
    [challan.try(:vehicle_number), challan.try(:driver_name), challan.try(:driver_mobile_number)]
  end

  def self.extract_etas_from_object(obj)
    if obj.is_a?(Manifest) || obj.is_a?(Lr)
      [Lr.formatted_date2(obj.original_eta, true),
       Lr.formatted_date2(obj.current_eta, true), obj.original_eta.present? && obj.current_eta.present? &&  obj.original_eta < obj.current_eta]
    else
      [nil, nil, nil]
    end
  end

  def self.extract_last_event_note(task, obj, notes)
    last_event_delay_reason, last_event_notes = nil, notes
    if obj.is_a?(Lr) && obj.delivered?
      last_event_delay_reason = obj.reason_for_delay
    elsif last_event_notes.present?
      last_event_delay_reason = last_event_notes.split(" - ").try(:[], 0)
      if last_event_delay_reason.present? && task.delivery_delay_reasons.map{|reason| reason.first.sub(/\s*\(.+\)$/, '')}.include?(last_event_delay_reason)
        last_event_delay_reason = last_event_delay_reason
        last_event_notes        = last_event_notes.split("#{last_event_delay_reason} -").try(:[], -1)
      else
        last_event_delay_reason = ''
      end
    end
    [last_event_delay_reason, last_event_notes]
  end

  def upload_update!
    Ct::Task.transaction do
      sub_task_event? ? execute_sub_task_event! : execute_event!
    end
  end

  def upload_update_with_error_handling
    begin
      self.upload_update!
      true
    rescue Exception => e
      errors.add(:base, e.message)
      false
    end
  end

  def closed?
    status == CLOSED
  end

  def in_progress?
    status == IN_PROGRESS
  end

  def open?
    OPEN_TASK_STATUSES.include?(status)
  end

  def autoclose?
    task_type.try(:autoclose_allowed?)
  end

  def is_bulk?
    task_type.try(:is_bulk?)
  end

  def eventable
    trackable
  end

  def lane
    trackable.lane if trackable.respond_to?(:lane)
  end

  def last_event
    "#{trackable.get_last_event_type}, #{trackable.get_last_event_description}, #{trackable.get_last_intransit_location(trackable.service_provider)}, #{trackable.get_last_intransit_date_time.strftime("%a %d %b %Y, %k:%M %z")}" if trackable.respond_to?(:last_event)
  end

  def auto_track_offline
    return nil unless can_auto_track?
    Ct::Task.transaction do
      if SidekiqWorker.is_worker_active?(AutoTrackWorker)
        Rails.logger.info("Sidekiq active - queuing AutoTrackWorker for #{self.class}(#{self.id})")
        AutoTrackWorker.perform_async(self.class.name, self.id)
      else
        Rails.logger.info("Sidekiq inactive - falling back to Delayed Job for auto_track on #{self.class}(#{self.id})")
        self.send_later(:auto_track)
      end      
      self.update_attributes!(status: IN_PROGRESS)
    end
  end

  def auto_track
    return nil unless can_auto_track? && in_progress?
    begin
      Ct::Task.transaction do
        transporter.auto_track(trackable)
      end
    rescue Shipx::AutotrackFailure => e
      manual_tracking_rule = Ct::TrackingRule.find_best_match(trackable, only_manual=true)
      raise e unless manual_tracking_rule # if a manual tracking rule exists, use it
      self.tracking_rule = manual_tracking_rule
      _notes = "Changed to manual task! >>> " + e.inspect
      self.close!(nil, nil, _notes)
    end
  end

  def can_auto_track?
    (trackable.is_a?(Lr) && transporter.present?) ||
      (trackable.present? && Ct::Task.can_track_by_gps?(tracking_rule, trackable)) ||
        (transporter.present? && trackable.is_a?(Manifest) && trackable.ptl?)
  end

  def task_type_category_name
    self.task_type&.category_code&.name 
  end

  def self.bulk_approval_or_reject(params, user)
    transaction do
      return false unless params["tasks"].present?
      ct_tasks = Ct::Task.where(id: params["tasks"].keys)
      return false if ct_tasks.blank?
      ct_tasks.each { |task| task.update_task(params, user)}
    end
  end

  def update_task(params, current_user=nil)
    transaction do
      notes = (params.has_key?(:ct_task) ? params[:ct_task][:notes] : "")
      closing_reason_code_id = (params.has_key?(:ct_task) ? params[:ct_task][:closing_reason_code_id] : nil)
      self.lock!
      raise ShipxException.new("Task already closed.",self) if self.closed?
      self.close!(nil,closing_reason_code_id, notes, params[:state])
      self.create_task_complete_event(params)
      self.update_trackable_and_manage_hold(params, current_user)
      return true
    end
  end

  def update_trackable_and_manage_hold(params, current_user=nil)
    if task_type_category_name == "Approval"
        if self.trackable.class.name == "VehicleAvailability"
         can_approve_vehicle_check_in = (params[:state] == "rejected" ? false : true)
         self.trackable.approve_or_reject_vehicle_check_in(can_approve_vehicle_check_in)
        elsif self.trackable.class.name == "MarketVehicleAuth"
          type = params[:state] == "rejected" ? "rejected" : "approve"
          self.trackable.update_status_and_tasks(type, notes, current_user)
        end
        self.trackable.register_vehicle if self.trackable.class.name == "SubscribedVehicle"
        delete_hold = (params[:state] == "rejected" ? false : true)
        if task_rule.present?
          task_completion_based_on_task_rules(params, current_user)
        elsif self.trackable.is_a?(Lr)
          ConsignmentHold.remove_hold_details(self.trackable, self, params, current_user)
        else
        hold_details = Hold.fetch_holds(self.task_type.hold_types.map(&:id),self.trackable_id,self.trackable_type) if self.task_type.hold_types.map(&:id).present?
            if hold_details.present?
              hold = {:hold_type => { :ids => self.task_type.hold_types.map(&:id) }, :type => self.trackable_type, :state => params[:state]}
              hold[:hold] = hold_details.each_with_object({}) { |e,m|
                            m[e.hold_type_id] = e.id
                            hold[:hold_type][e.hold_type_id] = {
                                                                :remarks => notes,
                                                                :date_and_time => Time.current.strftime('%d-%b-%Y %I:%M %p')
                                                              }
                          }
              Hold.remove_hold_details(self.trackable,hold,false,delete_hold)
           end
        end
    elsif task_type_category_name == "Revision"
      next_task_rule = find_next_task_rule if params[:state].to_s.downcase == "approved" && task_rule.present?
      if next_task_rule.present?
        self.task_completion_based_on_task_rules(params, current_user, next_task_rule)
        self.trackable.update_revision_detail(params)
      else
       self.trackable.update_all_details(params,self)
      end
    elsif task_type_category_name == "Execution"
      #task_rule.present? ? task_completion_based_on_task_rules(params, current_user) : self.create_events(params)
      task_completion_based_on_task_rules(params, current_user) if task_rule.present?
    end
  end

#  def create_events(params)
#    num = (params[:trackable_type] == "Lr" ? obj.number : "")
#    event_master_record_id = EventMasterRecord.find_or_create_by_entity_type_and_name_and_sequence_number(self.trackable.class.name, Event::COMPLETED, 10).try(:id)
#    desc = self.closing_reason_code_id.present? ? "#{self.trackable.class.name} #{num} - #{self.task_type.name} Closed (#{self.completion_reason})" : "#{self.trackable.class.name} #{num} - #{self.task_type.name} Closed"
#    self.trackable.events.create!(event_type: Event::COMPLETED,
#                              event_master_record_id: event_master_record_id,
#                              occurred_at: Time.current,
#                              description: desc)
#  end

  def create_task_complete_event(attrs)
    num = self.trackable.class.name == "Lr" ? trackable.number : ""
    desc = self.closing_reason_code_id.present? ? "#{self.trackable.class.name} #{num} - #{self.task_type.name} #{attrs["state"]} (#{self.completion_reason})" : "#{self.trackable.class.name} #{num} - #{self.task_type.name} #{attrs["state"]}."
    self.events.create!(event_type: Event::COMPLETED,
                        event_master_record_id: EventMasterRecord.where(entity_type: self.class.name, name: Event::COMPLETED).first.try(:id),
                        occurred_at: Time.current,
                        event_location: updater.try(:facility).try(:full_name),
                        event_location_facility_id: updater.try(:facility).try(:id),
                        description: desc
                       )
  end

  def task_completion_based_on_task_rules(params, current_user, next_task_rule = nil)
    return unless self.task_rule_id.present?
    category_nm    = self.task_type.category_code.name
    next_task_rule = find_next_task_rule if ["approved", "completed"].include?(params[:state].to_s.downcase) && next_task_rule.blank?
    entityable     = trackable.is_a?(MarketVehicleAuth) ? trackable.request : trackable
    hold           = entityable.class.name == "Lr" ? entityable.consignment_holds.where(id: hold_id).last : entityable.holds.where(id: hold_id).last if hold_id.present?
    hold           = Hold.manage_hold_details(hold, params, next_task_rule, entityable, category_nm, current_user)
    #create_events(params) if category_nm == "Execution"
    create_ct_tasks(hold, next_task_rule, current_user) if next_task_rule.present? && ["approved", "completed"].include?(params[:state].to_s.downcase)
  end

  def find_next_task_rule
    current_task_rule = task_rule
    return unless current_task_rule.present?
    eligible_task_rules = TaskRule.where(shipx_customer_id: current_task_rule.shipx_customer_id, event_type: current_task_rule.event_type, activity: current_task_rule.activity, entity_type: current_task_rule.entity_type).where("sequence > ?", current_task_rule.sequence)
    return unless eligible_task_rules.present?
    eligible_task_rules.sort_by(&:sequence).detect { |tr| tr.applicable?(trackable) }
  end

  def create_ct_tasks(hold, selected_rule, user)
    company_id             = selected_rule&.shipx_customer_id
    customer_id, vendor_id = company_ids_from_trackable
    group                  = Ct::Group.find_best_match(company_id, customer_id, vendor_id)
    entityable             = trackable.is_a?(MarketVehicleAuth) ? trackable.request : trackable
    assigned_to_facility   = selected_rule.get_task_assigned_to_facility(self, entityable)
    _auto_close_after      = Time.current + selected_rule&.auto_close_after_hours&.hour if selected_rule.auto_closure_allowed? && !trackable.is_a?(MarketVehicleAuth)
    if group.present?
      task = trackable.ct_tasks.create!({task_type_id: selected_rule.task_type_id,
                    start_no_earlier_than: Time.current,
                    task_priority: selected_rule&.task_type&.task_priority,
                    hold_id: hold&.id,
                    task_rule_id: selected_rule&.id,
                    location_id: assigned_to_facility&.id,
                    group_id: group&.id,
                    status: Ct::Task::OPEN,
                    creator_id: creator_id,
                    auto_close_after: _auto_close_after,
                    notes: "" })

       if trackable.is_a?(MarketVehicleAuth)
        trackable.update_market_vehicle_auths(task, user)
       elsif trackable.class.name == "RevisionRequestHeader" && !trackable.entityable.is_a?(Contract)
        if trackable.auto_approve_or_reject.to_s.downcase == "approve"
          task.update_task({state: "approved" ,ct_task: {notes: "Auto Approved"}})
        elsif trackable.auto_approve_or_reject.to_s.downcase == "reject"
          task.update_task({state: "rejected" ,ct_task: {notes: "Auto Rejected"}})
        end
       end
    end
  end

  def company_ids_from_trackable
    _trackable = trackable.is_a?(RevisionRequestHeader) ? trackable.entityable : trackable
    if ["Lr", "Manifest",].include?(_trackable.class.name)
      [_trackable.shipper_id, _trackable.service_provider_id]
    elsif _trackable.class.name == 'Contract'
      [_trackable.customer_id, _trackable.vendor_id]
    elsif _trackable.class.name == 'Quote'
      [_trackable.shipper_id, _trackable.service_provider_id]
    elsif _trackable.class.name == 'SupplementaryServiceOrder'
      [_trackable.customer_id, _trackable.service_provider_id]
    elsif _trackable.class.name == 'Invoice'
      [_trackable.customer_id, _trackable.vendor_id]
    elsif (_trackable.respond_to?(:requestable) && _trackable.requestable.present?) || (_trackable.respond_to?(:vendor_bill?) && _trackable.vendor_bill?)
      [_trackable.service_provider.id, _trackable.service_provider.id]
    else
      [nil, nil]
    end
  end

  def self.create_new_tasks(params,obj)
    self.transaction do
        num = (params[:trackable_type] == "Lr" ? obj.number : "")
        task_type = Ct::TaskType.find(params[:ct_task][:task_type_id])
        _operator_id = params[:ct_task][:operator_id] if params[:ct_task][:operator_id].present?
        if params[:ct_task][:location_id].present? 
          _location_id = params[:ct_task][:location_id]
        elsif _operator_id.present?
          _location_id = User.find_by_id(_operator_id).try(:primary_facility).try(:id)
        elsif params[:trackable_type] == "Lr"
          _location_id = obj.current_location.present? ? obj&.current_location_facility_id : obj&.previous_location_facility_id
        end
        ref = (params[:trackable_type] == "Lr" ? "" : "#{task_type.name}")
        unless params[:trackable_type] == "Lr"
        event_master_record_id = EventMasterRecord.find_or_create_by_entity_type_and_name_and_sequence_number(obj.class.name, Event::CREATED, 10).try(:id)
        obj.events.create!(event_type: Event::CREATED,
                              event_master_record_id: event_master_record_id,
                              occurred_at: Time.current,
                              event_location_facility_id: _location_id.present? ? _location_id : nil,
                              description: "#{obj.class.name} #{num} - #{task_type.name} #{Event::CREATED}")
        end
        group = Ct::Group.find_best_match1(obj.service_provider.id, obj.shipper.id) if params[:trackable_type] == "Lr"
        group = Ct::Group.find_best_match1(obj.employed_by.id) if params[:trackable_type] == "User"
        obj.ct_tasks.create!(reference: ref,
                             task_type_id: task_type.id,
                             task_priority: task_type.task_priority,
                             group_id: group.id,
                             status: Ct::Task::OPEN,
                             start_no_earlier_than: Time.current,
                             operator_id: _operator_id,
                             location_id: _location_id,
                             location_name: Facility.find_by_id(_location_id).try(:name),
                             notes: params[:ct_task][:notes]) if task_type.present? && group.present?
        obj.save!
    end
  end

  def self.fetch_market_vehicle_tasks_for_facilities(facilities_ids, current_user=nil, task_type=true)
    task_type_ids = []

    if task_type == true
      user_subscribed_task_type = MarketVehicleAuth.get_task_type(current_user)
      return unless user_subscribed_task_type.present?

      task_type_ids = current_user.task_assignments.map(&:task_type_id) & user_subscribed_task_type.map(&:id)
      Ct::Task.where(trackable_type: "MarketVehicleAuth",
                     task_type_id: task_type_ids,
                      location_id: facilities_ids)

    else
       Ct::Task.where(trackable_type: "MarketVehicleAuth",
                      location_id: facilities_ids)

    end


  end 

  # def self.fetch_all_tasks(group_permission,current_user, page=1)
  #   status_str = "#{Ct::Task::OPEN_TASK_STATUSES.map { |sts| "'#{sts}'" }.join(', ')}"
  #   condition = ["status in (#{status_str})"]
  #   orCondition = false
  #   if group_permission
  #     group_ids = current_user.group_assignments.joins(:group).where("ct_groups.active = ?",true).map(&:group_id)
  #     condition.push("group_id in (#{group_ids.uniq.join(',')})") if group_ids.present?
  #     task_assigns = current_user.task_assignments.joins(:task_type).where("ct_task_types.active = ?",true).map(&:task_type_id)
  #     condition.push("(location_id in (#{current_user.facility_ids.uniq.join(',')}) OR location_id is null)") unless current_user.search_across_facilities?
  #     orCondition = true if task_assigns.present? || group_ids.present?
  #     task_type_ids = Ct::TaskType.non_tracking_task_type_ids
  #     task_type_ids = task_type_ids & task_assigns if task_assigns.present?
  #     condi = condition
  #     query = where(condi).where(task_type_id: task_type_ids)
  #     query = query.where("not exists (select 1 from revision_request_headers where id = ct_tasks.trackable_id and entityable_type = ?)", 'Contract')

  #     query.order('id desc').preload(:task_type, :location, :tracking_rule, :group, :task_rule, :customer, :transporter, :trackable).paginate(page: page, per_page: 30)
  #   end
  # end

  def self.is_record_exists?(httt)
    if httt.class.name == "HoldTypeTaskType"
      where(task_type_id: httt.task_type_id, hold_type_id:httt.hold_type_id).present?
    else
      where(task_type_id: httt.task_type_id).present?
    end
  end

  def shipx_customer
    if @shipx_customer.nil?
       @shipx_customer = task_type.company
    end
    @shipx_customer
  end

#----- Notification Module starts----------

  def service_user
    customer.present? ? customer : shipx_customer
  end

  def service_provider
    transporter.present? ? transporter : shipx_customer
  end 

  def customer_facilities(event=nil)
    [[service_user_pickup_facilities], [], [service_user&.primary_facility], [event.try(:event_location_facility_for, [service_user&.id])]]
  end

  def service_provider_facilities(event=nil)
    [[service_provider_pickup_facilities], [], [service_provider&.primary_facility], [event.try(:event_location_facility_for, [service_provider&.id])]]
  end

  def service_user_pickup_facilities
    return nil if location.blank?

    if location.try(&:company) == service_user
       location
    else
      nil
    end
  end

  def service_provider_pickup_facilities
    return nil if location.blank?

    if location.try(&:company) == service_provider
      location
    else
      nil
    end
  end

  def market_vehicle_auth_dashboard_url
    URI.join(ShipxConfig::CURRENT_HOST_NAME_HTTPS, "market_vehicle_auths/dashboard").to_s  if self.trackable.class == MarketVehicleAuth && ShipxConfig::CURRENT_HOST_NAME_HTTPS.present? 
  end

  def task_facility
     location&.name
  end

  def task_requested_by
    creator&.name
  end

  def email_xml(event=nil)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('task-name', task_type.try(&:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('request-number', trackable.respond_to?(:request) ? trackable.try(&:request).try(&:number) : nil) }
      a.push Proc.new { |op, rec| op[:builder].tag!('event-description', event.try(:description)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('dashboard-url', market_vehicle_auth_dashboard_url) }     
    end
    methods = [:id, :reference, :task_type_name, :task_facility, :execution_status, :status, :task_requested_by ]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def shipx_message_xml(event=nil)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('task-name', task_type.try(&:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('request-number', trackable.respond_to?(:request) ? trackable.try(&:request).try(&:number) : nil) }
      a.push Proc.new { |op, rec| op[:builder].tag!('event-description', event.try(:description)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('dashboard-url', market_vehicle_auth_dashboard_url) }     
    end
    methods = [:id, :reference, :task_type_name, :task_facility, :execution_status, :status, :task_requested_by ]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end


  def sms_xml(event=nil)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('task-name', task_type.try(&:name)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('request-number', trackable.respond_to?(:request) ? trackable.try(&:request).try(&:number) : nil) }
      a.push Proc.new { |op, rec| op[:builder].tag!('event-description', event.try(:description)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('dashboard-url', market_vehicle_auth_dashboard_url) }     
    end
    methods = [:id, :reference, :task_type_name, :task_facility, :execution_status, :status, :task_requested_by]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end


#-----Notification Module Ends------

  def approval_users
    user_ids = task_type&.task_assignments&.pluck(:user_id)
    users = User.where(id: user_ids).preload(:group_assignments, :facilities).all
    users = users.select { |u| u.eligible_for_task_group_id?(group_id) } if group_id.present?
    users = users.select { |u| u.subscribed_facility_ids.include?(location_id) } if location_id.present?
    users
  end

  def recreate_task(user = nil)
    return false unless task_rule.present?
    company_id             = task_rule&.shipx_customer_id
    customer_id, vendor_id = company_ids_from_trackable
    group                  = Ct::Group.find_best_match(company_id, customer_id, vendor_id)
    assigned_to_facility_id   = self.location_id
    hold                   = Hold.fetch_or_create_hold_for(task_rule, trackable, user) if task_rule.auto_hold_type_id.present?
    _auto_close_after      = Time.current + task_rule&.auto_close_after_hours&.hour if task_rule.auto_closure_allowed?
    Ct::Task.transaction do
    if group.present?
       ct = trackable.ct_tasks.create!({task_type_id: task_rule.task_type_id,
                    start_no_earlier_than: Time.current,
                    task_priority: task_rule&.task_type&.task_priority,
                    hold_id: hold&.id,
                    task_rule_id: task_rule_id,
                    location_id: assigned_to_facility_id,
                    group_id: group&.id,
                    status: Ct::Task::OPEN,
                    creator_id: creator_id,
                    auto_close_after: _auto_close_after,
                    notes: "" })
     self.update_attributes!(reapproval_task_id: ct&.id)
    end
   end
  end

  def auto_close_reason_code_id
    task_type.auto_close_reason_code_id
  end

  def auto_closure_allowed?
    task_type.auto_closure_allowed?
  end

  def auto_approve_or_complete_allowed?
    task_type.auto_approve_or_complete_allowed?
  end

  def auto_reject_allowed?
    task_type.auto_reject_allowed?
  end

  private

  def sub_task_event?
    sub_task_id.present?
  end

  def execute_sub_task_event!
    sub_task = sub_tasks.find_by_id(sub_task_id)
    raise ShipxException.new("Incorrect Sub Task", self) if sub_task.blank?
    sub_task.upload_update!(self)
  end

  def eventable_match?
    trackable_str.present? &&
      trackable.present? &&
      trackable_str == "#{trackable_type}:#{trackable_id}"
  end

  def valid_event_type?
    event_type.present? &&
      EVENT_TYPES.include?(event_type) &&
      ((trackable.is_a?(Manifest) && TRIP_EVENT_TYPES.include?(event_type)) ||
        (trackable.is_a?(Lr) && LR_EVENT_TYPES.include?(event_type)))
  end

  def set_reference
    if reference.blank?
      current_count = Ct::Task.where(trackable_type: self.trackable_type, trackable_id: self.trackable_id).count
      prefix = if self.trackable_type.eql?(Company.to_s)
                 self.trackable.name.downcase.parameterize
               elsif self.trackable_type.eql?(Invoice.to_s)
                 self.trackable.send(:shipx_reference).to_s
               elsif self.trackable.respond_to?(:number)
                 self.trackable.send(:number)
               else
                 "#{self.trackable_type}-#{self.trackable.id}"
               end

      self.reference = prefix + "-#{current_count + 1}"
    end
  end

  def create_audit_record
    activity = []
    unless new_record?
      activity << if self.operator_id_changed?
                    prev_operator = self.operator_id_was.present? ? User.find(self.operator_id_was).name : 'None'
                    curr_operator = self.operator_id.present? ? self.operator.name : 'None'
                    "operator: #{prev_operator} -> #{curr_operator}"
                  end
      activity << if self.status_changed?
                    "status: #{self.status_was.try(:humanize)} -> #{self.status.try(:humanize)}" + (self.reason_for_closing.present? ? " with reason: #{self.reason_for_closing}" : '') + (self.closing_reason_code_id.present? ? " (#{self.completion_reason})" : "")
                  end
    end
    activity << "#{self.status&.humanize}" if new_record?
    user_id = new_record? ? creator_id.presence || updater_id : updater_id
    self.task_audits.build(event: new_record? ? 'Created' : 'Updated',
                           activity: activity.compact.join(', '),
                           user_id: Ct::TaskAudit.current_user.try(:id).presence || user_id) if activity.present?
  end


end

# == Schema Information
#
# Table name: ct_tasks
#
#  id                                     :integer          not null, primary key
#  reference                              :string(255)
#  task_type_id                           :integer
#  customer_id                            :integer
#  task_priority                          :string(255)
#  start_no_earlier_than                  :datetime
#  transporter_id                         :integer
#  trackable_id                           :integer
#  trackable_type                         :string(25)
#  valid_shifts                           :string(255)
#  eta                                    :datetime
#  group_id                               :integer
#  operator_id                            :integer
#  status                                 :string(15)
#  notes                                  :text
#  created_at                             :datetime
#  updated_at                             :datetime
#  tracking_rule_id                       :integer
#  closed_at                              :datetime
#  creator_id                             :integer
#  updater_id                             :integer
#  hold_type_id                           :integer
#  sub_task_exists                        :boolean
#  location_id                            :integer
#  location_name                          :string(255)
#  vehicle_check_in_approval_task_type_id :integer
#  closing_reason_code_id                 :integer
#  hold_id                                :integer
#  task_rule_id                           :integer
#  execution_status                       :string(255)
#  reapproval_task_id                     :string(255)
#
# Indexes
#
#  idx_ct_tasks_creator_id_created_time         (creator_id,created_at)
#  idx_ct_tasks_task_type_id_status_start_time  (task_type_id,status,start_no_earlier_than)
#  idx_tasks1                                   (group_id,status,closed_at,start_no_earlier_than,operator_id)
#
