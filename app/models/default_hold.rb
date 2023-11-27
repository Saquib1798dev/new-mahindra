class DefaultHold < ActiveRecord::Base
	belongs_to :company
	belongs_to :hold_type
  	validates_uniqueness_of :hold_type_id, scope: [:company_id], :message => "^Hold Type is already taken"
  	scope :fetch_default_hold_details, ->(company_id,type){joins(:hold_type).where("company_id = ? and hold_types.entity_type = ?",company_id,type)}
end

# == Schema Information
#
# Table name: default_holds
#
#  id           :integer          not null, primary key
#  company_id   :integer
#  hold_type_id :integer
#  created_at   :datetime
#  updated_at   :datetime
#  creator_id   :integer
#  updater_id   :integer
#
