class Ct::TaskCalendar < ActiveRecord::Base
  belongs_to :task_type, class_name: 'Ct::TaskType'
  belongs_to :customer, class_name: 'Company'
  belongs_to :transporter, class_name: 'Company'

  serialize :shifts, Array

  validates_presence_of :task_type_id, :shifts

  def deactivate!
    update_attribute(:active, false)
  end
end

# == Schema Information
#
# Table name: ct_task_calendars
#
#  id             :integer          not null, primary key
#  task_type_id   :integer
#  customer_id    :integer
#  transporter_id :integer
#  shifts         :string(255)
#  created_at     :datetime
#  updated_at     :datetime
#  active         :boolean          default(TRUE)
#
