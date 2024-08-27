class SubscribedCharge < ActiveRecord::Base
  # stampable
  belongs_to :subscribed_to,  :polymorphic => true
  validates_presence_of :subscribed_to, :charge_type
  validates_inclusion_of :charge_type, in: Proc.new { |s| RatingRule.charge_types.keys }
end

# == Schema Information
#
# Table name: subscribed_charges
#
#  id                 :integer          not null, primary key
#  subscribed_to_id   :integer
#  subscribed_to_type :string(255)
#  charge_type        :string(255)
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  creator_id         :integer
#  updater_id         :integer
#
# Indexes
#
#  index_subscribed_charges_on_subscribed_to  (subscribed_to_id,subscribed_to_type)
#
