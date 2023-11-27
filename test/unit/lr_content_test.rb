require 'test_helper'

class LrContentTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: lr_contents
#
#  id              :integer(4)      not null, primary key
#  lr_id           :integer(4)
#  product_name    :string(255)
#  units           :integer(4)
#  uom             :string(20)
#  length          :string(10)
#  width           :string(10)
#  height          :string(10)
#  units_delivered :integer(4)
#  units_damaged   :integer(4)
#  units_short     :integer(4)
#  creator_id      :integer(4)
#  updater_id      :integer(4)
#  created_at      :datetime
#  updated_at      :datetime
#  unit_type       :string(20)
#  is_delivered    :boolean(1)
#  request_id      :integer(4)
#  product_id      :integer(4)
#

