require 'test_helper'

class ManifestStopTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: manifest_stops
#
#  id                     :integer(4)      not null, primary key
#  manifest_id            :integer(4)
#  stop_sequence          :integer(4)
#  stop_type              :string(10)
#  stop_area              :string(50)
#  stop_company           :string(50)
#  number_of_consignments :integer(4)
#

