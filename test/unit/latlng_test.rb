require File.dirname(__FILE__) + '/../test_helper'

class LatLngTest < ActiveSupport::TestCase
  setup :initialize_cities 
  def initialize_cities 
    @mumbai = ShipX::GeoVector.new(:city=>"Mumbai Maharashtra")
    @pune = ShipX::GeoVector.new(:city=>"Pune Maharashtra")
    @bangalore = ShipX::GeoVector.new(:city=>"Bangalore Karnataka")
    @mysore = ShipX::GeoVector.new(:city=>"Mysore Karnataka")
    @delhi = ShipX::GeoVector.new(:city=>"New Delhi, Delhi")
    @lucknow = ShipX::GeoVector.new(:city=>"Lucknow Uttarpradesh")
    @hyderabad = ShipX::GeoVector.new(:city=>"Hyderabad Andrapradesh")

    @mumbai_pune = ShipX::GeoArc.new(@mumbai,@pune)
    @pune_mysore = ShipX::GeoArc.new(@pune,@mysore)
    @mysore_bangalore = ShipX::GeoArc.new(@mysore,@bangalore)
    @mumbai_bangalore = ShipX::GeoArc.new(@mumbai,@bangalore)
    @delhi_lucknow = ShipX::GeoArc.new(@delhi,@lucknow)
    @lucknow_hyderabad = ShipX::GeoArc.new(@lucknow,@hyderabad)
    @hyderabad_bangalore = ShipX::GeoArc.new(@hyderabad,@bangalore)
    @delhi_bangalore = ShipX::GeoArc.new(@delhi,@bangalore)
  end
  def test_lucknow_hyderabad_load_on_delhi_bangalore_lane
      lane_length = @delhi_bangalore.length
      quote_length = @delhi_lucknow.length + @lucknow_hyderabad.length + @hyderabad_bangalore.length

      assert(quote_length  < (lane_length * 1.2))

  end
end
