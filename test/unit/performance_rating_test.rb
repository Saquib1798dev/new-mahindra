require 'test_helper'

class PerformanceRatingTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: performance_ratings
#
#  id                      :integer(4)      not null, primary key
#  company_relationship_id :integer(4)
#  parameter               :string(50)
#  requested_count         :integer(4)
#  fulfilled_count         :integer(4)
#  start_date              :datetime
#  end_date                :datetime
#  creator_id              :integer(4)
#  updater_id              :integer(4)
#  created_at              :datetime
#  updated_at              :datetime
#

