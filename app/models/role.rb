class Role < ActiveRecord::Base
  belongs_to :user
end

# == Schema Information
#
# Table name: roles
#
#  id         :integer          not null, primary key
#  title      :string(255)
#  user_id    :integer
#  created_at :datetime
#  updated_at :datetime
#
# Indexes
#
#  index_roles_on_user_id  (user_id)
#
