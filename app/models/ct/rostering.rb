class Ct::Rostering < ActiveRecord::Base
	belongs_to :shift, class_name: 'Ct::Shift'
	belongs_to :operator_assignment, class_name: 'Ct::OperatorAssignment'
	has_one		 :operator, through: :operator_assignment
	has_one		 :calendar, through: :shift

	validates_presence_of :operator_assignment_id, :scheduled_on
	validates_uniqueness_of :operator_assignment_id, scope: :scheduled_on, message: "^Operator is already assigned"
	validate :validate_scheduled_on

	def shift_name
		shift.try(:name).presence || "Week Off"
	end

	private

	def validate_scheduled_on
		return if shift_id.blank? || scheduled_on.blank?
		errors.add(:base,"Based on Calendar it's Off") unless calendar.open_on_day?(scheduled_on.beginning_of_day)
	end

end

# == Schema Information
#
# Table name: ct_rosterings
#
#  id                     :integer          not null, primary key
#  operator_assignment_id :integer
#  shift_id               :integer
#  scheduled_on           :date
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  creator_id             :integer
#  updater_id             :integer
#
# Indexes
#
#  index_ct_rosterings_on_operator_assignment_id_and_scheduled_on  (operator_assignment_id,scheduled_on)
#  index_ct_rosterings_on_operator_assignment_id_and_shift_id      (operator_assignment_id,shift_id)
#
