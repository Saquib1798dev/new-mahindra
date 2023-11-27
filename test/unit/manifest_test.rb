require 'test_helper'

class ManifestTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: manifests
#
#  id                             :integer(4)      not null, primary key
#  number                         :string(25)
#  vehicle_number                 :string(15)
#  string                         :string(15)
#  origin_facility_id             :integer(4)
#  final_destination_facility_id  :integer(4)
#  service_provider_id            :integer(4)
#  status                         :string(15)
#  creator_id                     :integer(4)
#  updater_id                     :integer(4)
#  created_at                     :datetime
#  updated_at                     :datetime
#  is_delivery_to_customer        :boolean(1)      default(FALSE)
#  truck_category_id              :integer(4)
#  trip_distance                  :integer(4)
#  demo_is_vhc_generated          :boolean(1)      default(FALSE)
#  destination_vendor_facility_id :integer(4)
#  destination_vendor_id          :integer(4)
#  lane_id                        :integer(4)
#  manifest_date                  :datetime
#

