require 'test_helper'

class ManifestsControllerTest < ActionController::TestCase
  def test_index
    get :index
    assert_template 'index'
  end
  
  def test_show
    get :show, :id => Manifest.first
    assert_template 'show'
  end
  
  def test_new
    get :new
    assert_template 'new'
  end
  
  def test_create_invalid
    Manifest.any_instance.stubs(:valid?).returns(false)
    post :create
    assert_template 'new'
  end
  
  def test_create_valid
    Manifest.any_instance.stubs(:valid?).returns(true)
    post :create
    assert_redirected_to manifest_url(assigns(:manifest))
  end
  
  def test_edit
    get :edit, :id => Manifest.first
    assert_template 'edit'
  end
  
  def test_update_invalid
    Manifest.any_instance.stubs(:valid?).returns(false)
    put :update, :id => Manifest.first
    assert_template 'edit'
  end
  
  def test_update_valid
    Manifest.any_instance.stubs(:valid?).returns(true)
    put :update, :id => Manifest.first
    assert_redirected_to manifest_url(assigns(:manifest))
  end
  
  def test_destroy
    manifest = Manifest.first
    delete :destroy, :id => manifest
    assert_redirected_to manifests_url
    assert !Manifest.exists?(manifest.id)
  end
end
