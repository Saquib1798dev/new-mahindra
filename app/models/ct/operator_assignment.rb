class Ct::OperatorAssignment < ActiveRecord::Base
  belongs_to :operator, class_name: 'User'
  # belongs_to :shift, class_name: 'Ct::Shift'
  belongs_to :group,           class_name: 'Ct::Group'
  has_one    :account_manager, through: :group
  has_one    :rostering, -> { where(["ct_rosterings.scheduled_on = ?", Date.today])},      class_name: 'Ct::Rostering'
  has_many   :rosterings,      class_name: 'Ct::Rostering', dependent: :destroy
  has_one    :shift,           through: :rostering
  #has_many   :tasks,   -> { where(proc { "category_codes.name = 'Tracking'" })},        class_name: 'Ct::Task',      primary_key: :operator_id, foreign_key: :operator_id, include: [task_type: :category_code] # AND valid_shifts LIKE '% #{self.shift.try(:id)}\\n%'
#updated syntax
  has_many :tasks,
         -> {
           joins(task_type: :category_code)
           .where('category_codes.name = ?', 'Tracking')
           .includes(:task_type)  # Eager load related models
         },
         class_name: 'Ct::Task',
         primary_key: :operator_id,
         foreign_key: :operator_id


  serialize :customers_list, Array
  validates_presence_of :operator_id
  validates_uniqueness_of :operator_id, scope: :group_id, message: "is already assignment to a group"

  # def self.get_current_seat(operator, shift)
  #   self.where(operator_id: operator.id, shift_id: shift).first.try(:seat)
  # end

  def shift_start_and_end(time=Time.current)
    @shift_start_and_end ||= shift.present? ? shift.try(:earliest_start_and_end, Time.current) : Ct::Shift.current_valid_shifts(operator.company.id, Time.current).first.try(:last, 2)
    # @shift_start_and_end ||= Ct::Shift.in_order(operator.company_id).first.try(:first).try(:earliest_start_and_end, Time.current)
  end

  def open_tasks(sub_task_exists=[false,nil])
    tasks.where(status: Ct::Task::OPEN_TASK_STATUSES, sub_task_exists: sub_task_exists).where("start_no_earlier_than <= ? ", shift_start_and_end.try(:last))
  end

  def completed_tasks(sub_task_exists=[false,nil])
    tasks.where(status: Ct::Task::CLOSED, sub_task_exists: sub_task_exists).where("closed_at BETWEEN ? AND ?", shift_start_and_end.try(:first), shift_start_and_end.try(:last))
  end

  def closed_tasks
    tasks.where(status: Ct::Task::CLOSED, sub_task_exists: [false,nil]).where("closed_at > ? AND start_no_earlier_than <= ?", shift_start_and_end.try(:last), shift_start_and_end.try(:last))
  end

  def open_sub_tasks
    Ct::SubTask.where(task_id: open_tasks(true).map(&:id)).where(is_open: true)
  end

  def completed_sub_tasks
    Ct::SubTask.where(task_id: tasks.where(sub_task_exists: true).map(&:id)).where(is_open: false).where("closed_at BETWEEN ? AND ?", shift_start_and_end.try(:first), shift_start_and_end.try(:last))
  end

  def closed_sub_tasks
    tasks = self.tasks.where(sub_task_exists: true).where("start_no_earlier_than <= ?", shift_start_and_end.try(:last))
    Ct::SubTask.where(task_id: tasks.map(&:id)).where(is_open: false).where("closed_at > ?", shift_start_and_end.try(:last))
  end

  def all_open_tasks
    @all_open_tasks ||= (open_tasks + open_sub_tasks)
  end

  def all_completed_tasks
    @all_completed_tasks ||= (completed_tasks + completed_sub_tasks)
  end

  def all_closed_tasks
    @all_closed_tasks ||= (closed_tasks + closed_sub_tasks)
  end

  def all_completed_task_size
    completed_tasks.count + completed_sub_tasks.count
  end

  def get_tasks_hash(tasks)
    sub_tasks, tasks = tasks.partition{|t| t.is_a?(Ct::SubTask)}
    tasks_h = ActiveSupport::JSON.decode(tasks.map(&:to_row).to_json).flatten.map(&:values).flatten
    sub_tasks.group_by(&:task_id).each do |task_id, sub_tasks|
      if sub_tasks.first.task.trackable.is_a?(Company)
        sub_tasks.each do |sub_task|
          task_h = tasks_h.detect{|task_h| task_h['sub_task_id'] == sub_task.id} || ActiveSupport::JSON.decode(sub_task.to_row.to_json).values.flatten.last
          task_h['sub_tasks'] = ActiveSupport::JSON.decode(sub_task.to_row.to_json).values.flatten
          tasks_h << task_h if tasks_h.detect{|task_h| task_h['sub_task_id'] == sub_task.id}.blank?
        end
      else
        task_h = tasks_h.detect{|task_h| task_h['task_id'] == task_id} || ActiveSupport::JSON.decode(sub_tasks.first.task.to_row.to_json).flatten.map(&:values).flatten.last
        task_h['sub_tasks'] = ActiveSupport::JSON.decode(sub_tasks.map(&:to_row).to_json).flatten.map(&:values).flatten
        tasks_h << task_h if tasks_h.detect{|task_h| task_h['task_id'] == task_id}.blank?
      end
    end
    tasks_h.sort_by{|_h| _h['task_id']}
  end

  def customers_list
    self.read_attribute(:customers_list).select(&:present?)
  end

  def create_rostering_by_ranges!(ranges, shift_id)
    return false if ranges.blank?
    Ct::Rostering.transaction do
      ranges.each{|date| rosterings.build(shift_id: shift_id.presence, scheduled_on: date)}
      save!
    end
  end

  def update_rostering_by_ranges!(ranges, shift_id, old_start=Date.today, old_end=Date.today)
    return false if ranges.blank?
    shift_id_was = self.rosterings.where(scheduled_on: ranges.first).first.try(:shift_id)
    week_rosterings = shift_id_was.blank? ? self.rosterings.where("shift_id is null") : self.rosterings.where(shift_id: shift_id_was)
    week_rosterings = week_rosterings.where("scheduled_on BETWEEN ? AND ?", old_start, old_end).all
    # (ranges.sort.last..ranges.sort.last.end_of_week).to_a.each do |date|
    #   rostering = self.rosterings.where(shift_id: shift_id_was, scheduled_on: date).last
    #   if rostering.present?
    #     week_rosterings << rostering
    #   else
    #     break
    #   end
    # end
    Ct::Rostering.transaction do
      valid_rosterings = []
      ranges.each do |date|
        rostering = week_rosterings.detect{|r| r.scheduled_on == date}
        rostering.update_attribute(:shift_id, shift_id) if rostering.present? && shift_id != rostering.shift_id
        valid_rosterings << (rostering.presence || rosterings.create(shift_id: shift_id, scheduled_on: date))
      end
      (week_rosterings - valid_rosterings).map(&:destroy)
      true
    end
  end

  def delete_rostering_by_ranges!(ranges, shift_id)
    return false if ranges.blank?
    Ct::Rostering.transaction do
      self.rosterings.where(shift_id: shift_id.presence).where("scheduled_on BETWEEN ? AND ?", ranges.first, ranges.last).map(&:destroy)
      true
    end
  end

  def self.fetch_or_create(user_id, group_id)
    opts = {operator_id: user_id, group_id: group_id}
    self.where(opts).last.presence || self.create(opts)
  end

  def self.fetch_ops(group_id)
    opts = {group_id: group_id}
    self.where(opts)
  end
end

# == Schema Information
#
# Table name: ct_operator_assignments
#
#  id             :integer          not null, primary key
#  operator_id    :integer
#  as_on          :date
#  shift_id       :integer
#  group_id       :integer
#  checkin_at     :datetime
#  checkout_at    :datetime
#  created_at     :datetime
#  updated_at     :datetime
#  customers_list :string(255)      default("--- []\n")
#
# Indexes
#
#  index_ct_operator_assignments_on_shift_id_and_group_id     (shift_id,group_id)
#  index_ct_operator_assignments_on_shift_id_and_operator_id  (shift_id,operator_id)
#
