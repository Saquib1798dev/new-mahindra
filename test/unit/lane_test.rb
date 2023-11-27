require File.dirname(__FILE__) + '/../test_helper'

class LaneTest < ActiveSupport::TestCase

  test "should be invalid without service_provider and creator_company" do
    assert_no_difference 'Lane.count' do
      l = Lane.new(valid_lane_attributes.except(:service_provider, :creator_company))
      assert l.invalid?
      assert !l.save
      assert l.errors.present?
    end
  end

  test "should be invalid without origin_coordinate" do
    assert_no_difference 'Lane.count' do
      l = Lane.new(valid_lane_attributes.except(:origin_coordinate))
      assert l.invalid?
      assert !l.save
      assert l.errors.on(:origin_coordinate_id)
    end
  end

  test "should be invalid without destination_coordinate" do
    assert_no_difference 'Lane.count' do
      l = Lane.new(valid_lane_attributes.except(:destination_coordinate))
      assert l.invalid?
      assert !l.save
      assert l.errors.on(:destination_coordinate_id)
    end
  end

  pending_test "should create a valid lane" do
    assert_difference 'Lane.count' do
      l = Lane.new(valid_lane_attributes.except(:origin_coordinate, :destination_coordinate))
      delhi_city = Coordinate.create(coordinates(:delhi_city).attributes) # Fixtures don't set lat lng info properly
      bangalore_hub = Coordinate.create(coordinates(:bangalore_hub).attributes)
      l.origin_coordinate = delhi_city
      l.destination_coordinate = bangalore_hub
      assert l.valid?
      assert l.save
      assert l.errors.empty?
      assert_equal hubs(:bangalore_hub), l.destination_hub
      assert_equal [l.origin_coordinate.lat_f, l.origin_coordinate.lng_f], l.origin_latlng
      assert_equal [l.destination_coordinate.lat_f, l.destination_coordinate.lng_f], l.destination_latlng
    end
  end

  test "hub_as_lane_origin" do

    #Fixtures are loaded.
    venky = ServiceProvider.first(:conditions => ["name = ?","Venky Transports"]) 
    lane = Lane.first(:conditions => [ "name = ? and service_provider_id = ?", "Bangalore Delhi", venky.id ])

    assert lane.origin_hub.present?
    assert lane.destination_hub.nil?

    assert !lane.destination_coordinate.nil? 
    assert !lane.origin_coordinate.nil? 

    assert lane.origin_coordinate.city == "Bangalore"
    assert lane.origin_coordinate.coordinatable_type == "Hub"
    assert lane.origin_coordinate.coordinatable_id == 1

    assert lane.destination_coordinate.city == "New Delhi"
    assert lane.destination_coordinate.coordinatable_type == "City"
    assert lane.destination_coordinate.coordinatable_id == 1

    assert lane.origin_facility.nil?

    assert lane.destination_coordinate.lat.nil?
    lane.destination_coordinate.save!
    assert !lane.destination_coordinate.lat.nil?
     
    assert lane.origin_coordinate.lat.nil?
    lane.origin_coordinate.save!
    assert !lane.origin_coordinate.lat.nil?
  end

  protected
  def valid_lane_attributes
    {:service_provider => valid_service_provider,
     :origin_coordinate => coordinates(:delhi_city),
     :destination_coordinate => coordinates(:bangalore_hub),
     :creator_company => valid_service_provider
    }

  end
end

# == Schema Information
#
# Table name: coordinate_pairs
#
#  id                                         :integer(4)      not null, primary key
#  name                                       :string(255)
#  service_provider_id                        :integer(4)
#  origin_coordinate_id                       :integer(4)
#  destination_coordinate_id                  :integer(4)
#  created_at                                 :datetime
#  updated_at                                 :datetime
#  type                                       :string(20)
#  map_distance                               :float
#  origin_region_radius                       :integer(4)
#  destination_region_radius                  :integer(4)
#  should_consider_enroute_locations_old_flag :boolean(1)      default(TRUE)
#  customer_contract_id                       :integer(4)
#  creator_company_id                         :integer(4)
#  enroute_location_type                      :string(30)
#

