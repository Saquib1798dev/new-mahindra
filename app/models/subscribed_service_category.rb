class SubscribedServiceCategory < ActiveRecord::Base
  belongs_to             :service_category
  belongs_to             :company
  attr_accessor          :is_subscribed, :is_new_record
  validates_presence_of  :company_id, :service_category
  delegate               :name, :to => :service_category, allow_nil: true

  def is_new_record
    new_record? ? true : false
  end
end

# == Schema Information
#
# Table name: subscribed_service_categories
#
#  id                  :integer          not null, primary key
#  service_category_id :integer
#  company_id          :integer
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime
#  updated_at          :datetime
#
# Indexes
#
#  index_subscribed_service_categories_on_company_id  (company_id)
#
