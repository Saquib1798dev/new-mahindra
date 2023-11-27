class TaskAssignment < ActiveRecord::Base
	belongs_to :user
	belongs_to :task_type, class_name: "Ct::TaskType"
end

# == Schema Information
#
# Table name: task_assignments
#
#  id           :integer          not null, primary key
#  user_id      :integer
#  task_type_id :integer
#  creator_id   :integer
#  updater_id   :integer
#  created_at   :datetime
#  updated_at   :datetime
#
