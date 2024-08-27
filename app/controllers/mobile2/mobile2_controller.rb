class Mobile2::Mobile2Controller < DesktopController
  skip_filter :set_mobile
  #before_filter :login_required
  before_filter :override_mobile

  def override_mobile
    @mobile=true
    request.format = :html if params[:controller] != 'about'
  end
end
