require File.expand_path(File.join(File.dirname(__FILE__), '../test_helper'))

class RoadRfqSubmissionTest < ActionController::IntegrationTest
  fixtures :all

  test "road ltl rfq sumbission" do
    login_as_shipper_for_integration_test

    visit "quotes/road_new"
    assert_response :success

    fill_in "quote_origin", :with => "Ahmedabad, Gujarat"
    fill_in "quote_destination", :with => "Indore, Madhya Pradesh"

    choose "quote_is_full_load_false" # ltl

    fill_in "weight", :with => "250"
    select Quote::KGS,  :from => "quote_weight_measure"

    select "Commercial Goods",  :from => "quote_product_category"
    fill_in "quote_consignment_value", :with => "10000"

    fill_in "desc1", :with => "Garments"
    fill_in "number", :with => "10"
    select "Boxes", :from => "quote_consignment_contents_attributes_0_unit_type"
    fill_in "quote_consignment_contents_attributes_0_length", :with => "100"
    fill_in "quote_consignment_contents_attributes_0_width", :with => "90"
    fill_in "quote_consignment_contents_attributes_0_height", :with => "80"
    select "cms", :from => "quote_consignment_contents_attributes_0_dimensional_uom"
    choose "quote_payment_mode_to_pay"

    click_button 'Continue'

    assert_response :success
    assert_template "quotes/road_addons.html.erb"

    q = Quote.last
    assert q.is_road?
    assert q.is_ltl?
    assert_equal "Ahmedabad, Gujarat", q.origin
    assert_equal "Indore, Madhya Pradesh", q.destination
    assert_equal 250, q.weight
    assert_equal Quote::KGS, q.weight_measure
    assert_equal "Commercial Goods", q.product_category
    assert_equal 10000, q.consignment_value
    assert_equal "to_pay", q.payment_mode

    assert_equal 1, q.consignment_contents.size
    c = q.consignment_contents.first
    assert_equal "Garments", c.description
    assert_equal 10, c.units
    assert_equal "100", c.length
    assert_equal "90", c.width
    assert_equal "80", c.height
    assert_equal "cms", c.dimensional_uom
    assert_equal "Boxes", c.unit_type


    check "quote_is_pickup_from_door"
    fill_in "quote_pickup_area", :with => "Vastrapur"
    choose "quote_is_at_shipper_risk_true"
    choose "quote_is_consignment_insured_false"
    check "quote_is_insurance_required"
    time_now = Time.now.strftime('%d-%m-%Y')
    fill_in "quote_ready_for_pickup_at", :with => time_now
    additional_notes = "Some\nRandom Text"
    fill_in "quote_additional_notes", :with => additional_notes
    click_button 'Continue'

    assert_response :success

    q = Quote.last
    assert_equal "Door to Port", q.pickup_and_delivery_preference
    assert q.is_pickup_from_door
    assert !q.is_drop_to_door
    assert_equal "Vastrapur", q.pickup_area
    assert_nil q.delivery_area
    assert q.is_at_shipper_risk
    assert !q.is_consignment_insured
    assert q.is_insurance_required
    assert_equal time_now, q.ready_for_pickup_at.strftime('%d-%m-%Y')
    assert_equal additional_notes.gsub("\n", "<br />"), q.additional_notes

    assert_template "quotes/process_addons.rjs"

    # TODO fill additional_email and additional_mobile
    # check for is_submitted flag

  end

  test "road ftl rfq sumbission" do
    login_as_shipper_for_integration_test

    visit "quotes/road_new"
    assert_response :success

    fill_in "quote_origin", :with => "Bhopal, Madhya Pradesh"
    fill_in "quote_destination", :with => "Pilani, Rajasthan"
    fill_in "quote_pickup_area", :with => "MP Nagar"
    fill_in "quote_delivery_area", :with => "333031"

    choose "quote_is_full_load_true" # ftl

    select "9 MT", :from => "quote_truck_or_container_type"
    select "Closed truck", :from => "quote_truck_or_container_category"
    fill_in "quote_number_of_trucks_or_containers_required", :with => 2


    fill_in "weight", :with => "14"
    select Quote::TONNES,  :from => "quote_weight_measure"

    fill_in "quote_dummy_product_category", :with => "Garments - T-shirts, socks"
    fill_in "quote_consignment_value", :with => "10000"

    choose "quote_payment_mode_to_pay"

    click_button 'Continue'

    assert_response :success
    assert_template "quotes/road_addons.html.erb"

    q = Quote.last # will not be same quote if tests run in parallel.
    assert q.is_road?
    assert q.is_ftl?
    assert_equal "Bhopal, Madhya Pradesh", q.origin
    assert_equal "Pilani, Rajasthan", q.destination
    assert_equal "Door to Door", q.pickup_and_delivery_preference
    assert q.is_pickup_from_door
    assert q.is_drop_to_door
    assert_equal "MP Nagar", q.pickup_area
    assert_equal "333031", q.delivery_area
    assert_equal "closed_truck", q.truck_category
    assert_equal "9 MT", q.truck_type
    assert_equal 2, q.number_of_trucks_required
    assert_equal 14, q.weight
    assert_equal Quote::TONNES, q.weight_measure
    assert_equal "Garments - T-shirts, socks", q.product_category
    assert_equal 10000, q.consignment_value
    assert_equal "to_pay", q.payment_mode

    assert_equal 0, q.consignment_contents.size


    choose "quote_is_at_shipper_risk_false"
    choose "quote_is_consignment_insured_true"
    check "quote_is_gps_tracking_required"
    time_now = Time.now.strftime('%d-%m-%Y')
    fill_in "quote_ready_for_pickup_at", :with => time_now
    click_button 'Continue'

    assert_response :success

    q = Quote.last
    assert q.is_gps_tracking_required
    assert !q.is_at_shipper_risk
    assert q.is_consignment_insured
    assert !q.is_insurance_required
    assert_equal time_now, q.ready_for_pickup_at.strftime('%d-%m-%Y')
    assert q.additional_notes.blank?

    assert_template "quotes/process_addons.rjs"

    # TODO fill additional_email and additional_mobile
    # check for is_submitted flag

  end

end
