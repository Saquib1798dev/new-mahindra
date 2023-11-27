require File.dirname(__FILE__) + '/../test_helper'

class CityTest < ActiveSupport::TestCase
  test "should be invalid without name" do
    assert_no_difference 'City.count' do
      c = City.new(valid_city_attributes.except(:name))
      assert c.invalid?
      assert !c.save
      assert c.errors.on(:name)
    end
  end

  test "should be invalid without state" do
    assert_no_difference 'City.count' do
      c = City.new(valid_city_attributes.except(:state))
      assert c.invalid?
      assert !c.save
      assert c.errors.on(:state)
    end
  end

  test "should be invalid without a valid state" do
    assert_no_difference 'City.count' do
      c = City.new(valid_city_attributes.except(:state))
      c.state = 'xyz'
      assert c.invalid?
      assert !c.save
      assert c.errors.on(:state)
    end
  end

  test "should create a valid city" do
    assert_difference 'City.count' do
      c = City.new(valid_city_attributes)
      assert c.valid?
      assert c.save
      assert c.errors.empty?
      assert State.list.include?(c.state)
      assert 'Sendhwa, Madhya Pradesh', c.print_name
      assert 'Sendhwa, Madhya Pradesh', c.city_name
    end
  end

  test "find_like should return valid entries" do
    assert City.find_like('send').empty?
    c = City.new(valid_city_attributes)
    assert c.save
    assert City.find_like('s').empty?
    assert City.find_like('se').empty?
    cities = City.find_like('sen')
    assert cities.not_empty?
    assert cities.include?(c)
    assert City.find_like('SEND').include?(c) # case insensitive
  end

  test "should set coordinates properly if nil" do
    c = cities(:bangalore)
    assert c.coordinate.nil?
    c.set_coordinate
    assert c.coordinate.present?
    assert c.coordinate.lat.present? 
    assert c.coordinate.lng.present? 
    assert_equal 12, c.coordinate.lat_f.to_i
    assert_equal 77, c.coordinate.lng_f.to_i
  end

  test "ensure_geocode" do
    bangalore = City.new(:name => "Bengaluru", :state => "Karnataka" )
    assert bangalore.save

    #assert_equal 12.971606, bangalore.coordinate.lat_f 
    #assert_equal 77.594376, bangalore.coordinate.lng_f 
    assert_equal 12.9715987, bangalore.coordinate.lat_f 
    assert_equal 77.5945627, bangalore.coordinate.lng_f 


    city2 = City.first(:conditions => {:name => bangalore.name, :state => bangalore.state})
    assert_equal city2.id, bangalore.id

    #assert_equal 12.971606 , city2.coordinate.lat_f 
    #assert_equal 77.594376 , city2.coordinate.lng_f 
    assert_equal 12.9715987, city2.coordinate.lat_f 
    assert_equal 77.5945627, city2.coordinate.lng_f 

    assert_equal 0, bangalore.coordinate.p2p_distance_to(city2.coordinate)

    delhi = City.new(:name => "New Delhi", :state => 'Delhi')
    assert delhi.save
    assert bangalore.coordinate.p2p_distance_to(delhi.coordinate) < 1745 # 1742.14 is the lat-lng distance
    assert bangalore.coordinate.p2p_distance_to(delhi.coordinate) < 2100 # Real distance from google api
  end

  protected
  def valid_city_attributes
    { :name => 'Sendhwa', :state => 'Madhya Pradesh' }
  end
end

# == Schema Information
#
# Table name: cities
#
#  id         :integer(4)      not null, primary key
#  name       :string(255)
#  state      :string(255)
#  created_at :datetime
#  updated_at :datetime
#

