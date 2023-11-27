require 'test_helper'

class Admin::StaffsControllerTest < ActionController::TestCase
  test "should be accessible to admin" do
    login_as :amar
    get :index
    assert_response :success
  end

  test "should not be accessible to normal users" do
    login_as :dhilon
    get :index
    assert_response :redirect
    assert_redirected_to :controller => '/sessions', :action => 'new'
  end
end
