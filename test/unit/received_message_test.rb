require 'test_helper'

class ReceivedMessageTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: received_messages
#
#  id                :integer(4)      not null, primary key
#  message_detail_id :integer(4)
#  state             :string(10)      default("created")
#  recipient_id      :integer(4)
#  created_at        :datetime
#  updated_at        :datetime
#  creator_id        :integer(4)
#  updater_id        :integer(4)
#  yanker_id         :integer(4)
#  sms_sent_at       :datetime
#

