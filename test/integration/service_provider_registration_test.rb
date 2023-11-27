require File.expand_path(File.join(File.dirname(__FILE__), '../test_helper'))

class ServiceProviderRegistrationTest < ActionController::IntegrationTest
  fixtures :all

  test "service_provider registration with manual approval" do
    # service_provider registers
    visit sp_registration_form_users_path
    fill_in "Company Name", :with => "ABC carriers"
    fill_in "Land-line Number", :with => "1234567890"
    fill_in "City", :with => "Bangalore"
    select  "Karnataka", :from => "user_facility_attributes_state"
    fill_in "Your Name", :with => "Rajesh Jain"
    fill_in "Email", :with => "rajesh@mailinator.com"
    fill_in "Mobile Number", :with => "9234567890"
    check "user_facility_attributes_company_attributes_terms_and_conditions"
    click_button 'Apply'

    assert_response :success
    service_provider = ServiceProvider.find_by_name("ABC CARRIERS")
    assert service_provider.created?
    assert_equal "RAJESH JAIN", service_provider.primary_user.name
    assert_equal "rajesh@mailinator.com", service_provider.primary_user.email
    assert_equal "919234567890", service_provider.primary_user.mobile_number
    assert_equal "Bangalore", service_provider.primary_facility.city
    assert_equal "911234567890", service_provider.primary_facility.phone_number

    # TODO: check that shippers received an email

    # admin logs in and approves shipper
    visit new_session_path
    fill_in "login", :with => 'akalale'
    fill_in "password", :with => 'test'
    submit_form 'login'
    assert_response :success
    assert_template "messages/index.html.erb"
    click_link "ServiceProvider Registration"
    click_link "ABC Carriers"
    click_link "Approve"
    assert ServiceProvider.find_by_name("ABC Carriers").active?
    click_link 'Logout'

    # TODO: check that shipper gets email with login and password

    # TODO: shipper can login successfully with provided login and password
    
  end
  
end
