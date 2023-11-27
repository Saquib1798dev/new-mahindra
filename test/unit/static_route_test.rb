require 'test_helper'

class StaticRouteTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: static_routes
#
#  id         :integer(4)      not null, primary key
#  name       :string(255)
#  lane_id    :integer(4)
#  creator_id :integer(4)
#  updater_id :integer(4)
#  created_at :datetime
#  updated_at :datetime
#

