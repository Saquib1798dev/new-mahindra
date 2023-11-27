require 'test_helper'

class SentMessageTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: sent_messages
#
#  id                 :integer(4)      not null, primary key
#  state              :string(10)      default("created")
#  sender_id          :integer(4)
#  created_at         :datetime
#  updated_at         :datetime
#  creator_id         :integer(4)
#  updater_id         :integer(4)
#  sender_facility_id :integer(4)
#

