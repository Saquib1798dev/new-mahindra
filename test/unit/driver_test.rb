require 'test_helper'

class DriverTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: drivers
#
#  id                       :integer(4)      not null, primary key
#  name                     :string(100)
#  mobile_number            :string(20)
#  license                  :string(255)
#  licensecopy_file_name    :string(255)
#  licensecopy_content_type :string(255)
#  licensecopy_file_size    :integer(4)
#  created_at               :datetime
#  updated_at               :datetime
#

