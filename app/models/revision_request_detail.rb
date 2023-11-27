class RevisionRequestDetail < ActiveRecord::Base
	belongs_to :revision_request_header
	attr_accessor :fixed_charge
end

# == Schema Information
#
# Table name: revision_request_details
#
#  id                         :integer          not null, primary key
#  revision_request_header_id :integer
#  field_name                 :string(255)
#  field_id                   :string(255)
#  current_value              :string(255)
#  requested_value            :string(255)
#  creator_id                 :integer
#  updater_id                 :integer
#  created_at                 :datetime
#  updated_at                 :datetime
#  current_unit               :string(25)
#  requested_unit             :string(25)
#  notes                      :string(255)
#  current_unit_measure       :string(255)
#  requested_unit_measure     :string(255)
#  requested_for_field_id     :integer
#
