require 'test_helper'

class ConsignmentContentTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: consignment_contents
#
#  id                  :integer(4)      not null, primary key
#  description         :string(255)
#  units               :integer(4)
#  unit_type           :string(255)
#  created_at          :datetime
#  updated_at          :datetime
#  creator_id          :integer(4)
#  updater_id          :integer(4)
#  request_id          :integer(4)
#  length              :string(255)
#  width               :string(255)
#  height              :string(255)
#  dimensional_weight  :float
#  dimensional_uom     :string(255)
#  original_request_id :integer(4)
#  product_id          :integer(4)
#

