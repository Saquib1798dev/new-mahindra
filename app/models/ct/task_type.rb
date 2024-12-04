class Ct::TaskType < ActiveRecord::Base
  belongs_to :company
  has_many :task_calendars, class_name: 'Ct::TaskCalendar', dependent: :destroy
  has_many :tracking_rules, class_name: 'Ct::TrackingRule', dependent: :destroy
  has_many :tasks, class_name: 'Ct::Task', dependent: :destroy
  has_many :hold_type_task_types
  has_many :revision_task_types
  has_many :hold_types, :through => :hold_type_task_types
  has_many :task_assignments
  belongs_to :category_code, foreign_key: "category"
  belongs_to :not_tracking_category_code, -> { where(['category_codes.category != ?', "Tracking"])}, class_name: 'CategoryCode', foreign_key: "category"
  has_many :vehicle_check_in_approval_task_types
  belongs_to  :auto_close_reason_code,   :class_name => 'CategoryCode', :foreign_key => 'auto_close_reason_code_id'

  scope :active, -> { where(active: true) }
  scope :auto_trackable, -> { where(auto_track_required: true) } 

  validates_presence_of :company_id, :name, :sam
  validates_inclusion_of :task_priority, in: Ct::Task::PRIORITIES

  before_destroy :all_tasks_closed?

  def valid_shifts(customer_id=nil, transporter_id=nil)
    valid_cals = task_calendars.where(active: true, task_type_id: self.id)
    valid_cal = valid_cals.where(customer_id: customer_id, transporter_id: transporter_id).first ||
      valid_cals.where(customer_id: customer_id, transporter_id: nil).first ||
      valid_cals.where(customer_id: nil, transporter_id: transporter_id).first ||
      valid_cals.where(customer_id: nil, transporter_id: nil).first

    valid_cal.present? ? Ct::Shift.where(id: valid_cal.shifts).uniq : Ct::Shift.where(company_id: self.company_id)
  end

  def all_tasks_closed?
    Ct::Task.where(task_type_id: self.id).where("status != ?", Ct::Task::CLOSED).count.zero?
  end

  def deactivate!
    update_attribute(:active, false)
  end

  def auto_trackable_tasks
    return [] unless auto_track_required? && active?
    Ct::Task.where(task_type_id: self.id, status: Ct::Task::OPEN).where('start_no_earlier_than < ?', Time.current).all
  end
  
  def manual_tracking?
    !auto_track_required?
  end

  def fetch_user_task(user_id)
    TaskAssignment.where(user_id:user_id,task_type_id:self.id)
  end

  def self.get_task_types_for_event_type(event_or_entity_type = nil, user)
    return [] unless event_or_entity_type.present?
    event_type  = event_or_entity_type.split(".")[1]

    task_types  = case
                  when Event::MARKET_VEHICLE_REQUEST_CREATED == event_type then [CategoryCode.fetch_approval_task]
                  when "RevisionRequestHeader" == event_or_entity_type.split(".")[0] then [CategoryCode.fetch_revision_task]
                  else
                    [CategoryCode.fetch_approval_task, CategoryCode.fetch_execute_task]
                  end
    self.where(active: true, company_id: user&.employed_by.id, category: task_types).map { |_task_type| [_task_type.name, _task_type.id] }
  end

  def self.get_task_type(id = nil)
    Ct::TaskType.where(id: id).last
  end

  def self.get_reason_codes(reason_code_type, user)
    current_company_id = user.employed_by_id
    reason_codes = CategoryCode.list_for(reason_code_type, true, current_company_id)
    reason_codes.uniq
  end

  def auto_closure_allowed?
    return false unless auto_close_after_hours.present?
    return false unless auto_close_reason_code_id.present?
    auto_approve_or_complete_allowed? || auto_reject_allowed?
  end

  def auto_completion_or_approval_reason_code
    auto_close_reason_code if auto_approve_or_complete_allowed?
  end

  def auto_rejection_reason_code
    auto_close_reason_code if auto_reject_allowed?
  end

end

# == Schema Information
#
# Table name: ct_task_types
#
#  id                                   :integer          not null, primary key
#  company_id                           :integer
#  name                                 :string(255)
#  sam                                  :integer
#  is_bulk                              :boolean
#  module_method_name                   :string(255)
#  created_at                           :datetime
#  updated_at                           :datetime
#  autoclose_allowed                    :boolean          default(FALSE)
#  task_priority                        :string(10)       default("normal")
#  active                               :boolean          default(TRUE)
#  auto_track_required                  :boolean          default(FALSE)
#  category                             :integer
#  completion_reason_category_code_type :string(255)
#  rejection_reason_category_code_type  :string(255)
#
# Indexes
#
#  index_ct_task_types_on_company_id  (company_id)
#
