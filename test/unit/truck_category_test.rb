require File.dirname(__FILE__) + '/../test_helper'

class TruckCategoryTest < ActiveSupport::TestCase
  test "should automatically fill name" do
    assert_difference 'TruckCategory.count' do
      u = TruckCategory.new(valid_truck_category_attributes.except(:name))
      assert u.valid?
      assert u.save
      assert !u.errors.on(:name)
    end
  end

  test "should be invalid without max_weight" do
    assert_no_difference 'TruckCategory.count' do
      u = TruckCategory.new(valid_truck_category_attributes.except(:max_weight))
      assert u.invalid?
      assert !u.save
      assert u.errors.on(:max_weight)
    end
  end

  test "should be invalid without truck_type_id" do
    assert_no_difference 'TruckCategory.count' do
      u = TruckCategory.new(valid_truck_category_attributes.except(:truck_type))
      assert u.invalid?
      assert !u.save
      assert u.errors.on(:truck_type_id)
    end
  end

  test "should be invalid without truck_size_id" do
    assert_no_difference 'TruckCategory.count' do
      u = TruckCategory.new(valid_truck_category_attributes.except(:truck_size))
      assert u.invalid?
      assert !u.save
      assert u.errors.on(:truck_size_id)
    end
  end

  test "should create a valid truck_category" do
    assert_difference 'TruckCategory.count' do
      u = TruckCategory.new(valid_truck_category_attributes)
      assert u.valid?
      assert u.save
      assert u.errors.empty?
    end
  end

  protected
  def valid_truck_category_attributes
    {:truck_size => truck_sizes(:small),
     :truck_type => truck_types(:closed),
     :name       => '6MT closed',
     :max_weight => 4000
    }
  end
end

# == Schema Information
#
# Table name: truck_categories
#
#  id                   :integer(4)      not null, primary key
#  name                 :string(255)
#  truck_size_id        :integer(4)
#  truck_type_id        :integer(4)
#  max_weight           :float
#  pct_weight_tolerance :float
#  max_volume           :float
#  pct_volume_tolerance :float
#  max_length           :float
#  max_width            :float
#  max_height           :float
#  created_at           :datetime
#  updated_at           :datetime
#

