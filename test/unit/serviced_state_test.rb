require File.dirname(__FILE__) + '/../test_helper'

class ServicedStateTest < ActiveSupport::TestCase
  test "should be invalid without service provider" do
    assert_no_difference 'ServicedState.count' do
      s = ServicedState.new(valid_serviced_state_attributes.except(:service_provider))
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:service_provider_id)
    end
  end

  test "should be invalid without state" do
    assert_no_difference 'ServicedState.count' do
      s = ServicedState.new(valid_serviced_state_attributes.except(:state))
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:state_id)
    end
  end

  test "should be invalid without service_type" do
    assert_no_difference 'ServicedState.count' do
      s = ServicedState.new(valid_serviced_state_attributes.except(:service_type))
      assert s.invalid?
      assert s.errors.on(:service_type)
      s.service_type = 'xyz'
      assert s.invalid?
      assert s.errors.on(:service_type)
      assert !s.save
    end
  end

  test "should create a valid serviced_state" do
    assert_difference 'ServicedState.count' do
      s = ServicedState.new(valid_serviced_state_attributes)
      assert s.valid?
      assert s.save
      assert s.errors.empty?
      assert_equal s.state.name, s.name
      assert ServicedState::SERVICE_TYPE_VALUES.include?(s.service_type)
    end
  end

  protected
  def valid_serviced_state_attributes
    {
     :service_type     => ServicedState::SERVICE_TYPE_FULL,
     :service_provider => valid_service_provider,
     :state            => State.find(1)
    }
  end
end


# == Schema Information
#
# Table name: serviced_states
#
#  id                  :integer(4)      not null, primary key
#  service_provider_id :integer(4)
#  state_id            :integer(4)
#  service_type        :string(20)
#

