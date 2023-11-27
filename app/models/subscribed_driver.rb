class SubscribedDriver < ActiveRecord::Base
  belongs_to :company
  belongs_to :driver
  belongs_to :user
  belongs_to :facility
  
  validates_presence_of   :company_id, message: '^Could not determine Company'
  validates_presence_of   :driver_id,  message: '^Could not determine Driver'
  validates_uniqueness_of :driver_id,  scope: [:user_id, :company_id], :message => '^Driver already Subscribed', :if => Proc.new { |r| r.changed? || new_record?}
  validate 				        :user_and_driver_mobile_number

  attr_accessor  :driver_number

  def user_detail
    return "" if user.blank?
    [user.name, user.login, user.email].select(&:present?).join(' / ')
  end

  private

  def user_and_driver_mobile_number
  	return if user.try(:mobile_number).blank?
  	errors.add(:user_id, '^User and Driver Mobile Number Mismatch') if driver.try(:mobile_number) != user.try(:mobile_number)
  end
end

# == Schema Information
#
# Table name: subscribed_drivers
#
#  id          :integer          not null, primary key
#  driver_id   :integer
#  company_id  :integer
#  creator_id  :integer
#  updater_id  :integer
#  created_at  :datetime
#  updated_at  :datetime
#  user_id     :integer
#  facility_id :integer
#
# Indexes
#
#  index_subscribed_drivers_on_facility_id  (facility_id)
#
