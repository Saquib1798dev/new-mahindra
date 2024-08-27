class SubscribedCompanyPrivilege < ActiveRecord::Base
  belongs_to            :company
  belongs_to            :company_privilege
  delegate              :name, :description, :privilege_classification, :to => :company_privilege
  validates_presence_of :company_privilege_id, :company_id
  attr_accessor         :is_subscribed, :is_new_record
  default_scope -> {
    eager_load(:company_privilege)
    .order('company_privileges.privilege_classification')
  }

  def is_new_record
    new_record? ? true : false
  end
end

# == Schema Information
#
# Table name: subscribed_company_privileges
#
#  id                   :integer          not null, primary key
#  company_id           :integer
#  company_privilege_id :integer
#  created_at           :datetime
#  updated_at           :datetime
#
# Indexes
#
#  index_subscribed_company_privileges_on_company_id  (company_id)
#