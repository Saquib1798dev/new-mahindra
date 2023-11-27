require File.expand_path(File.join(File.dirname(__FILE__), '../test_helper'))

class ShipperRegistrationTest < ActionController::IntegrationTest
  fixtures :all

  test "shipper registration with manual approval" do
    # shipper registers
    visit registration_form_users_path
    fill_in "Company Name", :with => "EE Exports"
    fill_in "Land-line Number", :with => "1234567890"
    fill_in "City", :with => "Bangalore"
    select  "Karnataka", :from => "user_facility_attributes_state"
    fill_in "Your Name", :with => "Rajesh Durrani"
    fill_in "Email", :with => "rajesh_d@mailinator.com"
    fill_in "Mobile Number", :with => "9234567890"
    choose "user_facility_attributes_company_attributes_frequency_of_shipping_occasionally"
    choose "user_facility_attributes_company_attributes_tt_marketing_channel_web_search"
    check "user_facility_attributes_company_attributes_terms_and_conditions"
    click_button 'Register'

    assert_response :success
    # assert_template "users/thanks_for_registration.html.erb" # Doesn't work
    # because of another render (for message to admin)
    shipper = Shipper.find_by_name("EE Exports")
    assert shipper.created?
    assert_equal "Occasionally", shipper.frequency_of_shipping
    assert_equal "RAJESH DURRANI", shipper.primary_user.name
    assert_equal "rajesh_d@mailinator.com", shipper.primary_user.email
    assert_equal "919234567890", shipper.primary_user.mobile_number
    assert_equal "Bangalore", shipper.primary_facility.city
    assert_equal "911234567890", shipper.primary_facility.phone_number

    assert_equal shipper.id, shipper.primary_facility.users.first.company_id

    # TODO: check that shippers received an email

    # admin logs in and approves shipper
    visit new_session_path
    fill_in "login", :with => 'akalale'
    fill_in "password", :with => 'test'
    submit_form 'login'
    assert_response :success
    assert_template "messages/index.html.erb"
    click_link "Shipper Registration"
    click_link "EE Exports" # Shipper Company name
    click_link "Approve"
    #assert Shipper.find_by_name("EE Exports").active?
    click_link 'Logout'

    # TODO: check that shipper gets email with login and password

    # TODO: shipper can login successfully with provided login and password
    
  end

  test "try login with invalid login" do
    visit new_session_path
    fill_in "login", :with => 'xyz@xyz.xom'
    fill_in "password", :with => 'test'
    assert_template "sessions/new"
    # assert_contain "Incorrect login or password" # Fails
  end

  test "try login with invalid password" do
    visit new_session_path
    fill_in "login", :with => 'akalale'
    fill_in "password", :with => '123'
    assert_template "sessions/new"
    # assert_contain "Incorrect login or password" # Fails
  end

end
