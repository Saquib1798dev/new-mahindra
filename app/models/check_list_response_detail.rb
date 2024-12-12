class CheckListResponseDetail < ActiveRecord::Base
	belongs_to :check_list_response_header
	belongs_to :check_list_header_detail
	#already the gem is added and its working for all the models its explicity adding creator method
	#belongs_to :creator, :class_name => "User", foreign_key: :creator_id
	validate :response_value_by_type
	has_one  :attachment, :as => :attachable, :dependent => :destroy, :class_name => '::Attachment'

	private
	def response_value_by_type
		return if response.blank?
		_error = case check_list_header_detail.try(:response_type)
		when "Number" then (response.match(/^[0-9]+$/) ? nil : "Should be Numeric")
		when "Radio" then (check_list_header_detail.type_option.split(',').include?(response) ? nil : "Not included in List")
		end

		errors.add(:response, _error) if _error.present?
	end
end

# == Schema Information
#
# Table name: check_list_response_details
#
#  id                            :integer          not null, primary key
#  check_list_header_detail_id   :integer
#  check_list_response_header_id :integer
#  status                        :boolean          default(TRUE)
#  response                      :string(2048)
#  creator_id                    :integer
#  updater_id                    :integer
#  created_at                    :datetime
#  updated_at                    :datetime
#
