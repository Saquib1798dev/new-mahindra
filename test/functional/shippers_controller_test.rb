require 'test_helper'

class ShippersControllerTest < ActionController::TestCase
  test "the page should be accessible without login" do
    get :new
    assert_response :success
  end

  test "new registration request should have all required parameters" do
    # TODO: write the test..
  end
end
