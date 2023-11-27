class Ct::TaskAudit < ActiveRecord::Base
  belongs_to :task, class_name: 'Ct::Task'
  belongs_to :user

  cattr_accessor :current_user
end

# == Schema Information
#
# Table name: ct_task_audits
#
#  id         :integer          not null, primary key
#  task_id    :integer
#  event      :string(255)
#  activity   :string(255)
#  user_id    :integer
#  created_at :datetime
#  updated_at :datetime
#
# Indexes
#
#  index_ct_task_audits_on_task_id  (task_id)
#
