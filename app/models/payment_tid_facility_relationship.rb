class PaymentTidFacilityRelationship < ActiveRecord::Base
  
  belongs_to      :facility
  belongs_to      :payment_tid
  validates_uniqueness_of  :payment_tid_id, :scope => :facility_id, :message=> " is already associated with facility"
  validates_presence_of  :payment_tid_id, :message=> " is not selected"

  def payment_tid_name
    payment_tid&.name&.titleize
  end

end

# == Schema Information
#
# Table name: payment_tid_facility_relationships
#
#  id             :integer          not null, primary key
#  payment_tid_id :integer
#  facility_id    :integer
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  creator_id     :integer
#  updater_id     :integer
#
# Indexes
#
#  idx_payement_tid_tid_facility  (payment_tid_id,facility_id)
#
