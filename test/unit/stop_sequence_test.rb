require 'test_helper'

class StopSequenceTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: stop_sequences
#
#  id              :integer(4)      not null, primary key
#  static_route_id :integer(4)
#  facility_id     :integer(4)
#  position        :integer(4)
#  creator_id      :integer(4)
#  updater_id      :integer(4)
#  created_at      :datetime
#  updated_at      :datetime
#  is_pickup_point :boolean(1)      default(TRUE)
#  is_drop_point   :boolean(1)      default(TRUE)
#

