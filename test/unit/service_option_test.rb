require File.dirname(__FILE__) + '/../test_helper'

class ServiceOptionTest < ActiveSupport::TestCase
  test "should be invalid without name" do
    assert_no_difference 'ServiceOption.count' do
      s = ServiceOption.new(valid_service_option_attributes.except(:name))
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:name)
    end
  end

  test "should create a valid service_option" do
    assert_difference 'ServiceOption.count' do
      s = ServiceOption.new(valid_service_option_attributes)
      assert s.save
      assert s.valid?
      assert s.errors.empty?
    end
  end

 protected
 def valid_service_option_attributes
   {
     :name => 'Normal',
     :service => Service.create(:name => 'FTL')
   }
 end
end

# == Schema Information
#
# Table name: service_options
#
#  id         :integer(4)      not null, primary key
#  service_id :integer(4)
#  name       :string(255)
#  created_at :datetime
#  updated_at :datetime
#

