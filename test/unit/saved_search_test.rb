require 'test_helper'

class SavedSearchTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: saved_searches
#
#  id                 :integer(4)      not null, primary key
#  name               :string(40)
#  query              :string(150)
#  model_name         :string(25)
#  engine_type        :string(10)
#  creator_company_id :integer(4)
#  creator_id         :integer(4)
#  updater_id         :integer(4)
#  created_at         :datetime
#  updated_at         :datetime
#  referer            :string(80)
#

