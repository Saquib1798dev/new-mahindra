class SubscribedPrivilege < ActiveRecord::Base
  # stampable
  belongs_to :privilege_group
  belongs_to :privilege,  :polymorphic => true
  audited    :associated_with => :privilege_group, allow_mass_assignment: true, except: [:creator_id, :updater_id]

  delegate              :name, :description, :privilege_classification, :to => :privilege
  validates_presence_of :privilege_id, :privilege_group_id

  attr_accessor         :is_subscribed, :is_new_record

  def is_new_record
    new_record? ? true : false
  end
end
# == Schema Information
#
# Table name: subscribed_privileges
#
#  id                 :integer          not null, primary key
#  privilege_group_id :integer
#  privilege_id       :integer          not null
#  creator_id         :integer
#  updater_id         :integer
#  created_at         :datetime
#  updated_at         :datetime
#  privilege_type     :string(50)       not null
#
# Indexes
#
#  index_subscribed_privileges_on_privilege_group_id  (privilege_group_id)
#

#
