require 'test_helper'

class VehicleTest < ActiveSupport::TestCase
  # Replace this with your real tests.
  test "the truth" do
    assert true
  end
end

# == Schema Information
#
# Table name: vehicles
#
#  id                         :integer(4)      not null, primary key
#  registration_number        :string(20)
#  owners_name                :string(100)
#  permit_number              :string(50)
#  chasis_number              :string(50)
#  insurance_number           :string(50)
#  insurancecopy_file_name    :string(255)
#  insurancecopy_content_type :string(255)
#  insurancecopy_file_size    :integer(4)
#  rcbookcopy_file_name       :string(255)
#  rcbookcopy_content_type    :string(255)
#  rcbookcopy_file_size       :integer(4)
#  vehicle_category           :string(255)
#  creator_id                 :integer(4)
#  updater_id                 :integer(4)
#  created_at                 :datetime
#  updated_at                 :datetime
#  insurance_with             :string(60)
#  engine_number              :string(25)
#

