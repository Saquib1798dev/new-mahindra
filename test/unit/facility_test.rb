require File.dirname(__FILE__) + '/../test_helper'

class FacilityTest < ActiveSupport::TestCase
  test "should be invalid without city" do
    assert_no_difference 'Facility.count' do
      f = Facility.new(valid_facility_attributes.except(:city))
      assert f.invalid?
      assert !f.save
      assert f.errors.on(:city)
    end
  end

  test "should have a valid phone" do
    assert_no_difference 'Facility.count' do
      f = Facility.new(valid_facility_attributes.except(:phone_number))
      f.phone_number = '123456789'
      assert f.invalid?
      f.phone_number = '123456789A'
      assert f.invalid?
      f.phone_number = '12345678910'
      assert f.invalid?
      assert !f.save
      assert !f.errors.empty?
      assert f.errors.on(:landline_number)
    end
    assert_difference 'Facility.count' do
      f = Facility.new(valid_facility_attributes.except(:phone_number))
      f.phone_number = '08028427459'
      assert f.save!
      assert f.valid?
      f.phone_number = '+918028427459'
      assert f.valid?
      f.phone_number = '8028427459'
      assert f.valid?
      f.phone_number = '1234567891A'
      assert f.valid?
      f.phone_number = '1234-ABCD-567891'
      assert f.valid?
      assert f.save
      assert f.errors.empty?
    end
  end

  test "should have a valid state" do
    assert_no_difference 'Facility.count' do
      f = Facility.new(valid_facility_attributes)
      f.state = 'xyz'
      assert f.invalid?
      assert !f.save
      assert f.errors.on(:state)
    end
    assert_difference 'Facility.count' do
      f = Facility.new(valid_facility_attributes)
      f.state = 'Karnataka'
      assert f.valid?
      assert f.save
      assert f.errors.empty?
    end
  end

  test "should have a valid pin" do
    assert_no_difference 'Facility.count' do
      f = Facility.new(valid_facility_attributes)
      f.pin = 'ABCDEF'
      assert f.invalid?
      f.pin = '1234567'
      assert f.invalid?
      f.pin = '12345'
      assert f.invalid?
      f.pin = '12AB56'
      assert f.invalid?
      assert !f.save
      assert f.errors.on(:pin)
    end
    assert_difference 'Facility.count' do
      f = Facility.new(valid_facility_attributes)
      f.pin = '123456'
      assert f.valid?
      assert f.save
      assert f.errors.empty?
    end
  end

  test "should create a valid facility" do
    assert_difference 'Facility.count' do
      f = Facility.new(valid_facility_attributes)
      assert f.save
      assert f.errors.empty?
      assert_equal f.city + ' office', f.name
      assert_equal '918028427459', f.phone_number
      assert f.coordinate.present?
      assert f.coordinate.lat.present?
      assert f.coordinate.lng.present?
      assert_equal 12, f.lat.to_i
      assert_equal 77, f.lng.to_i
      assert f.is_branch
    end
  end

  test "should not create address if pin not present" do
    assert_no_difference 'Facility.count' do
      f = Facility.new(valid_address_attributes.except(:pin))
      assert f.invalid?
      assert !f.save
      assert f.errors.on(:pin)
    end
  end

  test "should not create address if both ship_to and ship_from not present" do
    assert_no_difference 'Facility.count' do
      f = Facility.new(valid_address_attributes.except(:is_ship_to_address, :is_ship_from_address))
      assert f.invalid?
      assert !f.save
      assert !f.errors.empty?
    end
  end

  test "should create a valid address" do
    assert_difference 'Facility.count' do
      f = Facility.new(valid_address_attributes)
      assert f.save
      assert f.errors.empty?
      assert_equal f.city + ' office', f.name
      assert f.coordinate.present?
      assert f.coordinate.lat.present?
      assert f.coordinate.lng.present?
      assert_equal 12, f.lat.to_i
      assert_equal 77, f.lng.to_i
      assert f.is_address_book
    end
  end

  test "address_updated" do
    f = Facility.new(valid_facility_attributes)
    assert f.save!
    assert !f.address_updated?
    f.name = 'Corporate office'
    assert !f.address_updated?
    f.state = 'Karnataka'
    assert f.address_updated?
    assert f.save
    assert !f.address_updated?
  end

  test "should set coordinates properly if nil" do
    f = facilities(:fe_blr)
    assert f.coordinate.nil?
    f.set_coordinate
    assert f.coordinate.present?
    assert f.coordinate.lat.present? 
    assert f.coordinate.lng.present? 
    assert_equal 12, f.lat.to_i
    assert_equal 77, f.lng.to_i
  end

  protected
  def valid_facility_attributes
    {
      :city =>"Bangalore",
      :phone_number => "+918028427459",
      :pin => "560001"
    }
  end

  def valid_address_attributes
    {
      :city =>"Bangalore", 
      :state => "Karnataka",
      :pin  => "560001",
      :is_address_book => true,
      :is_ship_to_address => true,
      :is_ship_from_address => true
    }
  end
end


# == Schema Information
#
# Table name: facilities
#
#  id                        :integer(4)      not null, primary key
#  name                      :string(255)
#  phone_number              :string(255)
#  company_id                :integer(4)
#  created_at                :datetime
#  updated_at                :datetime
#  address_line1             :string(60)
#  address_line2             :string(60)
#  address_line3             :string(60)
#  city                      :string(50)
#  state                     :string(20)
#  pin                       :string(8)
#  creator_id                :integer(4)
#  updater_id                :integer(4)
#  fax_number                :string(20)
#  is_primary                :boolean(1)
#  is_address_book           :boolean(1)
#  is_ship_to_address        :boolean(1)      default(FALSE)
#  is_ship_from_address      :boolean(1)      default(FALSE)
#  primary_user_id           :integer(4)
#  is_booking_address        :boolean(1)      default(FALSE)
#  district                  :string(30)
#  facility_category_id      :integer(4)
#  provides_weighing_service :boolean(1)      default(FALSE)
#  tin                       :string(25)
#

