require File.dirname(__FILE__) + '/../test_helper'

# Testing according to Amar's initial test scenarios.
# Refer to 'quote entry and transporter selection test plan V2' xls file for
# details.
class ServiceProviderSelectionTest < ActiveSupport::TestCase
  scenario :service_provider_selection

  def setup
    @vtrans        = ServiceProvider.find(91)
    @serl          = ServiceProvider.find(93)
    @shree         = ServiceProvider.find(94)
    @prakash       = ServiceProvider.find(169)
    @singhal       = ServiceProvider.find(389)
    @ms            = ServiceProvider.find(23)
    @pps           = ServiceProvider.find(401)
    @inland        = ServiceProvider.find(33)
    @gopi          = ServiceProvider.find(402)
    @abc           = ServiceProvider.find(34)
    @anjum         = ServiceProvider.find(403)
    @blr_logistics = ServiceProvider.find(82)
    @rajkamal      = ServiceProvider.find(404)
    @deluxe        = ServiceProvider.find(83)
    @tci           = ServiceProvider.find(85)

    @appletree     = Shipper.first
  end

  test "should create valid ltl quote" do
    assert_difference 'Quote.count' do
      q = Quote.new(valid_ltl_quote_attributes)
      assert q.save!
      assert q.errors.empty?
    end
  end

  test "should create valid ftl quote" do
    assert_difference 'Quote.count' do
      q = Quote.new(valid_ftl_quote_attributes)
      assert q.save!
      assert q.errors.empty?
    end
  end

  test "quote 1802 should select even FTL transporters because of 6 tonnes weight" do
    
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Mysore, Karnataka',
      :pickup_area => 'Asokapuram [570008]',
      :destination_input => 'Bangalore, Karnataka',
      :delivery_area => 'Peenya I Stage [560058]',
      :weight => "6",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 5, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)

    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

  end

  test "quote 1803 to test weight break logic in services definition" do
    
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Mysore, Karnataka',
      :pickup_area => 'Industrial Estate [560010]',
      :destination_input => 'Mumbai, Maharashtra',
      :delivery_area => 'Andheri East [400069]',
      :weight => "4",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 4, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)

    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

  end

  test "quote 1804 should select FTL transporters" do
    
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Bangalore, Karnataka',
      :pickup_area => 'Jigani [562106]',
      :destination_input => 'Pune, Maharashtra',
      :delivery_area => 'Pune City [411002]',
      :weight => "13",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 5, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)

    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

  end

  test "quote 1805 test if correct service branch near origin is selected" do
    
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Ramanagara, Karnataka',
      :pickup_area => 'Ramanagara [571511]',
      :destination_input => 'Mumbai, Maharashtra',
      :delivery_area => 'Andheri East [400069]',
      :weight => "13",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 5, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    
    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1814 to test if correct service branch near origin is selected irrespective of state" do
    
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Hosur, Tamil Nadu',
      :pickup_area => '"Hosur Indl. Complex [635126]',
      :destination_input => 'Chennai, Tamil Nadu',
      :delivery_area => 'Ambattur Indl Estate [600058]',
      :weight => "12",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 5, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    
    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1806 to verify that a small transporter operating in specific lane gets selected" do
    
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Bangalore, Karnataka',
      :pickup_area => 'Bidadi [562109]',
      :destination_input => 'Hyderabad, Andhra Pradesh',
      :delivery_area => 'Hyderabad G.P.O. [500001]',
      :weight => "12",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 6, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    assert service_providers.include?(@rajkamal)
    
    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @rajkamal).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1816 to test if correct service branch near origin is selected" do
    
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Chennapatna, Karnataka',
      :pickup_area => 'Channapatna [571501]',
      :destination_input => 'Hubli, Karnataka',
      :delivery_area => 'Hubli City [580020]',
      :weight => "6",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 5, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    
    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1807 to test if correct service branch near origin is selected" do
    
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Mysore, Karnataka',
      :pickup_area => 'Industrial Estate [560010]',
      :destination_input => 'Delhi, Delhi',
      :delivery_area => 'Karol Bagh [100005]',
      :weight => "4",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 4, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    
    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1808 to test if correct service branch near origin is selected" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Bangalore, Karnataka',
      :pickup_area => 'Bidadi [562109]',
      :destination_input => 'Pune, Maharashtra',
      :delivery_area => 'Pune City [411002]',
      :weight => "13",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 5, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    
    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1809 to test if correct service branch near origin is selected" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Ramanagara, Karnataka',
      :pickup_area => 'Ramanagara [571511]',
      :destination_input => 'Chennai, Tamil Nadu',
      :delivery_area => 'Ambattur Indl Estate [600058]',
      :weight => "13",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 5, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    
    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1817 to test if correct service branch near origin is selected" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Hosur, Tamil Nadu',
      :pickup_area => 'Hosur',
      :destination_input => 'Mumbai, Maharashtra',
      :delivery_area => 'Andheri East',
      :weight => "12",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 5, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    
    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1818 to test if correct service branch near origin is selected" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Hosur, Tamil Nadu',
      :pickup_area => 'Hosur',
      :destination_input => 'Hyderabad, Andhra Pradesh',
      :delivery_area => 'Hyderabad G.P.O. [500001]',
      :weight => "12",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 6, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    assert service_providers.include?(@rajkamal)
    
    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @rajkamal).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1810 to test if correct service branch near origin is selected" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Bangalore, Karnataka',
      :pickup_area => 'Peenya',
      :destination_input => 'Delhi, Delhi',
      :delivery_area => 'Karol Bagh [100005]',
      :weight => "4",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 4, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    
    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1811 to test if correct service branch near origin is selected" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Chennai, Tamil Nadu',
      :pickup_area => 'Chennai',
      :destination_input => 'Pune, Maharashtra',
      :delivery_area => 'Pune City [411002]',
      :weight => "13",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 1, service_providers.size
    assert service_providers.include?(@blr_logistics)

    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Chennai', serving_facility.city
    assert_equal 'Tamil Nadu', serving_facility.state
  end

  # This actually selects BLR Logistics, Amar gave wrong pin_code in test.
  test "quote 1813 to test that transporters who don’t have branch near origin do not get selected" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Vellore, Tamil Nadu',
      :pickup_area => 'Vellore',
      :destination_input => 'Hyderabad, Andhra Pradesh',
      :delivery_area => 'Hyderabad G.P.O. [500001]',
      :weight => "13",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 1, service_providers.size

    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Chennai', serving_facility.city
    assert_equal 'Tamil Nadu', serving_facility.state
  end

  test "quote 1812 to test that transporters who don’t have branch near origin and not having service for lane do not get selected" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Hyderabad, Andhra Pradesh',
      :pickup_area => 'Hyderabad G.P.O. [500001]',
      :destination_input => 'Lucknow, Uttar Pradesh',
      :delivery_area => 'Lucknow',
      :weight => "12",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 0, service_providers.size
  end

  test "quote 1830 to test transporter selection" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Hosur, Tamil Nadu',
      :pickup_area => 'Hosur',
      :destination_input => 'Mumbai, Maharashtra',
      :delivery_area => 'Andheri East [400069]',
      :weight => "400",
      :weight_measure => "Kgs"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 3, service_providers.size
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1831 to test transporter selection" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Hosur, Tamil Nadu',
      :pickup_area => 'Hosur',
      :destination_input => 'Hyderabad, Andhra Pradesh',
      :delivery_area => 'Hyderabad G.P.O. [500001]',
      :weight => "400",
      :weight_measure => "Kgs"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 1, service_providers.size
    assert service_providers.include?(@prakash)

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1837 to test transporter selection" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Nanjangud, Karnataka',
      :pickup_area => 'Nanjangud',
      :weight => "6",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 5, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@vtrans)

    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1836 to test transporter selection" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Bangalore, Karnataka',
      :pickup_area => 'Bangalore [562001]',
      :destination_input => 'Suryapet, Andhra Pradesh',
      :delivery_area => 'Suryapet',
      :weight => "4",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 5, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@rajkamal)

    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @rajkamal).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1834 to test transporter selection" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Hyderabad, Andhra Pradesh',
      :pickup_area => 'Hyderabad G.P.O. [500001]',
      :destination_input => 'Kanyakumari, Tamil Nadu',
      :delivery_area => 'Kanyakumari',
      :weight => "4",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 0, service_providers.size
  end

  test "quote 1832 to test transporter selection" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Hyderabad, Andhra Pradesh',
      :pickup_area => 'Hyderabad G.P.O. [500001]',
      :destination_input => 'Bangalore, Karnataka',
      :delivery_area => 'Indiranagar [562001]',
      :weight => "4",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 1, service_providers.size
    assert service_providers.include?(@rajkamal)

    serving_facility = response(q, @rajkamal).serving_facility
    assert_equal 'Hyderabad', serving_facility.city
    assert_equal 'Andhra Pradesh', serving_facility.state
  end

  # NOTE: This one is a unique case. Angle logic fails if selection is based on
  # lat-lng is Hyd [17.385044, 78.486671] & Hospet [15.27129, 76.375687], but is selected if lat-lng is Hyd[17.63641, 78.37547] & 
  # Hospet[15.24445, 76.422546]
  test "quote 1833 to test transporter selection" do
    q = Quote.new(valid_ltl_quote_attributes(
      :origin_input => 'Hyderabad, Andhra Pradesh',
      :pickup_area => 'Hyderabad G.P.O. [500001]',
      :destination_input => 'Hospet, Karnataka',
      :delivery_area => 'Hospet',
      :weight => "4",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 1, service_providers.size
    assert service_providers.include?(@rajkamal)

    serving_facility = response(q, @rajkamal).serving_facility
    assert_equal 'Hyderabad', serving_facility.city
    assert_equal 'Andhra Pradesh', serving_facility.state
  end

  test "quote 1821 to test FTL transporter selection" do
    truck_category = TruckCategory.find_by_name('27 Ton Open')
    q = Quote.new(valid_ftl_quote_attributes(
      :origin_input => 'Mysore, Karnataka',
      :pickup_area => 'Mysore',
      :destination_input => 'Bangalore, Karnataka',
      :delivery_area => 'Peenya I Stage [560058]',
      :truck_type_id => truck_category.truck_type_id,
      :truck_size_id => truck_category.truck_size_id,
      :weight => "26",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 3, service_providers.size
    assert service_providers.include?(@inland)
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@serl)

    serving_facility = response(q, @inland).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1822 to test FTL transporter selection" do
    truck_category = TruckCategory.find_by_name('16 Ton Open')
    q = Quote.new(valid_ftl_quote_attributes(
      :origin_input => 'Mysore, Karnataka',
      :pickup_area => 'Mysore',
      :destination_input => 'Mumbai, Maharashtra',
      :delivery_area => 'Andheri',
      :truck_type_id => truck_category.truck_type_id,
      :truck_size_id => truck_category.truck_size_id,
      :weight => "15",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 5, service_providers.size
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@vtrans)
    assert service_providers.include?(@serl)
    assert service_providers.include?(@prakash)
    assert service_providers.include?(@pps)

    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @vtrans).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @prakash).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @pps).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1823 to test FTL transporter selection" do
    truck_category = TruckCategory.find_by_name('27 Ton Open')
    q = Quote.new(valid_ftl_quote_attributes(
      :origin_input => 'Bangalore, Karnataka',
      :pickup_area => 'Bangalore',
      :destination_input => 'Pune, Maharashtra',
      :delivery_area => 'Pune',
      :truck_type_id => truck_category.truck_type_id,
      :truck_size_id => truck_category.truck_size_id,
      :weight => "25",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 3, service_providers.size
    assert service_providers.include?(@inland)
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@serl)

    serving_facility = response(q, @inland).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1824 to test FTL transporter selection" do
    truck_category = TruckCategory.find_by_name('16 Ton Closed')
    q = Quote.new(valid_ftl_quote_attributes(
      :origin_input => 'Ramanagara, Karnataka',
      :pickup_area => 'Ramanagara [571511]',
      :destination_input => 'Mumbai, Maharashtra',
      :delivery_area => 'Andheri',
      :truck_type_id => truck_category.truck_type_id,
      :truck_size_id => truck_category.truck_size_id,
      :weight => "12",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 1, service_providers.size
    assert service_providers.include?(@serl)

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1825 to test FTL transporter selection" do
    truck_category = TruckCategory.find_by_name('16 Ton Closed')
    q = Quote.new(valid_ftl_quote_attributes(
      :origin_input => 'Bangalore, Karnataka',
      :pickup_area => 'Bidadi',
      :destination_input => 'Hyderabad, Andhra Pradesh',
      :delivery_area => 'Hyderabad G.P.O. [500001]',
      :truck_type_id => truck_category.truck_type_id,
      :truck_size_id => truck_category.truck_size_id,
      :weight => "10",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 2, service_providers.size
    assert service_providers.include?(@serl)
    assert service_providers.include?(@rajkamal)

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @rajkamal).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1828 to test FTL transporter selection" do
    truck_category = TruckCategory.find_by_name('27 Ton Open')
    q = Quote.new(valid_ftl_quote_attributes(
      :origin_input => 'Nanjangud, Karnataka',
      :pickup_area => 'Nanjangud',
      :destination_input => 'Kolkata, West Bengal',
      :delivery_area => 'Kolkata',
      :truck_type_id => truck_category.truck_type_id,
      :truck_size_id => truck_category.truck_size_id,
      :weight => "10",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 3, service_providers.size
    assert service_providers.include?(@inland)
    assert service_providers.include?(@blr_logistics)
    assert service_providers.include?(@serl)

    serving_facility = response(q, @inland).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @blr_logistics).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state

    serving_facility = response(q, @serl).serving_facility
    assert_equal 'Bangalore', serving_facility.city
    assert_equal 'Karnataka', serving_facility.state
  end

  test "quote 1826 to test FTL transporter selection" do
    truck_category = TruckCategory.find_by_name('16 Ton Closed')
    q = Quote.new(valid_ftl_quote_attributes(
      :origin_input => 'Vellore, Tamil Nadu',
      :pickup_area => 'Vellore',
      :destination_input => 'Hyderabad, Andhra Pradesh',
      :delivery_area => 'Hyderabad',
      :truck_type_id => truck_category.truck_type_id,
      :truck_size_id => truck_category.truck_size_id,
      :weight => "12",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 0, service_providers.size
  end

  test "quote 1827 to test FTL transporter selection" do
    truck_category = TruckCategory.find_by_name('16 Ton Closed')
    q = Quote.new(valid_ftl_quote_attributes(
      :origin_input => 'Hyderabad, Andhra Pradesh',
      :pickup_area => 'Hyderabad',
      :destination_input => 'Lucknow, Uttar Pradesh',
      :delivery_area => 'Lucknow',
      :truck_type_id => truck_category.truck_type_id,
      :truck_size_id => truck_category.truck_size_id,
      :weight => "12",
      :weight_measure => "Tonnes"))
    assert q.save!
    q.initialize_and_process_quote_responses
    service_providers = selected_service_providers(q)
    assert_equal 0, service_providers.size
  end

protected
  def valid_ltl_quote_attributes(options = {})
    {
      :is_full_load => "false",
      :origin_input => "Delhi, Delhi",
      :pickup_area => "Karol Bagh [110005]",
      :destination_input => "Kolkata, West Bengal",
      :delivery_area => "Kolkata Airport  Po [700052]",
      :weight => "499",
      :weight_measure => "Kgs",
      :consignment_value => "10000",
      :consignment_contents_attributes => {"0" =>
          {:unit_type => "Cartons", :units => "10", :height => "10", :dimensional_uom => "cms", :description => "garments", :length => "10", :width => "10"}
      },
      :payment_mode => "prepaid",
      :mode => "ROAD",
      :status => "PROCESSING",
      :requester => Shipper.first,
      :current_user => Shipper.first.primary_user,
      :creator => Shipper.first.primary_user
    }.merge(options)
  end

  def valid_ftl_quote_attributes(options = {})
    {
      :is_full_load => "true",
      :truck_type_id => 1,
      :truck_size_id => 1,
      :number_of_trucks_required => 1,
      :origin_input => "Delhi, Delhi",
      :pickup_area => "Karol Bagh [110005]",
      :destination_input => "Kolkata, West Bengal",
      :delivery_area => "Kolkata Airport  Po [700052]",
      :weight => "5",
      :weight_measure => "Tonnes",
      :consignment_value => "10000",
      :consignment_contents_attributes => {"0" => 
          {:unit_type => "Cartons", :units => "10", :height => "10", :dimensional_uom => "cms", :description => "garments", :length => "10", :width => "10"}
      },
      :payment_mode => "prepaid",
      :mode => "ROAD",
      :status => "PROCESSING",
      :requester => Shipper.first,
      :current_user => Shipper.first.primary_user,
      :creator => Shipper.first.primary_user
    }.merge(options)
  end

  def selected_service_providers(quote)
    quote.quote_service_provider_responses.collect { |r| r.service_provider }.uniq
  end

  def response(quote, service_provider)
    quote.quote_service_provider_responses.select { |r| r.service_provider == service_provider }.first
  end
end

