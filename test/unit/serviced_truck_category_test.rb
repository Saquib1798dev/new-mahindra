require File.dirname(__FILE__) + '/../test_helper'

class ServicedTruckCategoryTest < ActiveSupport::TestCase
  test "should be invalid without service_provider" do
    assert_no_difference 'ServicedTruckCategory.count' do
      t = ServicedTruckCategory.new(valid_serviced_truck_category_attributes.except(:service_provider))
      assert t.invalid?
      assert !t.save
      assert t.errors.on(:service_provider_id)
    end
  end

  test "should be invalid without truck_category" do
    assert_no_difference 'ServicedTruckCategory.count' do
      t = ServicedTruckCategory.new(valid_serviced_truck_category_attributes.except(:truck_category))
      assert t.invalid?
      assert !t.save
      assert t.errors.on(:truck_category_id)
    end
  end

  test "should create valid serviced_truck_category" do
    assert_difference 'ServicedTruckCategory.count' do
      t = ServicedTruckCategory.new(valid_serviced_truck_category_attributes)
      assert t.valid?
      assert t.save
      assert t.errors.empty?
      assert_equal t.truck_category.name, t.name
      assert_equal t.truck_category.max_weight, t.max_weight
    end
  end

 protected
 def valid_serviced_truck_category_attributes
   {
     :truck_category   => truck_categories(:normal_6mt),
     :service_provider => companies(:venky)
   }
 end
end

# == Schema Information
#
# Table name: serviced_truck_categories
#
#  id                  :integer(4)      not null, primary key
#  service_provider_id :integer(4)
#  truck_category_id   :integer(4)
#  created_at          :datetime
#  updated_at          :datetime
#

