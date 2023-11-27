require File.dirname(__FILE__) + '/../test_helper'

class HubTest < ActiveSupport::TestCase

  test "should be invalid without name" do
    assert_no_difference 'Hub.count' do
      h = Hub.new(valid_hub_attributes.except(:name))
      assert h.invalid?
      assert !h.save
      assert h.errors.on(:name)
    end
  end

  test "should be invalid without valid coordinate attrubutes" do
    assert_no_difference 'Hub.count' do
      h = Hub.new(valid_hub_attributes.except(:coordinate))
      assert h.invalid?
      h.build_coordinate(valid_coordinate_attributes.except(:city))
      assert h.invalid?
      h.build_coordinate(valid_coordinate_attributes.except(:state))
      assert h.invalid?
      h.build_coordinate(valid_coordinate_attributes.except(:pin).merge(:pin => 'abcd'))
      assert h.invalid?
      assert !h.save
    end
  end

  test "create create valid hub" do
    delhi = Hub.new(:name => "Delhi Hub")
    delhi.build_coordinate(:address_line3 => "Dariyaganj", :city => "Delhi", :state => 'Delhi')
    assert delhi.save
    assert delhi.coordinate.id.present?
    assert delhi.coordinate.lat.present?
    assert delhi.coordinate.lng.present?
    assert_equal "Dariyaganj", delhi.coordinate.address_line3
    assert_equal "Delhi", delhi.coordinate.city
    assert_equal "Delhi Hub", delhi.name
    assert Hub.name_and_id_list.include?([delhi.name, delhi.id])
    assert_equal delhi.city, delhi.coordinate.city
  end

  test "on destroy should destroy associated coordinate" do
    h = Hub.new(valid_hub_attributes)
    assert h.save
    c = h.coordinate
    assert Coordinate.all.include?(c)
    h.destroy
    assert !Coordinate.all.include?(c)
  end

  protected
  def valid_hub_attributes
    {:name => 'Delhi Hub',
     :coordinate => Coordinate.new(valid_coordinate_attributes)
    }
  end

  def valid_coordinate_attributes
    {:city => 'Delhi', :state => 'Delhi', :pin => '110005'}
  end

end

# == Schema Information
#
# Table name: hubs
#
#  id         :integer(4)      not null, primary key
#  name       :string(255)
#  created_at :datetime
#  updated_at :datetime
#

