require 'test_helper'

class DocumentationTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: documentations
#
#  id            :integer(4)      not null, primary key
#  state         :string(40)
#  movement_type :string(20)
#  form_numbers  :string(255)
#  remarks       :text
#  rule          :text
#  creator_id    :integer(4)
#  updater_id    :integer(4)
#  created_at    :datetime
#  updated_at    :datetime
#

