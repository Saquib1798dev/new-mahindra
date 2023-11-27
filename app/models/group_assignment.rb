class GroupAssignment < ActiveRecord::Base
	belongs_to :group , class_name: "Ct::Group"
	belongs_to :user
end

# == Schema Information
#
# Table name: group_assignments
#
#  id         :integer          not null, primary key
#  user_id    :integer
#  group_id   :integer
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime
#  updated_at :datetime
#
