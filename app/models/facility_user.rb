class FacilityUser < ActiveRecord::Base
  belongs_to                    :user
  belongs_to                    :facility
  #validates_uniqueness_of       :user_id, :scope => [:facility_id]
  before_destroy                :prevent_subscription_with_primary_facility
  attr_accessor                 :is_subscribed, :is_new_record, :is_primary
  delegate                      :name, :to => :facility, :prefix => true
  accepts_nested_attributes_for :user # this is kind of hack to prevent duplicate facility_users entries

  def prevent_subscription_with_primary_facility
     if (!allow_delete?) then
       errors.add(:base, "A primary subscription cannot be deleted")
       return false
     end
     return true
  end

  def allow_delete?
    (facility_id == user.facility_id || user_id == facility.primary_user_id) ? false : true
  end
end

# == Schema Information
#
# Table name: facility_users
#
#  id          :integer          not null, primary key
#  facility_id :integer
#  user_id     :integer
#  created_at  :datetime
#  updated_at  :datetime
#
# Indexes
#
#  index_facility_users_on_facility_id  (facility_id)
#  index_facility_users_on_user_id      (user_id)
#
