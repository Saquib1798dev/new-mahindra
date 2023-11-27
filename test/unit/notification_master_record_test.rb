require 'test_helper'

class NotificationMasterRecordTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: notification_master_records
#
#  id              :integer(4)      not null, primary key
#  name            :string(100)
#  sequence_number :integer(4)
#  category        :string(50)
#  creator_id      :integer(4)
#  updater_id      :integer(4)
#  created_at      :datetime
#  updated_at      :datetime
#

