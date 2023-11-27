require File.dirname(__FILE__) + '/../test_helper'

class PinCodeTest < ActiveSupport::TestCase
  test "should be invalid without name" do
    assert_no_difference 'PinCode.count' do
      p = PinCode.new(valid_pin_code_attributes.except(:name))
      assert p.invalid?
      assert !p.save
      assert p.errors.on(:name)
    end
  end

  test "should be invalid without code" do
    assert_no_difference 'PinCode.count' do
      p = PinCode.new(valid_pin_code_attributes.except(:code))
      assert p.invalid?
      assert !p.save
      assert p.errors.on(:code)
    end
  end

  test "should be invalid without a valid state" do
    assert_no_difference 'PinCode.count' do
      p = PinCode.new(valid_pin_code_attributes.except(:state))
      p.state = 'xyz'
      assert p.invalid?
      assert !p.save
      assert p.errors.on(:state)
    end
  end

  test "should create a valid pin_code" do
    assert_difference 'PinCode.count' do
      p = PinCode.new(valid_pin_code_attributes)
      assert p.valid?
      assert p.save
      assert p.errors.empty?
      p.set_coordinate
      assert p.coordinate.present?
      assert p.coordinate.lat.present? 
      assert p.coordinate.lng.present? 
      assert_equal 23, p.coordinate.lat_f.to_i
      assert_equal 77, p.coordinate.lng_f.to_i
    end
  end

  test "should set coordinates properly if nil using set_coordinate" do
    p = pin_codes(:blr_airport_road)
    assert p.coordinate.nil?
    p.set_coordinate
    assert p.coordinate.present?
    assert p.coordinate.lat.present? 
    assert p.coordinate.lng.present? 
    assert_equal 12, p.coordinate.lat_f.to_i
    assert_equal 77, p.coordinate.lng_f.to_i
  end

  test "find_like should return correct entries" do
    assert PinCode.find_like('5').empty?
    assert PinCode.find_like('56').empty?
    assert PinCode.find_like('56', 'Karnataka').empty?

    jayanagar    = pin_codes(:blr_jayanagar_5th_block)
    airport_road = pin_codes(:blr_airport_road)

    pin_codes = PinCode.find_like('560')
    assert_equal 3, pin_codes.size
    pin_codes = PinCode.find_like('560', 'Karnataka')
    assert_equal 1, pin_codes.size
    assert_equal airport_road, pin_codes.first

    pin_codes = PinCode.find_like('560', 'karnat aka', true) # should work with spaces also
    assert_equal 1, pin_codes.size
    assert_equal airport_road, pin_codes.first

    pin_codes = PinCode.find_like('Jaya')
    assert_equal 1, pin_codes.size
    assert_equal jayanagar, pin_codes.first

    assert PinCode.find_like('kar', 'Madhya Pradesh').empty?
    p = PinCode.new(valid_pin_code_attributes)
    assert p.save
    pin_codes = PinCode.find_like('kar', 'Madhya Pradesh')
    assert_equal 1, pin_codes.size
    assert_equal p, pin_codes.first

    pin_codes = PinCode.find_like('kar', 'madhyapradesh', true)
    assert_equal 1, pin_codes.size
    assert_equal p, pin_codes.first

    pin_codes = PinCode.find_like('kar', 'MADHYApradesh', true)
    assert_equal 1, pin_codes.size
    assert_equal p, pin_codes.first
  end

  test "pin code should be 6 digits" do
    airport_road = pin_codes(:blr_airport_road)
    assert_equal airport_road.code, "560017"

    airport_road.code = "ABCDEF"
    assert !airport_road.save

    airport_road.code = "1234567"
    assert !airport_road.save

    airport_road.code = "12345"
    assert !airport_road.save

    airport_road.code = "12AB56"
    assert !airport_road.save
  end

  protected
  def valid_pin_code_attributes
    { :name  => 'Karond', :code  => '462038', :state => 'Madhya Pradesh' }
  end
end

# == Schema Information
#
# Table name: pin_codes
#
#  id         :integer(4)      not null, primary key
#  code       :string(255)
#  name       :string(255)
#  created_at :datetime
#  updated_at :datetime
#  taluk      :string(50)
#  district   :string(50)
#  state      :string(35)
#

