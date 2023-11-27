require File.dirname(__FILE__) + '/../test_helper'

class TruckSizeTest < ActiveSupport::TestCase
  test "should be invalid without name" do
    assert_no_difference 'TruckSize.count' do
      u = TruckSize.new
      assert u.invalid?
      assert !u.save
      assert u.errors.on('name')
    end
  end

  test "should create a valid truck_size" do
    assert_difference 'TruckSize.count' do
      u = TruckSize.new(:name => '16 MT')
      assert u.valid?
      assert u.save
      assert u.errors.empty?
    end
  end

  test "on destroy should destroy associated truck categories" do
    u  = truck_sizes(:small)
    normal_6mt = truck_categories(:normal_6mt)
    assert u.valid?
    assert u.truck_categories.present?
    assert !u.truck_categories.empty?
    assert u.truck_categories.include?(normal_6mt)
    u.destroy
    all_truck_categories = TruckCategory.all
    assert !all_truck_categories.include?(normal_6mt)
  end
end

# == Schema Information
#
# Table name: truck_sizes
#
#  id         :integer(4)      not null, primary key
#  name       :string(255)
#  created_at :datetime
#  updated_at :datetime
#

