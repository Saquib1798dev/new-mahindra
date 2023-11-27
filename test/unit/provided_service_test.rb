require File.dirname(__FILE__) + '/../test_helper'

class ProvidedServiceTest < ActiveSupport::TestCase
  test "should be invalid without service provider" do
    assert_no_difference 'ProvidedService.count' do
      s = ProvidedService.new(valid_provided_service_attributes.except(:service_provider))
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:service_provider_id)
    end
  end

  test "should be invalid without service" do
    assert_no_difference 'ProvidedService.count' do
      s = ProvidedService.new(valid_provided_service_attributes.except(:service))
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:service_id)
    end
  end

  test "should be invalid without valid max_weight and min_weight" do
    assert_no_difference 'ServicedState.count' do
      s = ProvidedService.new(valid_provided_service_attributes.except(:min_weight))
      s.min_weight = 'abcd'
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:min_weight)
      s.min_weight = '500.00'
      s.max_weight = 'xyz'
      assert s.invalid?
      assert !s.save
      assert s.errors.on(:max_weight)
    end
  end

  test "should create a valid provided_service" do
    assert_difference 'ProvidedService.count' do
      s = ProvidedService.new(valid_provided_service_attributes)
      assert s.valid?
      assert s.save
      assert s.errors.empty?
      s.max_weight, s.min_weight = nil, nil
      assert s.valid?
      assert s.save
      assert s.errors.empty?
      assert_equal s.name, s.service.name
      assert_equal s.is_partial_load, s.service.is_partial_load
      assert_equal s.is_full_load, s.service.is_full_load
    end
  end

  test "in_weight_range should run correctly" do
    s = ProvidedService.new(valid_provided_service_attributes)
    assert s.save
    assert_equal false, s.in_weight_range?(200)
    assert_equal false, s.in_weight_range?(6000)
    assert_equal false, s.in_weight_range?(nil)
    assert_equal true,  s.in_weight_range?(500)
    assert_equal true,  s.in_weight_range?(5000)
    assert_equal true,  s.in_weight_range?(1000)
  end

  pending_test "build_provided_service_option should build right number of objects" do
    s = ProvidedService.new(valid_provided_service_attributes)
    assert s.save
  end

  protected
  def valid_provided_service_attributes
    {
     :service => Service.create(:name => 'LTL', :is_partial_load => true),
     :service_provider => valid_service_provider,
     :min_weight => 500,
     :max_weight => 5000
    }
  end
end

# == Schema Information
#
# Table name: provided_services
#
#  id                  :integer(4)      not null, primary key
#  service_provider_id :integer(4)
#  service_id          :integer(4)
#  min_weight          :float
#  max_weight          :float
#  created_at          :datetime
#  updated_at          :datetime
#

