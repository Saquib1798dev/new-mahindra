class Mobile2::Mobile2Controller < DesktopController
  skip_filter :set_mobile
  #before_action :login_required
  before_action :override_mobile

  def override_mobile
    @mobile=true
    request.format = :html if params[:controller] != 'about'
  end
end
