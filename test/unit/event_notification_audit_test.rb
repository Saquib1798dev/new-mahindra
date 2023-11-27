require 'test_helper'

class EventNotificationAuditTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: event_notification_audits
#
#  id           :integer(4)      not null, primary key
#  event_id     :integer(4)
#  channel_type :string(20)
#  sent_to      :string(255)
#  is_processed :boolean(1)
#  creator_id   :integer(4)
#  updater_id   :integer(4)
#  created_at   :datetime
#  updated_at   :datetime
#

