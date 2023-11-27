class SpecialServiceLine < ActiveRecord::Base
  belongs_to    :requestable, :polymorphic => true
  belongs_to    :special_service
  validates_presence_of 	:special_service
  validates_uniqueness_of :special_service_id, :scope => :requestable_id
  attr_accessor :added

end

# == Schema Information
#
# Table name: special_service_lines
#
#  id                 :integer          not null, primary key
#  special_service_id :integer
#  requestable_id     :integer
#  requestable_type   :string(255)
#  creator_id         :integer
#  updater_id         :integer
#  created_at         :datetime
#  updated_at         :datetime
#
