require File.dirname(__FILE__) + '/../test_helper'

class ProvidedServiceOptionTest < ActiveSupport::TestCase
  test "should be invalid without provided_service" do
    assert_no_difference 'ProvidedServiceOption.count' do
      s = ProvidedServiceOption.new(valid_provided_service_option_attributes.except(:provided_service))
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:provided_service_id)
    end
  end

  test "should be invalid without service_option" do
    assert_no_difference 'ProvidedServiceOption.count' do
      s = ProvidedServiceOption.new(valid_provided_service_option_attributes.except(:service_option))
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:service_option_id)
    end
  end

  test "should create a valid provided_service_option" do
    assert_difference 'ProvidedServiceOption.count' do
      s = ProvidedServiceOption.new(valid_provided_service_option_attributes)
      assert s.valid?
      assert s.save
      assert s.errors.empty?
      assert_equal s.service_option.service.name + '-' + s.service_option.name, s.name
    end
  end

 protected
 def valid_provided_service_option_attributes
   {
     :provided_service => provided_services(:ltl_provided_service),
     :service_option => service_options(:ltl_service_option)
   }
 end
end

# == Schema Information
#
# Table name: provided_service_options
#
#  id                  :integer(4)      not null, primary key
#  provided_service_id :integer(4)
#  service_option_id   :integer(4)
#  created_at          :datetime
#  updated_at          :datetime
#

