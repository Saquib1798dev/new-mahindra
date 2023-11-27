require 'test_helper'

class ManifestLrTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: manifest_lrs
#
#  id                      :integer(4)      not null, primary key
#  manifest_id             :integer(4)
#  lr_id                   :integer(4)
#  status                  :string(15)
#  loaded_at_location      :string(50)
#  unloaded_at_location    :string(50)
#  loaded_at_facility_id   :integer(4)
#  unloaded_at_facility_id :integer(4)
#  loaded_at               :datetime
#  unloaded_at             :datetime
#  created_at              :datetime
#  updated_at              :datetime
#  creator_id              :integer(4)
#  updater_id              :integer(4)
#  pickup_stop_sequence    :integer(4)
#  drop_stop_sequence      :integer(4)
#

