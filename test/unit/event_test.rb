require 'test_helper'

class EventTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end


# == Schema Information
#
# Table name: events
#
#  id                         :integer(4)      not null, primary key
#  eventable_type             :string(255)
#  eventable_id               :integer(4)
#  description                :string(255)
#  event_severity             :string(255)
#  creator_id                 :integer(4)
#  updater_id                 :integer(4)
#  created_at                 :datetime
#  updated_at                 :datetime
#  event_type                 :string(50)
#  reported_by                :string(100)
#  event_location             :string(100)
#  occurred_at                :datetime
#  event_location_facility_id :integer(4)
#  event_master_record_id     :integer(4)
#  is_notifiable              :boolean(1)      default(FALSE)
#

