require File.dirname(__FILE__) + '/../test_helper'

class QuoteTest < ActiveSupport::TestCase
  def setup
    @c     = create_consignment_content_hash
    @q     = Quote.new(:status => 'PROCESSING', :weight => '440', 
                       :weight_measure => Quote::ROAD_WEIGHT_MEASURES[0],
                       :origin_input => 'Bangalore, Karnataka', :destination_input => 'Indore, Madhya Pradesh')
  end

  test  "should_create_a_road_quote_record" do
    q                = Quote.new;    assert !q.valid?
    q.consignment_contents_attributes = [@c]; assert !q.valid?
    q.mode = 'ROAD'
    q.pickup_area = 'Jayanagar [560070]'
    q.delivery_area = 'New Market [462001]'
    q.weight_measure = 'Kgs';        assert !q.valid?
    q.weight         = '440';        assert !q.valid?
    q.status         = 'PROCESSING'; assert !q.valid?
    q.origin_input         = 'Bangalore, Karnataka';  assert !q.valid?
    q.destination_input    = 'Bhopal, Madhya Pradesh'; assert  q.save!
    # puts_audits q
    
    assert !q.origin_coordinate.nil?
    assert !q.destination_coordinate.nil?
    # puts q.origin_coordinate.lat_f.to_s + "," + q.origin_coordinate.lng_f.to_s
    # puts q.destination_coordinate.lat_f.to_s + "," + q.destination_coordinate.lng_f.to_s
    assert q.audits.size > 0
    # puts_audits q
  end

  def puts_audits(q)
    q.audits.each do |audit|
      puts audit.version.to_s + ":" + audit.changes.to_s
    end
  end

  pending_test "association_with_consignment_contents" do
    c1 = create_consignment_content_hash
    @q.consignment_contents_attributes = [c1]

    assert_equal 1,                   @q.consignment_contents.size
    assert_equal c1[:description],    @q.consignment_contents.first.description
    assert_equal c1[:units],          @q.consignment_contents.first.units
    assert_equal c1[:unit_type],      @q.consignment_contents.first.unit_type
    assert @q.save!
    assert @q.audits.size > 0
    # Add one more
    c2 = create_consignment_content_hash(:description => 'Socks')
    @q.consignment_contents_attributes = [c2]
    assert_equal 2,                   @q.consignment_contents.size
    assert_equal c2[:description],    @q.consignment_contents.last.description
    assert @q.save!
    assert @q.audits.size > 0
  end


  pending_test "method fill_in_quote_service_provider_responses" do
    @q.consignment_contents_attributes = [@c];
    assert_equal 'PROCESSING', @q.status
    assert @q.save!
    assert @q.audits.size > 0
    assert_equal 'PROCESSED', @q.status

    # Is number of response objects created equal to number of service_providers:
    assert_equal ServiceProvider.air_service_providers(nil).size, @q.quote_service_provider_responses.size

    assert @q.quote_service_provider_responses.first.quote_tt_response
    assert_equal 22220, @q.quote_service_provider_responses.first.total
    assert_equal @delta.name, @q.quote_service_provider_responses.first.carrier_name

    line_items = {}
    @q.quote_service_provider_responses.first.quote_response_line_items.each do |line_item|
      line_items[line_item.description] = line_item.total_charge
      assert line_item.quote_tt_response_line_item
    end
    assert_equal 5, line_items.keys.size

    assert line_items.has_key?(ServiceProvider::BASE_CHARGE)
    assert_equal 21120, line_items[ServiceProvider::BASE_CHARGE]

    assert line_items.has_key?(AirlineRateAdditionalCharge::AIRLINE_ADDITIONAL_CHARGE_FUEL_SURCHARGE)
    assert_equal 400, line_items[AirlineRateAdditionalCharge::AIRLINE_ADDITIONAL_CHARGE_FUEL_SURCHARGE]

    assert line_items.has_key?(AirlineRateAdditionalCharge::AIRLINE_ADDITIONAL_CHARGE_PREMIUM)
    assert_equal 200, line_items[AirlineRateAdditionalCharge::AIRLINE_ADDITIONAL_CHARGE_PREMIUM]

    assert line_items.has_key?(ServiceProviderAirAdditionalCharge::AIR_ADDITIONAL_CHARGE_SECURITY)
    assert_equal 200, line_items[ServiceProviderAirAdditionalCharge::AIR_ADDITIONAL_CHARGE_SECURITY]

    assert line_items.has_key?(ServiceProviderAirAdditionalCharge::AIR_ADDITIONAL_CHARGE_HANDLING)
    assert_equal 300, line_items[ServiceProviderAirAdditionalCharge::AIR_ADDITIONAL_CHARGE_HANDLING]
  end

  test "setting pickup_area should set is_pickup_from_door if quote does not belongs to partial load category" do
    q = Quote.new(valid_ltl_quote_attributes(:weight => "5000"))
    assert q.save!
    assert q.valid?
    assert !q.belongs_to_partial_load_category?
    assert q.is_pickup_from_door
    assert q.is_drop_to_door
    assert q.audits.size > 0
    q = Quote.new(valid_ftl_quote_attributes)
    assert q.valid?
    assert q.save
    assert !q.belongs_to_partial_load_category?
    assert q.is_pickup_from_door
    assert q.is_drop_to_door
    assert q.audits.size > 0
  end

  protected
  def create_consignment_content_hash(options = {})
     {:description => "3 boxes of garments", :units => 3, :unit_type => 'Cartons' , :length=>3, :width=>3 , :height=>3 , :dimensional_uom=>'feet' }.merge(options)

  end

  def valid_ltl_quote_attributes(options = {})
    {
      :is_full_load => "false",
      :origin_input => "Bangalore, Karnataka",
      :pickup_area => "Jayanagar 5th Block [560025]",
      :destination_input => "Bhopal, Madhya Pradesh",
      :delivery_area => "MP Nagar [462001]",
      :weight => "499",
      :weight_measure => "Kgs",
      :consignment_value => "10000",
      :consignment_contents_attributes => {"0" => 
          {:unit_type => "Cartons", :units => "10", :height => "10", :dimensional_uom => "cms", :description => "garments", :length => "10", :width => "10"}
      },
      :payment_mode => "prepaid",
      :mode => "ROAD",
      :status => "PROCESSING",
      :shipper => Shipper.first
    }.merge(options)
  end

  def valid_ftl_quote_attributes(options = {})
    {
      :is_full_load => "true",
      :truck_type_id => truck_types(:normal).id,
      :truck_size_id => truck_sizes(:small).id,
      :number_of_trucks_required => 1,
      :origin_input => "Bangalore, Karnataka",
      :pickup_area => "Jayanagar 5th Block [560025]",
      :destination_input => "Bhopal, Madhya Pradesh",
      :delivery_area => "MP Nagar [462001]",
      :weight => "5",
      :weight_measure => "Tonnes",
      :consignment_value => "10000",
      :consignment_contents_attributes => {"0" => 
          {:unit_type => "Cartons", :units => "10", :height => "10", :dimensional_uom => "cms", :description => "garments", :length => "10", :width => "10"}
      },
      :payment_mode => "prepaid",
      :mode => "ROAD",
      :status => "PROCESSING",
      :shipper => Shipper.first
    }.merge(options)
  end
