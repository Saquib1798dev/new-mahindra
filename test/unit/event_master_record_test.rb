require 'test_helper'

class EventMasterRecordTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end


# == Schema Information
#
# Table name: event_master_records
#
#  id                            :integer(4)      not null, primary key
#  name                          :string(50)
#  entity_type                   :string(50)
#  sequence_number               :integer(4)
#  is_selectable_from_ui         :boolean(1)      default(TRUE)
#  notification_master_record_id :integer(4)
#  creator_id                    :integer(4)
#  updater_id                    :integer(4)
#  created_at                    :datetime
#  updated_at                    :datetime
#

