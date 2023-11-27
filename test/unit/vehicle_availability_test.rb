require 'test_helper'

class VehicleAvailabilityTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: vehicle_availabilities
#
#  id                   :integer(4)      not null, primary key
#  vehicle_id           :integer(4)
#  available_date       :datetime
#  available_at_city    :string(50)
#  available_at_state   :string(20)
#  coordinate_id        :integer(4)
#  driver_name          :integer(4)
#  driver_mobile_number :integer(4)
#  lane_id              :integer(4)
#  current_location     :string(50)
#  status               :string(15)
#  notes                :string(255)
#  creator_id           :integer(4)
#  updater_id           :integer(4)
#  created_at           :datetime
#  updated_at           :datetime
#

