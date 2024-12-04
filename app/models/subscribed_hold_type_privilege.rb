class SubscribedHoldTypePrivilege < ActiveRecord::Base
  belongs_to            :hold_type
  belongs_to            :company_privilege
  delegate              :name, :description, :privilege_classification, :to => :company_privilege
  validates_presence_of :company_privilege_id, :hold_type_id
  attr_accessor         :is_subscribed, :is_new_record
  #default_scope eager_load(:company_privilege).order('company_privileges.privilege_classification')
  #new updated syntax
  default_scope -> { eager_load(:company_privilege).order('company_privileges.privilege_classification') }


  def is_new_record
    new_record? ? true : false
  end
end

# == Schema Information
#
# Table name: subscribed_hold_type_privileges
#
#  id                   :integer          not null, primary key
#  hold_type_id         :integer
#  company_privilege_id :integer
#  creator_id           :integer
#  updater_id           :integer
#  created_at           :datetime
#  updated_at           :datetime
#
