class DocketRequest < ActiveRecord::Base
  # attr_accessible :title, :body
end

# == Schema Information
#
# Table name: docket_requests
#
#  id                    :integer          not null, primary key
#  requester_id          :integer
#  service_provider_id   :integer
#  range_id              :integer
#  requested_count       :integer
#  shipper_id            :integer
#  pickup_branch_id      :integer
#  provided_service_id   :integer
#  consignor_facility_id :integer
#  first_no_in_range     :string(255)
#  last_no_in_range      :string(255)
#  consignment_type      :string(255)
#  input_params          :text
#  creator_id            :integer
#  updater_id            :integer
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#
