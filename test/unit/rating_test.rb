require 'test_helper'

class RatingTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: ratings
#
#  id                       :integer(4)      not null, primary key
#  service_provider_id      :integer(4)
#  origin                   :string(255)
#  destination              :string(255)
#  star                     :integer(4)
#  supports_online_tracking :boolean(1)      default(TRUE)
#  supports_pickup          :boolean(1)      default(TRUE)
#  supports_delivery        :boolean(1)      default(TRUE)
#  free_insurance_limit     :integer(4)
#  created_at               :datetime
#  updated_at               :datetime
#

