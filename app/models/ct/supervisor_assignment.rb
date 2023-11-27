class Ct::SupervisorAssignment < ActiveRecord::Base
  belongs_to :user
  belongs_to :group, class_name: 'Ct::Group'
  belongs_to :shift, class_name: 'Ct::Shift'

  validates_presence_of :user_id, :group_id, :shift_id
  validates_uniqueness_of :user_id, scope: [:shift_id, :group_id]

  def self.description_for_supervisor(user)
    self.where(user_id: user.id).group_by(&:shift).map { |shift, assignments| "#{assignments.map(&:group).map(&:name).join(', ')} in #{shift.name}" }.join('; ')
  end
end

# == Schema Information
#
# Table name: ct_supervisor_assignments
#
#  id         :integer          not null, primary key
#  user_id    :integer
#  group_id   :integer
#  shift_id   :integer
#  created_at :datetime
#  updated_at :datetime
#
# Indexes
#
#  index_ct_supervisor_assignments_on_shift_id_and_group_id  (shift_id,group_id)
#  index_ct_supervisor_assignments_on_user_id                (user_id)
#
