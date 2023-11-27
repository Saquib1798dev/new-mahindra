class MessageTypesPrivilegeGroup < ActiveRecord::Base
  belongs_to :privilege_group
  serialize :message_types_list, Array
end

# == Schema Information
#
# Table name: message_types_privilege_groups
#
#  id                 :integer          not null, primary key
#  message_types_list :string(255)      default("--- []\n")
#  privilege_group_id :integer
#  created_at         :datetime
#  updated_at         :datetime
#
# Indexes
#
#  index_message_types_privilege_groups_on_privilege_group_id  (privilege_group_id)
#