end


# == Schema Information
#
# Table name: requests
#
#  id                                 :integer(4)      not null, primary key
#  requester_id                       :integer(4)
#  origin_facility_id                 :integer(4)
#  destination_facility_id            :integer(4)
#  is_pickup_from_door                :boolean(1)
#  is_drop_to_door                    :boolean(1)
#  pickup_requested_at                :datetime
#  delivery_requested_at              :datetime
#  status                             :string(255)
#  mode                               :string(255)
#  expires_at                         :datetime
#  creator_id                         :integer(4)
#  updater_id                         :integer(4)
#  created_at                         :datetime
#  updated_at                         :datetime
#  weight_measure                     :string(10)
#  saved_by_id                        :integer(4)
#  volumetric_weight                  :float
#  pickup_pin_code_id                 :integer(4)
#  drop_pin_code_id                   :integer(4)
#  weight                             :float
#  is_rfq                             :boolean(1)
#  pickup_area                        :string(255)
#  delivery_area                      :string(255)
#  payment_mode                       :string(255)
#  additional_notes                   :string(255)
#  additional_email                   :string(255)
#  consignment_value                  :integer(4)
#  is_submitted                       :boolean(1)      default(FALSE)
#  additional_mobile                  :string(20)
#  is_booked                          :boolean(1)      default(FALSE)
#  is_insurance_required              :boolean(1)      default(FALSE)
#  consignee_company_name             :string(255)
#  origin_input                       :string(255)
#  destination_input                  :string(255)
#  consignor_user_id                  :integer(4)
#  consignee_user_id                  :integer(4)
#  consignor_company_name             :string(255)
#  creator_shipper_facility_id        :integer(4)
#  product_category                   :string(255)
#  is_full_load                       :boolean(1)      default(FALSE)
#  truck_size                         :string(20)
#  truck_type                         :string(25)
#  number_of_trucks_required          :integer(4)
#  is_gps_tracking_required           :boolean(1)      default(FALSE)
#  is_at_shipper_risk                 :boolean(1)      default(TRUE)
#  is_consignment_insured             :boolean(1)      default(FALSE)
#  ready_for_pickup_at                :datetime
#  reason_for_closing                 :integer(4)
#  reason_for_closing_additional_text :string(255)
#  new_response_entered_flag          :boolean(1)      default(FALSE), not null
#  truck_type_id                      :integer(4)
#  truck_size_id                      :integer(4)
#  truck_category_id                  :integer(4)
#  distance                           :integer(4)
#  o_city_id                          :integer(4)
#  d_city_id                          :integer(4)
#  origin_coordinate_id               :integer(4)
#  destination_coordinate_id          :integer(4)
#  consignor_company_id               :integer(4)
#  consignee_company_id               :integer(4)
#  type                               :string(20)
#  requestable_id                     :integer(4)
#  requestable_type                   :string(25)
#  invoice_number                     :string(20)
#  additional_contact_name            :string(30)
#  parent_request_id                  :integer(4)
#  is_consolidated_request            :boolean(1)      default(FALSE)
#  instructions                       :text
#  documentation_remarks              :text
#  documentation_ids                  :text
#  is_rfp                             :boolean(1)      default(FALSE)
#  origin_region_radius               :integer(4)
#  destination_region_radius          :integer(4)
#  rfp_start_date                     :datetime
#  rfp_end_date                       :datetime
#  rfp_due_date                       :datetime
#

