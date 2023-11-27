class OperatorLogoutDetail < ActiveRecord::Base
  	belongs_to :shift, class_name: 'Ct::Shift'
	belongs_to :operator, class_name: 'User'
	belongs_to :group, class_name: 'Ct::Group'

	validates_presence_of :operator_id, :logout_time
	validate :validate_logout_time

	private

	def validate_logout_time
		errors.add(:base,"Logout Time is not Valid") if logout_time.blank?
	end
end

# == Schema Information
#
# Table name: operator_logout_details
#
#  id                 :integer          not null, primary key
#  operator_id        :integer
#  group_id           :integer
#  shift_id           :integer
#  logout_time        :datetime
#  pending_task_count :integer
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  creator_id         :integer
#  updater_id         :integer
#  closed_task_count  :integer
#
# Indexes
#
#  index_operator_logout_details_on_operator_id_and_group_id  (operator_id,group_id)
#
